/-!
# Fortran intrinsics over exact rationals

Everything in this project is stated over `Rat`: exact arithmetic, no rounding.  Single
precision, SQRT, EXP and the fractional powers of the listing are not modelled; where the
code uses one, the Lean takes its value as a parameter with the properties the theorem needs.
-/
namespace Extran3

/-- AMAX1. -/
def amax1 (a b : Rat) : Rat := if a ≤ b then b else a
/-- AMIN1. -/
def amin1 (a b : Rat) : Rat := if a ≤ b then a else b
/-- ABS. -/
def absq (a : Rat) : Rat := if a < 0 then -a else a
/-- SIGN(1.,x): +1 for x >= 0 (including zero), -1 otherwise. -/
def sign1 (x : Rat) : Rat := if x < 0 then -1 else 1

theorem absq_nonneg (a : Rat) : 0 ≤ absq a := by unfold absq; split <;> grind
theorem amax1_ge_left (a b : Rat) : a ≤ amax1 a b := by unfold amax1; split <;> grind
theorem amax1_ge_right (a b : Rat) : b ≤ amax1 a b := by unfold amax1; split <;> grind
theorem amin1_le_left (a b : Rat) : amin1 a b ≤ a := by unfold amin1; split <;> grind
theorem amin1_le_right (a b : Rat) : amin1 a b ≤ b := by unfold amin1; split <;> grind

/-- A quotient of a non-negative by a positive is non-negative. -/
theorem div_nonneg' {a b : Rat} (ha : 0 ≤ a) (hb : 0 < b) : 0 ≤ a / b := by
  rw [Rat.div_def]; exact Rat.mul_nonneg ha (Rat.le_of_lt (Rat.inv_pos.mpr hb))

theorem div_pos' {a b : Rat} (ha : 0 < a) (hb : 0 < b) : 0 < a / b := by
  rw [Rat.div_def]; exact Rat.mul_pos ha (Rat.inv_pos.mpr hb)

theorem half_nonneg {d : Rat} (h : 0 ≤ d) : 0 ≤ d / 2 := div_nonneg' h (by grind)

/-- Dividing by something at least 1 does not enlarge a non-negative number. -/
theorem div_le_self' {a b : Rat} (ha : 0 ≤ a) (hb : 1 ≤ b) : a / b ≤ a := by
  have hb0 : 0 < b := by grind
  have hq : 0 ≤ a / b := div_nonneg' ha hb0
  have e : a / b * b = a := by grind
  have : a / b * 1 ≤ a / b * b := Rat.mul_le_mul_of_nonneg_left hb hq
  grind

/-- A square is never negative. -/
theorem sq_nonneg' (x : Rat) : 0 ≤ x * x := by
  rcases Rat.le_total (a := 0) (b := x) with h | h
  · exact Rat.mul_nonneg h h
  · have : 0 ≤ (-x) * (-x) := Rat.mul_nonneg (by grind) (by grind)
    grind

/-- a <= b and b > 0 give a/b <= 1. -/
theorem div_le_one' {a b : Rat} (hb : 0 < b) (h : a ≤ b) : a / b ≤ 1 := by
  have h1 : a * b⁻¹ ≤ b * b⁻¹ := Rat.mul_le_mul_of_nonneg_right h (Rat.le_of_lt (Rat.inv_pos.mpr hb))
  have h2 : b * b⁻¹ = 1 := Rat.mul_inv_cancel b (by grind)
  rw [Rat.div_def]; grind

/-- A larger positive divisor gives a smaller (or equal) quotient of a non-negative number. -/
theorem div_le_div_left' {a b c : Rat} (ha : 0 ≤ a) (hb : 0 < b) (hbc : b ≤ c) : a / c ≤ a / b := by
  have hc : 0 < c := by grind
  have hbi := Rat.inv_pos.mpr hb
  have hci := Rat.inv_pos.mpr hc
  have e1 : b * b⁻¹ = 1 := Rat.mul_inv_cancel b (by grind)
  have e2 : c * c⁻¹ = 1 := Rat.mul_inv_cancel c (by grind)
  have h := Rat.mul_le_mul_of_nonneg_right hbc (Rat.le_of_lt (Rat.mul_pos hbi hci))
  have l : b * (b⁻¹ * c⁻¹) = c⁻¹ := by rw [← Rat.mul_assoc, e1, Rat.one_mul]
  have r : c * (b⁻¹ * c⁻¹) = b⁻¹ := by
    rw [Rat.mul_comm b⁻¹ c⁻¹, ← Rat.mul_assoc, e2, Rat.one_mul]
  rw [l, r] at h
  rw [Rat.div_def, Rat.div_def]
  exact Rat.mul_le_mul_of_nonneg_left h ha

/-- a <= P x P and P > 0 give a/P <= P. -/
theorem div_le_of_le_sq {a P : Rat} (hp : 0 < P) (h : a ≤ P * P) : a / P ≤ P := by
  have h2 := Rat.mul_le_mul_of_nonneg_right h (Rat.le_of_lt (Rat.inv_pos.mpr hp))
  have e : P * P * P⁻¹ = P := by
    rw [Rat.mul_assoc, Rat.mul_inv_cancel P (by grind), Rat.mul_one]
  rw [e] at h2
  rw [Rat.div_def]; exact h2

end Extran3
