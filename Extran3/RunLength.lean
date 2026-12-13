/-!
# TRANSX: how many time steps a run takes (listing lines 105-108)

```fortran
      MP=(NTCYC+99)/100                                   TRANSX 105
      DO 760 MCY=1,NTCYC,MP                               TRANSX 106
      NPTOT=NPTOT+1                                       TRANSX 107
      DO 640 MCYY=1,MP                                    TRANSX 108
```
The outer loop runs once for MCY = 1, 1+MP, 1+2MP, ... while MCY <= NTCYC.  Each pass runs
MP time steps and stores one point for the printer plots (TPLT, YPLT, QPLT are 102 long).
-/
namespace Extran3

/-- TRANSX 105. -/
def mp (ntcyc : Nat) : Nat := (ntcyc + 99) / 100

/-- Passes of the DO 760 loop: MCY = 1, 1+MP, ... <= NTCYC. -/
def passes (ntcyc : Nat) : Nat := (ntcyc - 1) / mp ntcyc + 1

/-- Time steps actually run. -/
def stepsRun (ntcyc : Nat) : Nat := mp ntcyc * passes ntcyc

theorem mp_pos (n : Nat) (h : 1 ≤ n) : 1 ≤ mp n := by unfold mp; omega

/-- The run is never shorter than the card asks. -/
theorem stepsRun_ge (n : Nat) (h : 1 ≤ n) : n ≤ stepsRun n := by
  unfold stepsRun passes
  have hm := mp_pos n h
  generalize mp n = m at *
  have := Nat.div_add_mod (n - 1) m
  have := Nat.mod_lt (n - 1) hm
  rw [Nat.mul_add, Nat.mul_one]
  omega

/-- It overruns by less than one pass. -/
theorem stepsRun_lt (n : Nat) (h : 1 ≤ n) : stepsRun n < n + mp n := by
  unfold stepsRun passes
  have hm := mp_pos n h
  generalize mp n = m at *
  have := Nat.div_add_mod (n - 1) m
  rw [Nat.mul_add, Nat.mul_one]
  omega

/-- The run is exactly NTCYC steps when, and only when, MP divides NTCYC. -/
theorem stepsRun_eq_iff (n : Nat) (h : 1 ≤ n) : stepsRun n = n ↔ n % mp n = 0 := by
  unfold stepsRun passes
  have hm := mp_pos n h
  generalize mp n = m at *
  have h1 := Nat.div_add_mod (n - 1) m
  have h2 := Nat.mod_lt (n - 1) hm
  have h3 := Nat.div_add_mod n m
  have h4 := Nat.mod_lt n hm
  rw [Nat.mul_add, Nat.mul_one]
  constructor
  · intro e
    have : (m * ((n - 1) / m) + m) % m = 0 := by simp
    rw [e] at this; exact this
  · intro e
    rw [e] at h3
    have hk : n / m ≥ 1 := by
      rcases Nat.eq_zero_or_pos (n / m) with z | p
      · rw [z] at h3; omega
      · exact p
    have : (n - 1) / m = n / m - 1 := by
      apply Nat.div_eq_of_lt_le
      · have : m * (n / m - 1) = m * (n / m) - m := by rw [Nat.mul_sub, Nat.mul_one]
        rw [Nat.mul_comm]; omega
      · have : m * (n / m - 1 + 1) = m * (n / m) := by congr 1; omega
        rw [Nat.mul_comm]; omega
    rw [this]
    have : m * (n / m - 1) = m * (n / m) - m := by rw [Nat.mul_sub, Nat.mul_one]
    have : m ≤ m * (n / m) := Nat.le_mul_of_pos_right m hk
    omega

/-- At most 100 passes, so the 102-long plot arrays are never overrun. -/
theorem passes_le_100 (n : Nat) (h : 1 ≤ n) : passes n ≤ 100 := by
  unfold passes mp
  have hm : 1 ≤ (n + 99) / 100 := by omega
  have h1 := Nat.div_add_mod (n + 99) 100
  have h2 := Nat.mod_lt (n + 99) (by decide : 0 < 100)
  generalize (n + 99) / 100 = m at *
  have : (n - 1) / m < 100 := by
    apply Nat.div_lt_of_lt_mul
    omega
  omega

/-- The manual's and the corpus's run lengths. -/
example : stepsRun 1080 = 1089 := by decide
example : stepsRun 1440 = 1440 := by decide
example : stepsRun 2880 = 2900 := by decide
example : stepsRun 100 = 100 := by decide
example : stepsRun 101 = 102 := by decide
example : stepsRun 99999 = 100000 := by decide

end Extran3
