import Extran3.Basic
/-!
# Stage 5: why the surcharge iteration's answer depends on how many chainPasses it is given

The pass (TRANSX 330-344 with 562-563): every conduit touching a surcharged junction is
recomputed from the latest heads, then each surcharged junction is moved by its own residual
alone (a Jacobi step):
```fortran
  500 DENOM=SUMAL(J)                                                    TRANSX 324
      CORR=1.00                                                         TRANSX 327
      IF(NCHAN(J,2).EQ.0) CORR=0.60                                     TRANSX 329
      Y(J)=YT(J)+CORR*SUMQS(J)/DENOM                                    TRANSX 330
      IF((Y(J)+Z(J)).LT.GRELEV(J)) ERROR=ERROR+SUMQS(J)                 TRANSX 335
  562 DO 563 J=1,NJ                                                     TRANSX 342
      YT(J)=Y(J)                                                        TRANSX 344
```
EPA SWMM 5.2.4 does the same in `dynwave.c` (setNodeDepth): `dy = corr * dQ / denom;
yNew = yLast + dy;` with corr 1.0 or 0.6, repeated up to MAX_TRIALS times.

The model here is the smallest that shows the effect: two surcharged junctions in a chain.
Inflow `I` enters junction 1; a conduit of conductance `a` (its DQDH) joins 1 to 2; a conduit of
conductance `b` joins 2 to a free junction held at head `h0`.  Conduit flows are linear in the
head difference, which is what DQDH is the slope of.
-/
namespace Extran3

structure Chain where
  I : Rat
  a : Rat
  b : Rat
  h0 : Rat

/-- SUMQS at junction 1 and junction 2. -/
def r1 (c : Chain) (h1 h2 : Rat) : Rat := c.I - c.a * (h1 - h2)
def r2 (c : Chain) (h1 h2 : Rat) : Rat := c.a * (h1 - h2) - c.b * (h2 - c.h0)

/-- ERROR, the signed sum of TRANSX 335. -/
def errSum (c : Chain) (h1 h2 : Rat) : Rat := r1 c h1 h2 + r2 c h1 h2

/-- ERROR depends on the outlet alone: the flow between the two surcharged junctions cancels,
and the head of junction 1 does not enter at all. -/
theorem err_is_inflow_minus_outlet (c : Chain) (h1 h2 : Rat) :
    errSum c h1 h2 = c.I - c.b * (h2 - c.h0) := by
  unfold errSum r1 r2; grind

/-- Raising both heads by the same amount leaves junction 1's residual exactly where it was
and lowers junction 2's only through the outlet. -/
theorem uniform_rise (c : Chain) (h1 h2 d : Rat) :
    r1 c (h1 + d) (h2 + d) = r1 c h1 h2 ∧
    r2 c (h1 + d) (h2 + d) = r2 c h1 h2 - c.b * d := by
  unfold r1 r2; constructor <;> grind

/-- One pass: each junction moves by CORR x its own residual / its own DQDH sum (SUMAL).
Junction 1 is an upstream terminal (CORR 0.6, SUMAL = a); junction 2 has CORR 1 and
SUMAL = a + b. -/
def chainPass (c : Chain) (h : Rat × Rat) : Rat × Rat :=
  (h.1 + (6/10) * r1 c h.1 h.2 / c.a, h.2 + r2 c h.1 h.2 / (c.a + c.b))

def chainPasses (c : Chain) : Nat → Rat × Rat → Rat × Rat
  | 0, h => h
  | n + 1, h => chainPasses c n (chainPass c h)

/-- One pass lowers ERROR by b/(a+b) of junction 2's residual and no more.  With junction 1's residual
not negative, ERROR keeps at least the fraction a/(a+b) of itself: when the outlet conductance b
is small beside the conductance a inside the surcharged region, ERROR hardly falls from pass to
pass, and the heads go on moving. -/
theorem err_keeps_fraction (c : Chain) (h1 h2 : Rat) (ha : 0 < c.a) (hb : 0 < c.b)
    (p1 : 0 ≤ r1 c h1 h2) :
    c.a / (c.a + c.b) * errSum c h1 h2 ≤ errSum c (chainPass c (h1, h2)).1 (chainPass c (h1, h2)).2 := by
  have hab : 0 < c.a + c.b := by grind
  rw [err_is_inflow_minus_outlet, err_is_inflow_minus_outlet]
  simp only [chainPass]
  have e1 : errSum c h1 h2 = r1 c h1 h2 + r2 c h1 h2 := rfl
  generalize hq : r2 c h1 h2 / (c.a + c.b) = q
  have hq2 : q * (c.a + c.b) = r2 c h1 h2 := by
    rw [← hq, Rat.div_def, Rat.mul_assoc, Rat.inv_mul_cancel _ (by grind), Rat.mul_one]
  have hfrac : c.a / (c.a + c.b) * (c.a + c.b) = c.a := by
    rw [Rat.div_def, Rat.mul_assoc, Rat.inv_mul_cancel _ (by grind), Rat.mul_one]
  have herr : c.I - c.b * (h2 - c.h0) = r1 c h1 h2 + r2 c h1 h2 := by
    rw [← e1, err_is_inflow_minus_outlet]
  generalize hf : c.a / (c.a + c.b) = f at hfrac
  have hf0 : 0 ≤ f := by rw [← hf]; exact div_nonneg' (by grind) hab
  have hf1 : f ≤ 1 := by rw [← hf]; exact div_le_one' hab (by grind)
  have key : f * (r1 c h1 h2 + r2 c h1 h2) ≤ r1 c h1 h2 + r2 c h1 h2 - c.b * q := by
    have h3 : f * r1 c h1 h2 ≤ r1 c h1 h2 := by
      have := Rat.mul_le_mul_of_nonneg_right hf1 p1; grind
    have h4 : f * r2 c h1 h2 = c.a * q := by rw [← hq2, ← hfrac]; grind
    have h5 : r2 c h1 h2 = c.a * q + c.b * q := by rw [← hq2]; grind
    grind
  have e2 : c.I - c.b * (h2 + q - c.h0) = r1 c h1 h2 + r2 c h1 h2 - c.b * q := by
    have : c.b * (h2 + q - c.h0) = c.b * (h2 - c.h0) + c.b * q := by grind
    rw [this, ← herr]; grind
  rw [herr, e2]; exact key

