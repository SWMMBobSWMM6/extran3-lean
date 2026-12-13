import Extran3.Basic
import Extran3.Momentum
/-!
# INDATA: an orifice is made into a pipe (listing lines 392-398 and 739)

```fortran
      DEEP(N)=SQRT(4.*AORIF(I)/3.14159)                                 INDATA 392
      RFULL(N)=DEEP(N)/4.                                               INDATA 395
      CLEN=2.*DELT*SQRT(32.2*DEEP(N))                                   INDATA 396
      LEN(N)=AMAX1(200.,CLEN)                                           INDATA 397
      ROUGH(N)=1.49*RFULL(N)**.67/(CORIF(I)*SQRT(LEN(N)*64.4))          INDATA 398
 1820 ROUGH(N)=32.2*ROUGH(N)**2/2.208                                   INDATA 739
```
The powers of the radius are parameters here: `r134` stands for RFULL**1.34 (the square of
RFULL**.67) and `r133` for the HRAD**1.33333 of TRANSX 148.
-/
namespace Extran3

/-- INDATA 398 squared, then INDATA 739: the friction coefficient TRANSX uses. -/
def orificeRough (r134 cd len : Rat) : Rat :=
  (322/10) * ((149/100) * (149/100) * r134 / (cd * cd * (len * (644/10)))) / (2208/1000)

/-- **Steady flow in a full pipe, from the flow update itself.**  If the update returns the
flow it was given (Q = QO, no change of area along or in time), then
V^2 = g x dH x R^(4/3) / (ROUGH x LEN).  `k` is DELT2 x (ROUGH/R^1.33333) x V. -/
theorem steady_flow (v a dt g dh len rough r133 : Rat) (hv : 0 < v) (ha : 0 < a) (hdt : 0 < dt)
    (hr : 0 < r133) (hrough : 0 < rough) (hlen : 0 < len)
    (hsteady : flowUpd (v * a + dt * g * dh / len * a) (dt * (rough / r133) * v) = v * a) :
    v * v * (rough * len) = g * dh * r133 := by
  have hk : 0 ≤ dt * (rough / r133) * v :=
    Rat.mul_nonneg (Rat.mul_nonneg (Rat.le_of_lt hdt) (div_nonneg' (Rat.le_of_lt hrough) hr)) (Rat.le_of_lt hv)
  rw [flowUpd_eq _ _ hk] at hsteady
  have h1 : (1 : Rat) + dt * (rough / r133) * v ≠ 0 := by grind
  have e : v * a + dt * g * dh / len * a = v * a * (1 + dt * (rough / r133) * v) := by
    have := hsteady
    grind
  have hne1 : len ≠ 0 := by grind
  have hne2 : r133 ≠ 0 := by grind
  have hne3 : dt ≠ 0 := by grind
  have hne4 : a ≠ 0 := by grind
  -- dt g dh a / len = v a dt (rough / r133) v ; cancel dt and a, clear len and r133
  have e2 : dt * a * (g * dh * r133) = dt * a * (v * v * (rough * len)) := by grind
  have hda : dt * a ≠ 0 := by
    intro h0
    rcases Rat.mul_eq_zero.mp h0 with x | x
    · exact hne3 x
    · exact hne4 x
  have e3 : dt * a * (g * dh * r133 - v * v * (rough * len)) = 0 := by grind
  rcases Rat.mul_eq_zero.mp e3 with x | x
  · exact absurd x hda
  · grind

/-- **The orifice's pipe carries the orifice flow, almost.**  With the ROUGH of INDATA the
steady velocity satisfies V^2 = Cd^2 x 2g x dH x (2.208 / 1.49^2) x (R^1.33333 / R^1.34).
The orifice equation is V^2 = Cd^2 x 2g x dH.  Two rounded numbers separate them: 1.49 in
INDATA 398 against the 1.486 whose square is the 2.208 of INDATA 739, and the exponent
.67 against .66667. -/
theorem orifice_pipe_velocity (v dh len cd r133 r134 : Rat) (hcd : cd ≠ 0) (hlen : len ≠ 0)
    (hr : r134 ≠ 0)
    (hst : v * v * (orificeRough r134 cd len * len) = (322/10) * dh * r133) :
    v * v = cd * cd * (644/10) * dh * ((2208/1000) / ((149/100) * (149/100))) * (r133 / r134) := by
  unfold orificeRough at hst
  have hcc : cd * cd ≠ 0 := by
    intro h0
    rcases Rat.mul_eq_zero.mp h0 with x | x <;> exact hcd x
  have h644 : len * (644/10 : Rat) ≠ 0 := by
    intro h0
    rcases Rat.mul_eq_zero.mp h0 with x | x
    · exact hlen x
    · have : (644/10 : Rat) ≠ 0 := by decide +kernel
      exact this x
  have hden : cd * cd * (len * (644/10 : Rat)) ≠ 0 := by
    intro h0
    rcases Rat.mul_eq_zero.mp h0 with x | x
    · exact hcc x
    · exact h644 x
  -- x is 1.49^2 R^1.34 / (Cd^2 x 64.4 LEN), the square of the Manning n of INDATA 398
  have e1 : (149/100 : Rat) * (149/100) * r134 / (cd * cd * (len * (644/10))) * (cd * cd * (len * (644/10)))
      = (149/100) * (149/100) * r134 := by grind
  generalize (149/100 : Rat) * (149/100) * r134 / (cd * cd * (len * (644/10))) = x at hst e1
  have e3 : v * v * x * len = dh * r133 * (2208/1000) := by grind
  have e4 : v * v * ((149/100) * (149/100) * r134) = dh * r133 * (2208/1000) * (cd * cd * (644/10)) := by
    have : v * v * x * len * (cd * cd * (644/10)) = dh * r133 * (2208/1000) * (cd * cd * (644/10)) := by
      rw [e3]
    grind
  have e5 : v * v * r134 = cd * cd * (644/10) * dh * ((2208/1000) / ((149/100) * (149/100))) * r133 := by
    grind
  have e6 : v * v = v * v * r134 / r134 := by grind
  rw [e6, e5]; grind

/-- The constant: 2.208 / 1.49^2 = 0.99455, so with equal powers of the radius the pipe's
V^2 is 0.545 % under the orifice's and its flow about 0.27 % under. -/
example : ((2208/1000 : Rat) / ((149/100) * (149/100))) = 22080 / 22201 := by decide +kernel
example : (1 : Rat) - 22080 / 22201 < 55 / 10000 ∧ (54 / 10000 : Rat) < 1 - 22080 / 22201 := by
  decide +kernel

/-- INDATA 396-397: the pipe is made long enough that a pressure wave takes two time steps
to cross it.  `c` stands for SQRT(32.2 x DEEP). -/
theorem orifice_pipe_courant (c dt len : Rat) (hlen : amax1 200 (2 * dt * c) ≤ len) :
    2 * (c * dt) ≤ len := by
  have h := amax1_ge_right 200 (2 * dt * c)
  grind

/-- ...and never shorter than 200 ft, so a small orifice at a short time step is a 200-ft
pipe. -/
theorem orifice_pipe_min_length (c dt : Rat) : 200 ≤ amax1 200 (2 * dt * c) := amax1_ge_left _ _

end Extran3
