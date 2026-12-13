import Extran3.Basic
/-!
# DEPTHX: critical and normal depth by table search

```fortran
  100 QCO=0.                                                            DEPTHX 36
      DO 300 I=2,26                                                     DEPTHX 37
      QC=AREA*SQRT(32.2*AREA/WIDTH)                                     DEPTHX 40
      IF(QC-QP) 250,200,200                                             DEPTHX 41
  200 DELTA=(QP-QCO)/(QC-QCO)                                           DEPTHX 42
      YC=0.04*(FLOAT(I-2)+DELTA)*DEEP(N)                                DEPTHX 43
      GO TO 400                                                         DEPTHX 44
  250 QCO=QC                                                            DEPTHX 45
  300 CONTINUE                                                          DEPTHX 46
      YC=DEEP(N)                                                        DEPTHX 49
```
The same search, with QNORM in place of QC, gives the normal depth (DEPTHX 52-66), and the
trapezoid has its own two copies (DEPTHX 73-105).  The Lean takes the row values QC as a list.
-/
namespace Extran3

/-- The DO 300 loop.  `rows` are the remaining QC values (rows I, I+1, ...), `qco` the last
value passed, `c` = I-2.  Returns the cell and DELTA, or `none` when the loop runs out
("PIPE SURCHARGED AT THIS SECTION"). -/
def search (qp : Rat) : List Rat → Rat → Nat → Option (Nat × Rat)
  | [], _, _ => none
  | qc :: rest, qco, c => if qc < qp then search qp rest qc (c + 1) else some (c, (qp - qco) / (qc - qco))

