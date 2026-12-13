import Extran3.Basic
import Extran3.Tables
/-!
# HYDRAD: area, surface width and hydraulic radius of a conduit at a depth

```fortran
  120 FDEPTH=DEPTH/DEEP(N)                                              HYDRAD 24
      IF(FDEPTH-1.) 140,140,160                                         HYDRAD 25
  140 I=1+IFIX(FDEPTH/0.04)                                             HYDRAD 28
      DELTA=(FDEPTH-0.04*FLOAT(I-1))/0.04                               HYDRAD 29
      WIDTH = WIDE(N)*(TWNORM(I,NTYPE)+(TWNORM(I+1,NTYPE)-TWNORM(I,NTYPE HYDRAD 30
     1))*DELTA)
  160 WIDTH = 0.                                                        HYDRAD 39
      AREA=AFULL(N)                                                     HYDRAD 40
      HRAD=RFULL(N)                                                     HYDRAD 41
  180 WIDTH=WIDE(N)                                                     HYDRAD 45
      AREA=WIDTH*DEPTH                                                  HYDRAD 46
      HRAD=AREA/(WIDTH+2.*DEPTH)                                        HYDRAD 47
      HRAD=AMAX1(HRAD,0.01)                                             HYDRAD 48
```
-/
namespace Extran3

/-! ## The tabulated shapes (classes 1, 3, 4, 5) -/

/-- HYDRAD 30-35: one table lookup.  `lo` is row I, `hi` is row I+1. -/
def interp (lo hi delta : Rat) : Rat := lo + (hi - lo) * delta

/-- HYDRAD 28-29 in exact arithmetic: with c = I-1 the cell and f the relative depth,
DELTA = (f - 0.04 c)/0.04 = 25 f - c. -/
def deltaOf (f : Rat) (c : Nat) : Rat := (f - (4/100) * c) / (4/100)

theorem deltaOf_eq (f : Rat) (c : Nat) : deltaOf f c = 25 * f - c := by
  unfold deltaOf; grind

/-- If c <= 25 f < c + 1 (which is what IFIX gives), DELTA lies in [0, 1). -/
theorem delta_range (f : Rat) (c : Nat) (h1 : (c : Rat) ≤ 25 * f) (h2 : 25 * f < c + 1) :
    0 ≤ deltaOf f c ∧ deltaOf f c < 1 := by
  rw [deltaOf_eq]; constructor <;> grind

/-- A lookup lies between the two rows it interpolates. -/
theorem interp_between (lo hi d : Rat) (h : lo ≤ hi) (h0 : 0 ≤ d) (h1 : d ≤ 1) :
    lo ≤ interp lo hi d ∧ interp lo hi d ≤ hi := by
  unfold interp
  have a : 0 ≤ (hi - lo) * d := Rat.mul_nonneg (by grind) h0
  have b : (hi - lo) * d ≤ (hi - lo) * 1 := Rat.mul_le_mul_of_nonneg_left h1 (by grind)
  constructor <;> grind

/-- Inside one cell a rising table gives a rising value. -/
theorem interp_mono (lo hi d e : Rat) (h : lo ≤ hi) (hde : d ≤ e) :
    interp lo hi d ≤ interp lo hi e := by
  unfold interp
  have : (hi - lo) * d ≤ (hi - lo) * e := Rat.mul_le_mul_of_nonneg_left hde (by grind)
  grind

/-- **Exactly full.**  HYDRAD 25 sends FDEPTH = 1 to the table branch (140, 140, 160), where
I = 1 + IFIX(1/0.04) = 26 and the code reads row I+1 = 27, one past the end of a 26-row
column.  DELTA is exactly 0 there, so in exact arithmetic the stray row is multiplied by
zero and the result is row 26, whatever row 27 holds. -/
theorem full_depth_cell : deltaOf 1 25 = 0 := by rw [deltaOf_eq]; grind
theorem interp_ignores_next_row (lo stray : Rat) : interp lo stray 0 = lo := by
  unfold interp; grind