/-- The two-junction chain with I = 10 cfs, a = 99, b = 1 and h0 = 0, both heads starting at
zero.  The steady answer is h2 = 10 ft, h1 = 10.10 ft.  The pass limit decides where a step
stops: junction 2 has risen 0.27 ft after 8 chainPasses, 1.05 ft after 30 and 3.12 ft after 100,
and ERROR is still 9.73, 8.95 and 6.88 cfs.  More chainPasses is a different answer, not a closer
look at the same one. -/
def demo : Chain := { I := 10, a := 99, b := 1, h0 := 0 }

example : (27 : Rat) / 100 < (chainPasses demo 8 (0, 0)).2 ∧ (chainPasses demo 8 (0, 0)).2 < 28 / 100 := by
  decide +kernel
example : (104 : Rat) / 100 < (chainPasses demo 30 (0, 0)).2 ∧ (chainPasses demo 30 (0, 0)).2 < 105 / 100 := by
  decide +kernel
example : (312 : Rat) / 100 < (chainPasses demo 100 (0, 0)).2 ∧ (chainPasses demo 100 (0, 0)).2 < 313 / 100 := by
  decide +kernel
example : (895 : Rat) / 100 < errSum demo (chainPasses demo 30 (0, 0)).1 (chainPasses demo 30 (0, 0)).2 := by
  decide +kernel


/-! ## Stage 6: a little storage at each surcharged junction

`engine/storage.patch.py` gives each surcharged junction a surface area AMIN, so its continuity
reads AMIN (Y - Y0) / DELT = SUMQS.  In the chain model that adds `sigma` = AMIN/DELT times the
rise since the start of the step to each residual. -/
structure ChainS where
  I : Rat
  a : Rat
  b : Rat
  h0 : Rat
  sigma : Rat
  h1o : Rat
  h2o : Rat

def r1s (c : ChainS) (h1 h2 : Rat) : Rat := c.I - c.a * (h1 - h2) - c.sigma * (h1 - c.h1o)
def r2s (c : ChainS) (h1 h2 : Rat) : Rat :=
  c.a * (h1 - h2) - c.b * (h2 - c.h0) - c.sigma * (h2 - c.h2o)

/-- Without storage, a step that has converged (both residuals zero) has put the heads at the
steady answer for the step's inflow, whatever they were at the start of the step: the whole
surcharged run is filled in one step.  The passes are what walk the heads there, which is why
the number allowed decides how far a step gets. -/
theorem no_storage_converged_is_steady (c : ChainS) (hs : c.sigma = 0)
    (h1 h2 : Rat) (e1 : r1s c h1 h2 = 0) (e2 : r2s c h1 h2 = 0) :
    c.b * (h2 - c.h0) = c.I ∧ c.a * (h1 - h2) = c.I := by
  unfold r1s at e1
  unfold r2s at e2
  rw [hs] at e1 e2; constructor <;> grind

/-- With storage, a converged step can raise the two heads together by no more than the step's
inflow over sigma: the volume the step brings, spread over the manholes. -/
theorem storage_bounds_step (c : ChainS) (hs : 0 < c.sigma) (h1 h2 : Rat)
    (e1 : r1s c h1 h2 = 0) (e2 : r2s c h1 h2 = 0) (hout : 0 ≤ c.b * (h2 - c.h0)) :
    (h1 - c.h1o) + (h2 - c.h2o) ≤ c.I / c.sigma := by
  unfold r1s at e1
  unfold r2s at e2
  have key : c.sigma * ((h1 - c.h1o) + (h2 - c.h2o)) ≤ c.I := by grind
  generalize (h1 - c.h1o) + (h2 - c.h2o) = x at key ⊢
  have hx : x = c.sigma * x / c.sigma := by
    rw [Rat.div_def, Rat.mul_comm c.sigma x, Rat.mul_assoc, Rat.mul_inv_cancel _ (by grind), Rat.mul_one]
  rw [hx, Rat.div_def, Rat.div_def]
  exact Rat.mul_le_mul_of_nonneg_right key (Rat.le_of_lt (Rat.inv_pos.mpr hs))

/-- The demo chain with sigma = 5 (about 12.5 ft2 of manhole over a 2.5-s step), heads starting
at zero.  The converged step raises junction 2 by 330/373 ft (0.88 ft), against the 10 ft the
same step reaches with no storage. -/
def demoS : ChainS := { I := 10, a := 99, b := 1, h0 := 0, sigma := 5, h1o := 0, h2o := 0 }

example : r1s demoS (350 / 373) (330 / 373) = 0 ∧ r2s demoS (350 / 373) (330 / 373) = 0 := by
  decide +kernel

end Extran3