/-- **The interpolation never divides by zero and DELTA lies in (0, 1].**  DEPTHX 23 returns
before the search when QP <= 0, so the search starts with QCO = 0 < QP. -/
theorem search_delta (qp : Rat) : ∀ (rows : List Rat) (qco : Rat) (c c' : Nat) (d : Rat),
    qco < qp → search qp rows qco c = some (c', d) → 0 < d ∧ d ≤ 1 := by
  intro rows
  induction rows with
  | nil => intro qco c c' d _ h; simp [search] at h
  | cons qc rest ih =>
    intro qco c c' d hq h
    unfold search at h
    split at h
    · exact ih qc (c + 1) c' d (by assumption) h
    · have hge : qp ≤ qc := by grind
      have e : d = (qp - qco) / (qc - qco) := by grind
      subst e
      have hden : 0 < qc - qco := by grind
      exact ⟨div_pos' (by grind) hden, div_le_one' hden (by grind)⟩

/-- The cell returned is the row at which the search stopped. -/
theorem search_cell (qp : Rat) : ∀ (rows : List Rat) (qco : Rat) (c c' : Nat) (d : Rat),
    search qp rows qco c = some (c', d) → c ≤ c' ∧ c' < c + rows.length := by
  intro rows
  induction rows with
  | nil => intro qco c c' d h; simp [search] at h
  | cons qc rest ih =>
    intro qco c c' d h
    unfold search at h
    split at h
    · have := ih qc (c + 1) c' d h
      simp only [List.length_cons]; omega
    · have e : c' = c := by grind
      simp only [List.length_cons]; omega

/-- DEPTHX 43: the depth for a cell and a DELTA. -/
def depthOf (c : Nat) (delta deep : Rat) : Rat := (4/100) * (c + delta) * deep

/-- The depth returned lies in the cell: above row c, at most row c+1. -/
theorem depthOf_in_cell (c : Nat) (d deep : Rat) (hd0 : 0 < d) (hd1 : d ≤ 1) (hdeep : 0 < deep) :
    (4/100) * c * deep < depthOf c d deep ∧ depthOf c d deep ≤ (4/100) * (c + 1) * deep := by
  unfold depthOf
  have a : 0 < (4/100 : Rat) * (d * deep) := Rat.mul_pos (by decide +kernel) (Rat.mul_pos hd0 hdeep)
  have b : (4/100 : Rat) * (d * deep) ≤ (4/100) * (1 * deep) :=
    Rat.mul_le_mul_of_nonneg_left (Rat.mul_le_mul_of_nonneg_right hd1 (Rat.le_of_lt hdeep))
      (by decide +kernel)
  constructor <;> grind

/-! ## Three of the workbench's ten defects are in this routine

### Defect 3 (DEPTHX 56): the rectangle's "hydraulic radius" is its wetted perimeter
```fortran
      IF(NTYPE.EQ. 2) HRAD=WIDE(N)+2.*(I-1)/25.*DEEP(N)                 DEPTHX 56
```
-/
/-- As printed, for a rectangle of width `w` at depth `y` = (I-1)/25 x DEEP. -/
def rectHradDepthxPrinted (w y : Rat) : Rat := w + 2 * y
/-- The radius: area over wetted perimeter. -/
def rectHradTrue (w y : Rat) : Rat := w * y / (w + 2 * y)

/-- The printed value is the wetted perimeter P; the radius is A/P.  Because
P^2 >= 8 A for every rectangle, the printed value is at least 8 A / P ... -/
theorem rect_perimeter_sq (w y : Rat) : 8 * (w * y) ≤ (w + 2 * y) * (w + 2 * y) := by
  have := sq_nonneg' (w - 2 * y)
  grind

/-- ...that is, never less than eight times the true radius (lengths in feet). -/
theorem rect_printed_ge_8_true (w y : Rat) (hw : 0 < w) (hy : 0 < y) :
    8 * rectHradTrue w y ≤ rectHradDepthxPrinted w y := by
  unfold rectHradTrue rectHradDepthxPrinted
  have hp : 0 < w + 2 * y := by grind
  have h := div_le_of_le_sq hp (rect_perimeter_sq w y)
  have e : 8 * (w * y / (w + 2 * y)) = 8 * (w * y) / (w + 2 * y) := by
    rw [Rat.div_def, Rat.div_def, ← Rat.mul_assoc]
  rw [e]; exact h

/-- A 4-ft by 1-ft flow: printed 6, true 2/3. -/
example : rectHradDepthxPrinted 4 1 = 6 ∧ rectHradTrue 4 1 = 2/3 := by decide +kernel

/-! ### Defect 1 (DEPTHX 95): the trapezoid's normal depth divides by the bottom width only
```fortran
      HRAD=AREA/(WIDE(N)+DTEMP*SROOTS)                                  DEPTHX 95
```
DTEMP is set nowhere in the program.  On a machine that starts storage at zero the wetted
perimeter is just WIDE(N). -/
def trapHradPrinted (area wide dtemp sroots : Rat) : Rat := area / (wide + dtemp * sroots)
def trapHradFixed (area wide yi sroots : Rat) : Rat := area / (wide + yi * sroots)

/-- With DTEMP = 0 the printed radius is the area over the bottom width, and is never less
than the radius (strictly more whenever there is depth and a sloping side). -/
theorem trap_printed_ge_fixed (area wide yi sroots : Rat) (ha : 0 ≤ area) (hw : 0 < wide)
    (hy : 0 ≤ yi) (hs : 0 ≤ sroots) :
    trapHradFixed area wide yi sroots ≤ trapHradPrinted area wide 0 sroots := by
  unfold trapHradFixed trapHradPrinted
  have hp : 0 ≤ yi * sroots := Rat.mul_nonneg hy hs
  have e : wide + 0 * sroots = wide := by grind
  rw [e]
  exact div_le_div_left' ha hw (by grind)

/-- With vertical sides too (so the section is a rectangle), the printed radius of a
trapezoid is the depth itself, where the true radius is always less than the depth. -/
theorem trap_printed_is_depth_for_rectangle (wide yi sroots : Rat) (hw : 0 < wide) :
    trapHradPrinted (yi * wide) wide 0 sroots = yi := by
  unfold trapHradPrinted; grind

/-- Bottom 9 ft, side slopes 3 and 3 (SROOTS = 2 sqrt 10, taken here as 6.3246), depth 2 ft:
area 30 ft2; printed radius 3.33 ft, fixed 1.39 ft. -/
example : trapHradPrinted 30 9 0 (63246/10000) = 10/3 := by decide +kernel
example : trapHradFixed 30 9 2 (63246/10000) = 30 / (9 + 2 * (63246/10000)) := by decide +kernel

end Extran3
