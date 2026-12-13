import Extran3.Momentum
/-!
# Four forms of the reversal rule (finding X3-10, stage 4)

The listing, TRANSX 258 (QT is the half-step flow, Q the full-step flow):
```fortran
      IF(DIRQT/DIRQ.LT.0.) Q(N)=0.001*DIRQ                              TRANSX 258
```
EPA SWMM 5.2.4, dwflow.c 261-267 (qLast is the flow of the previous iteration of the same
time step, omega = 0.5):
```c
    if ( steps > 0 )
    {
        q = (1.0 - omega) * qLast + omega * q;
        if ( q * qLast < 0.0 ) q = 0.001 * SGN(q);
    }
```
The trial forms of `engine/reversal_variants.py`: remove; average on a reversal; SWMM 5's form
put in place of the listing's line.
-/
namespace Extran3

/-- "Reversal" as TRANSX 256-258 tests it: SIGN(1.,0.) is +1, so zero counts as forward. -/
def reverses (qt q : Rat) : Prop := (qt < 0 ∧ 0 ≤ q) ∨ (0 ≤ qt ∧ q < 0)

/-- Trial form a: on a reversal take the mean of the two flows. -/
def avgRule (qt q : Rat) : Rat := if sign1 qt / sign1 q < 0 then (qt + q) / 2 else q

/-- SWMM 5's two lines: relax, then 0.001 in the new direction if the relaxed flow still has
the opposite sign to the old one. -/
def swmm5Rule (qLast q : Rat) : Rat :=
  let r := (qLast + q) / 2
  if r * qLast < 0 then (1/1000) * (if r < 0 then -1 else 1) else r

private theorem two_mul_half (x : Rat) : 2 * (x / 2) = x := by
  rw [Rat.div_def, ← Rat.mul_assoc, Rat.mul_comm 2 x, Rat.mul_assoc,
      Rat.mul_inv_cancel 2 (by decide), Rat.mul_one]

private theorem mul_neg_iff (a b : Rat) : a * b < 0 ↔ (a < 0 ∧ 0 < b) ∨ (0 < a ∧ b < 0) := by
  constructor
  · intro h
    by_cases ha : a < 0
    · by_cases hb : 0 < b
      · exact Or.inl ⟨ha, hb⟩
      · have := Rat.mul_nonneg (a := -a) (b := -b) (by grind) (by grind)
        grind
    · by_cases hb : b < 0
      · by_cases ha0 : 0 < a
        · exact Or.inr ⟨ha0, hb⟩
        · have : a = 0 := by grind
          subst this; simp at h
      · have := Rat.mul_nonneg (a := a) (b := b) (by grind) (by grind)
        grind
  · intro h
    rcases h with ⟨ha, hb⟩ | ⟨ha, hb⟩
    · have := Rat.mul_pos (a := -a) (b := b) (by grind) hb
      grind
    · have := Rat.mul_pos (a := a) (b := -b) ha (by grind)
      grind

/-- The relaxed flow has the opposite sign to the old one exactly when the new flow is
opposite and larger in size. -/
theorem relaxed_reverses_iff (qLast q : Rat) :
    (qLast + q) / 2 * qLast < 0 ↔ (0 < qLast ∧ q < -qLast) ∨ (qLast < 0 ∧ -qLast < q) := by
  have hr := two_mul_half (qLast + q)
  generalize (qLast + q) / 2 = r at hr ⊢
  rw [mul_neg_iff]
  constructor <;> intro h <;> grind

/-- So SWMM 5's form throws a flow away on fewer inputs than the listing's: whenever it does,
the two flows have opposite signs and the listing's line would have acted too. -/
theorem swmm5_acts_less (qLast q : Rat) (h : (qLast + q) / 2 * qLast < 0) : reverses qLast q := by
  rcases (relaxed_reverses_iff qLast q).mp h with ⟨hl, hq⟩ | ⟨hl, hq⟩
  · right; exact ⟨by grind, by grind⟩
  · left; exact ⟨hl, by grind⟩

/-- A reversal to a smaller flow: the listing leaves 0.001 cfs, SWMM 5's form leaves the mean. -/
example : noReversal 100 (-80) = -(1/1000) := by decide +kernel
example : swmm5Rule 100 (-80) = 10 := by decide +kernel
/-- A reversal to a larger flow: both leave 0.001 cfs in the new direction. -/
example : swmm5Rule 100 (-120) = -(1/1000) := by decide +kernel
example : avgRule 100 (-120) = -10 := by decide +kernel

private theorem le_absq (x : Rat) : x ≤ absq x := by unfold absq; split <;> grind
private theorem neg_le_absq (x : Rat) : -x ≤ absq x := by unfold absq; split <;> grind

/-- The mean of two flows of opposite sign is at most half the larger of them: trial form a
cannot enlarge a flow. -/
theorem avg_bounded (qt q : Rat) (h : reverses qt q) :
    2 * absq ((qt + q) / 2) ≤ amax1 (absq qt) (absq q) := by
  have hr := two_mul_half (qt + q)
  have a1 := le_absq qt
  have a2 := neg_le_absq qt
  have b1 := le_absq q
  have b2 := neg_le_absq q
  have m1 := amax1_ge_left (absq qt) (absq q)
  have m2 := amax1_ge_right (absq qt) (absq q)
  generalize (qt + q) / 2 = r at hr ⊢
  generalize amax1 (absq qt) (absq q) = M at m1 m2 ⊢
  generalize absq qt = A at a1 a2 m1
  generalize absq q = B at b1 b2 m2
  unfold reverses at h
  unfold absq
  rcases h with ⟨h1, h2⟩ | ⟨h1, h2⟩ <;> split <;> grind

end Extran3