/-- Area as HYDRAD returns it for a tabulated class `k` (0-based) at relative depth `f` in
cell `c`: AFULL times the interpolated ANORM. -/
def tabArea (afull : Rat) (k c : Nat) (f : Rat) : Rat :=
  afull * interp ((anorm k c : Nat) / 10000) ((anorm k (c + 1) : Nat) / 10000) (deltaOf f c)

private theorem inv10k_pos : (0 : Rat) < (10000 : Rat)⁻¹ := Rat.inv_pos.mpr (by grind)

private theorem div10k_le {x y : Rat} (h : x ≤ y) : x / 10000 ≤ y / 10000 := by
  rw [Rat.div_def, Rat.div_def]
  exact Rat.mul_le_mul_of_nonneg_right h (Rat.le_of_lt inv10k_pos)

private theorem natcast_div_le {a b : Nat} (h : a ≤ b) : (a : Rat) / 10000 ≤ (b : Rat) / 10000 :=
  div10k_le (by exact_mod_cast h)

/-- **Area never falls as depth rises**, for every tabulated class, across the whole table.
`c` and `c'` are the cells IFIX picks for depths `f <= g`. -/
theorem tabArea_mono (afull : Rat) (ha : 0 ≤ afull) (k : Nat) (hk : k < 5)
    (f g : Rat) (c c' : Nat) (hfg : f ≤ g)
    (hc1 : (c : Rat) ≤ 25 * f) (hc2 : 25 * f < c + 1)
    (hd1 : (c' : Rat) ≤ 25 * g) (hd2 : 25 * g < c' + 1) (hc' : c' ≤ 24) :
    tabArea afull k c f ≤ tabArea afull k c' g := by
  unfold tabArea
  apply Rat.mul_le_mul_of_nonneg_left _ ha
  have hcc : c ≤ c' := by
    rcases Nat.lt_or_ge c' c with h | h
    · have : (c' : Rat) + 1 ≤ (c : Rat) := by exact_mod_cast h
      grind
    · exact h
  have r1 := delta_range f c hc1 hc2
  have r2 := delta_range g c' hd1 hd2
  have s1 : ((anorm k c : Nat) : Rat) / 10000 ≤ ((anorm k (c + 1) : Nat) : Rat) / 10000 :=
    natcast_div_le (Nat.le_of_lt (anorm_strict k hk c (by omega)))
  have s2 : ((anorm k c' : Nat) : Rat) / 10000 ≤ ((anorm k (c' + 1) : Nat) : Rat) / 10000 :=
    natcast_div_le (Nat.le_of_lt (anorm_strict k hk c' (by omega)))
  rcases Nat.lt_or_ge c c' with h | h
  · have b1 := (interp_between _ _ _ s1 r1.1 (by grind)).2
    have b2 := (interp_between _ _ _ s2 r2.1 (by grind)).1
    have mid : ((anorm k (c + 1) : Nat) : Rat) / 10000 ≤ ((anorm k c' : Nat) : Rat) / 10000 :=
      natcast_div_le (anorm_mono k hk (c + 1) c' (by omega) (by omega))
    grind
  · have e : c = c' := by omega
    subst e
    apply interp_mono _ _ _ _ s1
    rw [deltaOf_eq, deltaOf_eq]; grind

/-- Area stays between 0 and AFULL. -/
theorem tabArea_bounds (afull : Rat) (ha : 0 ≤ afull) (k : Nat) (hk : k < 5) (f : Rat) (c : Nat)
    (hc1 : (c : Rat) ≤ 25 * f) (hc2 : 25 * f < c + 1) (hc : c ≤ 24) :
    0 ≤ tabArea afull k c f ∧ tabArea afull k c f ≤ afull := by
  unfold tabArea
  have r := delta_range f c hc1 hc2
  have s : ((anorm k c : Nat) : Rat) / 10000 ≤ ((anorm k (c + 1) : Nat) : Rat) / 10000 :=
    natcast_div_le (Nat.le_of_lt (anorm_strict k hk c (by omega)))
  have b := interp_between _ _ _ s r.1 (by grind)
  have lo : (0 : Rat) ≤ ((anorm k c : Nat) : Rat) / 10000 :=
    div_nonneg' (by exact_mod_cast Nat.zero_le _) (by grind)
  have hi : ((anorm k (c + 1) : Nat) : Rat) / 10000 ≤ 1 := by
    have h1 := anorm_mono k hk (c + 1) 25 (by omega) (by omega)
    have h2 := (anorm_ends k hk).2
    have h3 : ((anorm k (c + 1) : Nat) : Rat) ≤ (10000 : Rat) := by exact_mod_cast (h2 ▸ h1)
    have h4 := div10k_le h3
    have h5 : (10000 : Rat) / 10000 = 1 := by grind
    rw [h5] at h4; exact h4
  constructor
  · exact Rat.mul_nonneg ha (by grind)
  · have : afull * interp ((anorm k c : Nat) / 10000) ((anorm k (c + 1) : Nat) / 10000) (deltaOf f c)
        ≤ afull * 1 := Rat.mul_le_mul_of_nonneg_left (by grind) ha
    grind

/-! ## The surface width a junction sees as a circular pipe fills

At exactly full depth the table still gives width (rows 25 and 26 are equal and not zero);
one step above, HYDRAD 39 gives none.  The junction's surface area is built from these
widths (HEAD 64-65), so it drops from a finite value to zero as the pipe crosses its crown. -/
def widthAt (wide : Rat) (k c : Nat) (f : Rat) : Rat :=
  if f ≤ 1 then wide * interp ((twnorm k c : Nat) / 10000) ((twnorm k (c + 1) : Nat) / 10000) (deltaOf f c)
  else 0

/-- A 4-ft circular pipe exactly full: 0.3919 x 4 = 1.5676 ft of surface width. -/
example : widthAt 4 0 25 1 = 15676 / 10000 := by decide +kernel
/-- Any depth above full: none. -/
theorem width_above_full (wide : Rat) (k c : Nat) (f : Rat) (h : 1 < f) : widthAt wide k c f = 0 := by
  unfold widthAt; split <;> grind

/-! ## Rectangular section (class 2), HYDRAD 45-48 -/

/-- Area as printed: WIDE x DEPTH, at any depth. -/
def rectAreaPrinted (wide depth : Rat) : Rat := wide * depth
/-- Width as printed: WIDE, at any depth. -/
def rectWidthPrinted (wide _depth : Rat) : Rat := wide
/-- Radius as printed. -/
def rectHradPrinted (wide depth : Rat) : Rat := amax1 (wide * depth / (wide + 2 * depth)) (1/100)

/-- **Defect 9 of the workbench's list (HYDRAD 45): a closed rectangle never runs full.**
Above its crown the area as printed is larger than the full area WIDE x DEEP, and keeps
growing with depth. -/
theorem rect_printed_exceeds_full (wide deep depth : Rat) (hw : 0 < wide) (hd : deep < depth) :
    wide * deep < rectAreaPrinted wide depth := by
  unfold rectAreaPrinted
  have : 0 < wide * (depth - deep) := Rat.mul_pos hw (by grind)
  grind

/-- ...and it keeps its full surface width, so a surcharged rectangular pipe goes on
feeding surface area to its junctions. -/
theorem rect_printed_keeps_width (wide depth : Rat) : rectWidthPrinted wide depth = wide := rfl

/-- The fix (`180 IF(DEPTH.GE.DEEP(N)) GO TO 160`): full-pipe values at and above the crown. -/
def rectAreaFixed (wide deep depth : Rat) : Rat := if deep ≤ depth then wide * deep else wide * depth
def rectWidthFixed (wide deep depth : Rat) : Rat := if deep ≤ depth then 0 else wide

theorem rect_fixed_le_full (wide deep depth : Rat) (hw : 0 ≤ wide) :
    rectAreaFixed wide deep depth ≤ wide * deep := by
  unfold rectAreaFixed; split
  · grind
  · have : wide * depth ≤ wide * deep := Rat.mul_le_mul_of_nonneg_left (by grind) hw
    exact this

/-- The fixed area is continuous at the crown: both branches give WIDE x DEEP there. -/
theorem rect_fixed_continuous (wide deep : Rat) : rectAreaFixed wide deep deep = wide * deep := by
  unfold rectAreaFixed; split <;> grind

/-- Worked values, 4 ft wide by 3 ft deep, at a depth of 5 ft: 20 ft2 as printed, 12 fixed. -/
example : rectAreaPrinted 4 5 = 20 := by decide +kernel
example : rectAreaFixed 4 3 5 = 12 := by decide +kernel
example : rectHradPrinted 4 5 = 10/7 := by decide +kernel

/-! ## Trapezoid (class 6), HYDRAD 52-62, and the two copies of its area in DEPTHX

```fortran
      WIDTH=WIDE(N)+DEPTT*(STHETA(N)+SPHI(N))                           HYDRAD 58
      AREA=DEPTT*(WIDE(N)+(DEPTT/2.)*(STHETA(N)+SPHI(N)))               HYDRAD 59
      WIDTH=YI*(STHETA(N)+SPHI(N))+WIDE(N)                              DEPTHX 76
      AREA=0.5*YI*(WIDTH+WIDE(N))                                       DEPTHX 77
      AREA=YI*(WIDE(N)+YI/2.*(STHETA(N)+SPHI(N)))                       DEPTHX 94
```
-/
def trapWidth (wide s1 s2 y : Rat) : Rat := wide + y * (s1 + s2)
def trapAreaHydrad (wide s1 s2 y : Rat) : Rat := y * (wide + (y / 2) * (s1 + s2))
def trapAreaDepthxYc (wide s1 s2 y : Rat) : Rat := (1/2) * y * ((y * (s1 + s2) + wide) + wide)
def trapAreaDepthxYn (wide s1 s2 y : Rat) : Rat := y * (wide + y / 2 * (s1 + s2))

/-- The three codings of the trapezoid's area are the same function. -/
theorem trap_area_three_codings (wide s1 s2 y : Rat) :
    trapAreaHydrad wide s1 s2 y = trapAreaDepthxYc wide s1 s2 y ∧
    trapAreaHydrad wide s1 s2 y = trapAreaDepthxYn wide s1 s2 y := by
  unfold trapAreaHydrad trapAreaDepthxYc trapAreaDepthxYn; constructor <;> grind

/-- The area is the mean of bottom and top width times the depth. -/
theorem trap_area_is_mean_width (wide s1 s2 y : Rat) :
    trapAreaHydrad wide s1 s2 y = y * (wide + trapWidth wide s1 s2 y) / 2 := by
  unfold trapAreaHydrad trapWidth; grind

/-- Raising the depth by `d` adds exactly the width at the midpoint times `d`.  This is why a
half-step (midpoint) surface area is the right one for a trapezoid. -/
theorem trap_area_midpoint (wide s1 s2 y d : Rat) :
    trapAreaHydrad wide s1 s2 (y + d) - trapAreaHydrad wide s1 s2 y
      = trapWidth wide s1 s2 (y + d / 2) * d := by
  unfold trapAreaHydrad trapWidth; grind

/-- Area rises with depth (non-negative bottom width and side slopes). -/
theorem trap_area_mono (wide s1 s2 y d : Rat) (hw : 0 ≤ wide) (hs : 0 ≤ s1 + s2) (hy : 0 ≤ y)
    (hd : 0 ≤ d) : trapAreaHydrad wide s1 s2 y ≤ trapAreaHydrad wide s1 s2 (y + d) := by
  have e := trap_area_midpoint wide s1 s2 y d
  have w : 0 ≤ trapWidth wide s1 s2 (y + d / 2) := by
    unfold trapWidth
    have hh := half_nonneg hd
    have : 0 ≤ (y + d / 2) * (s1 + s2) := Rat.mul_nonneg (by grind) hs
    grind
  have : 0 ≤ trapWidth wide s1 s2 (y + d / 2) * d := Rat.mul_nonneg w hd
  grind

/-- HYDRAD 53-57: a trapezoid is an open channel; above DEEP the depth used is DEEP, so area
and width stop growing but never go to the full-pipe branch (the width is never zero). -/
def trapDepthUsed (deep depth : Rat) : Rat := if depth - deep ≤ 0 then depth else deep
theorem trap_depth_capped (deep depth : Rat) : trapDepthUsed deep depth ≤ deep := by
  unfold trapDepthUsed; split <;> grind

end Extran3
