import Extran3.Basic
import Extran3.Junction
/-!
# TRANSX: the head at a surcharged junction and the test that ends the iteration

```fortran
      YCROWN=0.96*(ZCROWN(J)-Z(J))                                      TRANSX 307
      IF(YT(J)-YCROWN) 480,480,500                                      TRANSX 308
  500 DENOM=SUMAL(J)                                                    TRANSX 324
      IF(YT(J).LT.1.25*YCROWN) DENOM=SUMAL(J)+(ASFULL(J)/DELT-SUMAL(J)) TRANSX 325
     .        *EXP(-15.*(YT(J)-YCROWN)/YCROWN)
      CORR=1.00                                                         TRANSX 327
      IF(NCHAN(J,2).EQ.0) CORR=0.60                                     TRANSX 329
      Y(J)=YT(J)+CORR*SUMQS(J)/DENOM                                    TRANSX 330
      IF((Y(J)+Z(J)).GT.GRELEV(J)) Y(J)=GRELEV(J)-Z(J)                  TRANSX 331
      IF(Y(J).LT.YCROWN) Y(J)=YCROWN-0.001                              TRANSX 332
      IF((Y(J)+Z(J)).LT.GRELEV(J)) ERROR=ERROR+SUMQS(J)                 TRANSX 335
      IF(ABS(ERROR)-TOL) 565,565,561                                    TRANSX 338
  561 IT=IT+1                                                           TRANSX 339
      IF(IT-30)562,562,564                                              TRANSX 340
```
-/
namespace Extran3

/-! ## The head correction is a Newton step

`Momentum.dqdh_upstream` and `dqdh_downstream` show that a foot of head at a junction lowers
its flow imbalance SUMQS by DQDH for every conduit there, whichever end it is.  So with the
areas held, the imbalance after raising the head by `dh` is `s0 - sumal x dh`. -/

/-- Imbalance of one junction after a head change, conduits only. -/
def imbalanceAfter (s0 sumal dh : Rat) : Rat := s0 - sumal * dh

/-- TRANSX 330. -/
def headCorr (corr s0 denom : Rat) : Rat := corr * s0 / denom

/-- With CORR = 1 and DENOM = SUMAL (deeply surcharged, a junction with two or more links)
one correction removes the whole imbalance of the linear model. -/
theorem full_step_zeroes (s0 sumal : Rat) (h : sumal ≠ 0) :
    imbalanceAfter s0 sumal (headCorr 1 s0 sumal) = 0 := by
  unfold imbalanceAfter headCorr; grind

/-- With any CORR the fraction left is 1 - CORR: 0.4 at a dead end in the full step
(CORR = 0.60), a half in the half step (CORR = 0.50), 0.7 at a dead end there (0.30). -/
theorem corr_leaves (corr s0 sumal : Rat) (h : sumal ≠ 0) :
    imbalanceAfter s0 sumal (headCorr corr s0 sumal) = (1 - corr) * s0 := by
  unfold imbalanceAfter headCorr; grind

/-- Imbalance left after `k` corrections of one junction whose neighbours hold still. -/
def afterIter (corr s0 : Rat) : Nat → Rat
  | 0 => s0
  | k + 1 => (1 - corr) * afterIter corr s0 k

/-- A dead-end junction (CORR = 0.60) keeps 0.4^k of its imbalance after k corrections. -/
example : afterIter (6/10) 1 5 = 32 / 3125 := by decide +kernel
/-- After the 30 the listing allows, 0.4^30: about 1e-12 of it. -/
example : afterIter (6/10) 1 30 < 1 / 100000000000 := by decide +kernel

/-! ## What stands in for surface area just above the crown -/

/-- TRANSX 325 with `w` = EXP(-15 (Y - YCROWN)/YCROWN), a weight between 0 and 1. -/
def denomBlend (sumal asfull dt w : Rat) : Rat := sumal + (asfull / dt - sumal) * w

/-- At Y = YCROWN (w = 1) DENOM is ASFULL/DELT, the free-surface divisor; deep in surcharge
(w -> 0) it is SUMAL. -/
theorem denom_at_crown (sumal asfull dt : Rat) : denomBlend sumal asfull dt 1 = asfull / dt := by
  unfold denomBlend; grind
theorem denom_deep (sumal asfull dt : Rat) : denomBlend sumal asfull dt 0 = sumal := by
  unfold denomBlend; grind

/-- In between it lies between the two. -/
theorem denom_between (sumal asfull dt w : Rat) (h0 : 0 ≤ w) (h1 : w ≤ 1) (h : sumal ≤ asfull / dt) :
    sumal ≤ denomBlend sumal asfull dt w ∧ denomBlend sumal asfull dt w ≤ asfull / dt := by
  unfold denomBlend
  have a : 0 ≤ (asfull / dt - sumal) * w := Rat.mul_nonneg (by grind) h0
  have b : (asfull / dt - sumal) * w ≤ (asfull / dt - sumal) * 1 :=
    Rat.mul_le_mul_of_nonneg_left h1 (by grind)
  constructor <;> grind

/-- At the crown the surcharge formula is the free-surface formula with the last free
surface area: Y = YT + SUMQS x DELT / ASFULL. -/
theorem surcharge_matches_free_at_crown (yt sumqs sumal asfull dt : Rat) (ha : asfull ≠ 0) (hd : dt ≠ 0) :
    yt + headCorr 1 sumqs (denomBlend sumal asfull dt 1) = freeStep yt sumqs dt asfull := by
  unfold headCorr freeStep; rw [denom_at_crown]; grind

/-- A surcharged junction joined only to weirs and pumps has SUMAL = 0 (BOUND adds nothing to
SUMAL), so above 1.25 YCROWN the correction divides by zero. -/
example : denomBlend 0 50 10 0 = 0 := by decide +kernel

/-! ## The two limits on a surcharged head -/

/-- TRANSX 331-332, depths above the junction invert.  `ground` is GRELEV - Z. -/
def limitHead (y ground ycrown : Rat) : Rat :=
  let y1 := if y > ground then ground else y
  if y1 < ycrown then ycrown - 1/1000 else y1

/-- A junction that was surcharged cannot leave this step lower than 0.001 ft under 0.96 of
its crown, however much water the correction would take out. -/
theorem limitHead_floor (y ground ycrown : Rat) : ycrown - 1/1000 ≤ limitHead y ground ycrown := by
  unfold limitHead; simp only; split <;> split <;> grind

/-- When the floor acts, the head is held up by the difference: water that was not there. -/
theorem limitHead_adds (y ground ycrown : Rat) (hg : y ≤ ground) (hy : y < ycrown - 1/1000) :
    limitHead y ground ycrown - y = ycrown - 1/1000 - y ∧ 0 < limitHead y ground ycrown - y := by
  unfold limitHead; simp only; constructor <;> (split <;> split <;> grind)

/-! ## The convergence test adds the imbalances with their signs

`ERROR` is the sum of SUMQS over the surcharged junctions that are not flooded, and the
iteration stops when |ERROR| <= TOL.  SUMQS is the same sum as SUMQ with the new flows in
place of the means, so `Junction.sumq_total` applies to it. -/

/-- ERROR when junctions 0 .. n-1 are all surcharged and none is flooded. -/
def errorSum (n : Nat) (qin : Nat → Rat) (links : List Link) : Rat := sumN n (sumq qin links)

/-- **ERROR sees only what crosses the edge of the surcharged area.**  It equals the inflow
less the flow out of the area, whatever the flows in the links inside it. -/
theorem error_is_net (n : Nat) (qin : Nat → Rat) (links : List Link) (h : ∀ l, l ∈ links → l.ok n) :
    errorSum n qin links = sumN n qin - outflow links := sumq_total n qin links h

/-- Two surcharged junctions, no inflow, one conduit between them carrying any flow `q` at
all: junction 0 is short by q, junction 1 over by q, and ERROR is exactly zero.  The test
passes without an iteration. -/
theorem error_blind (q : Rat) :
    errorSum 2 (fun _ => 0) [⟨0, some 1, q⟩] = 0 ∧
    sumq (fun _ => 0) [⟨0, some 1, q⟩] 0 = -q ∧ sumq (fun _ => 0) [⟨0, some 1, q⟩] 1 = q := by
  unfold errorSum
  simp only [sumN, sumq, contrib]
  refine ⟨?_, ?_, ?_⟩ <;> simp <;> grind

/-! ## A junction that drops out of surcharge during the iteration is left where it is

```fortran
      IF(YT(J)-YCROWN) 480,480,500                                      TRANSX 308
  480 IF(IT) 490,490,560                                                TRANSX 311
  490 Y(J)=Y(J)+SUMQ(J)*DELT/AS(J)                                      TRANSX 314
  562 DO 563 J=1,NJ                                                     TRANSX 342
      IF(JCHECK(J).EQ.IND(1)) GO TO 563                                 TRANSX 343
      YT(J)=Y(J)                                                        TRANSX 344
```
One pass of the full-step head loop for one junction: the new Y(J) and what it adds to ERROR. -/
def fullStepJ (it : Nat) (yt yold sumq sumqs dt as denom corr ground ycrown : Rat) : Rat × Rat :=
  if yt ≤ ycrown then
    if it = 0 then (clamp0 (freeStep yold sumq dt as), 0) else (yold, 0)
  else
    let y := limitHead (yt + headCorr corr sumqs denom) ground ycrown
    (y, if y < ground then sumqs else 0)

/-- **Once the floor has set a surcharged junction to YCROWN - 0.001, every later pass of
the iteration skips it**: YT(J) is that value, which is not above YCROWN, and IT > 0 sends
label 480 straight to 560.  Its head stays, and it adds nothing to ERROR, whatever its
imbalance SUMQS is by then. -/
theorem dropped_junction_is_skipped (it : Nat) (sumq sumqs dt as denom corr ground ycrown : Rat) :
    fullStepJ (it + 1) (ycrown - 1/1000) (ycrown - 1/1000) sumq sumqs dt as denom corr ground ycrown
      = (ycrown - 1/1000, 0) := by
  unfold fullStepJ
  have h : ycrown - 1/1000 ≤ ycrown := by grind
  simp only [h, if_true]
  have : ¬ (it + 1 = 0) := by omega
  simp only [this, if_false]

/-- In the first pass of a step (IT = 0) the same junction would have taken the
free-surface formula and stored the water. -/
theorem first_pass_stores (yt yold sumq sumqs dt as denom corr ground ycrown : Rat) (h : yt ≤ ycrown) :
    (fullStepJ 0 yt yold sumq sumqs dt as denom corr ground ycrown).1 = clamp0 (freeStep yold sumq dt as) := by
  unfold fullStepJ; simp only [h, if_true]

/-! ## The tolerance (TRANSX 118-119, 218-225)

```fortran
      TOL=1.                                                            TRANSX 118
      NSUR=1                                                            TRANSX 119
      QAVE=SURTOL*QAVE/K                                                TRANSX 223
      TOL=(TOL*(NSUR-1)+QAVE)/NSUR                                      TRANSX 224
      NSUR=NSUR+1                                                       TRANSX 225
```
-/
/-- TRANSX 224-225 over the surcharged junctions' QAVE values; state is (TOL, NSUR). -/
def tolRun : Rat × Nat → List Rat → Rat × Nat
  | s, [] => s
  | (tol, nsur), q :: r => tolRun ((tol * ((nsur : Rat) - 1) + q) / nsur, nsur + 1) r

def listSum : List Rat → Rat
  | [] => 0
  | q :: r => q + listSum r

/-- Invariant: TOL x (NSUR - 1) is the sum of the QAVE values taken so far. -/
theorem tolRun_inv (l : List Rat) : ∀ (tol : Rat) (nsur : Nat) (acc : Rat), 1 ≤ nsur →
    tol * ((nsur : Rat) - 1) = acc →
    (tolRun (tol, nsur) l).1 * (((tolRun (tol, nsur) l).2 : Rat) - 1) = acc + listSum l ∧
    (tolRun (tol, nsur) l).2 = nsur + l.length := by
  induction l with
  | nil => intro tol nsur acc _ h; simp only [tolRun, listSum, List.length_nil]; constructor <;> grind
  | cons q r ih =>
    intro tol nsur acc hn h
    have hne : (nsur : Rat) ≠ 0 := by
      have : (1 : Rat) ≤ (nsur : Rat) := by exact_mod_cast hn
      grind
    have step : (tol * ((nsur : Rat) - 1) + q) / nsur * (((nsur + 1 : Nat) : Rat) - 1) = acc + q := by
      have : ((nsur + 1 : Nat) : Rat) = (nsur : Rat) + 1 := by push_cast; rfl
      rw [this]; grind
    have := ih ((tol * ((nsur : Rat) - 1) + q) / nsur) (nsur + 1) (acc + q) (by omega) step
    simp only [tolRun, listSum, List.length_cons]
    constructor
    · rw [this.1]; grind
    · rw [this.2]; omega

/-- **TOL is the plain mean of the surcharged junctions' QAVE.**  The starting value 1. is
multiplied by NSUR - 1 = 0 at the first junction and never counts; it is the tolerance only
when no junction was surcharged at the half step. -/
theorem tol_is_mean (l : List Rat) :
    (tolRun (1, 1) l).1 * (l.length : Rat) = listSum l := by
  have h := tolRun_inv l 1 1 0 (by omega) (by simp; grind)
  have e : (((tolRun (1, 1) l).2 : Nat) : Rat) - 1 = (l.length : Rat) := by
    rw [h.2]; push_cast; grind
  rw [e] at h
  have := h.1
  grind

/-- TRANSX 218-223: SURTOL times the mean absolute flow in the junction's `k` links. -/
def qaveOf (surtol sumabs : Rat) (k : Nat) : Rat := surtol * sumabs / k

theorem qave_zero_flows (surtol : Rat) (k : Nat) : qaveOf surtol 0 k = 0 := by
  unfold qaveOf; grind

theorem listSum_zero (l : List Rat) (h : ∀ q, q ∈ l → q = 0) : listSum l = 0 := by
  induction l with
  | nil => rfl
  | cons q r ih =>
    simp only [listSum]
    rw [h q List.mem_cons_self, ih (fun x hx => h x (List.mem_cons_of_mem _ hx))]; grind

/-- **Where the surcharged junctions' conduits carry no flow, the tolerance is zero.**  TOL is
a share of those flows, taken at the old time; it has no floor. -/
theorem tol_zero_of_zero_flows (l : List Rat) (hl : l ≠ []) (h : ∀ q, q ∈ l → q = 0) :
    (tolRun (1, 1) l).1 = 0 := by
  have m := tol_is_mean l
  rw [listSum_zero l h] at m
  have hlen : (l.length : Rat) ≠ 0 := by
    have : 0 < l.length := List.length_pos_iff.mpr hl
    have : (0 : Rat) < (l.length : Rat) := by exact_mod_cast this
    grind
  rcases Rat.mul_eq_zero.mp m with a | b
  · exact a
  · exact absurd b hlen

/-- ...and against a zero tolerance the test `ABS(ERROR)-TOL <= 0` passes only when ERROR is
exactly zero, so the iteration runs to its limit. -/
theorem zero_tol_needs_exact_zero (e : Rat) : absq e ≤ 0 ↔ e = 0 := by
  unfold absq; constructor
  · intro h; split at h <;> grind
  · intro h; subst h; decide +kernel

example : (tolRun (1, 1) [2, 4, 9]).1 = 5 := by decide +kernel
example : (tolRun (1, 1) []).1 = 1 := by decide +kernel

/-! ## A weir or a pump at a surcharged junction is missing from SUMAL

BOUND sets the flow of weirs and pumps; TRANSX 284-295 adds those flows to SUMQ and SUMQS,
but nothing adds their change with head to SUMAL.  Let `w` be the weir's dQ/dH at this
junction (flow leaving rises by w per foot). -/

/-- Imbalance after a head change when a weir also responds. -/
def imbalanceAfterWeir (s0 sumal w dh : Rat) : Rat := s0 - (sumal + w) * dh

/-- The correction computed from the conduits alone leaves -w/SUMAL of the imbalance: the
sign flips, and when the weir is the more sensitive (w > SUMAL) the imbalance grows. -/
theorem weir_residual (s0 sumal w : Rat) (h : sumal ≠ 0) :
    imbalanceAfterWeir s0 sumal w (headCorr 1 s0 sumal) = -(w / sumal) * s0 := by
  unfold imbalanceAfterWeir headCorr; grind

/-- With the weir's slope in the divisor the linear model is solved in one step. -/
theorem weir_fixed (s0 sumal w : Rat) (h : sumal + w ≠ 0) :
    imbalanceAfterWeir s0 sumal w (headCorr 1 s0 (sumal + w)) = 0 := by
  unfold imbalanceAfterWeir headCorr; grind

/-- SUMAL = 2 cfs/ft from the pipes, a weir worth 6 cfs/ft, 1 cfs out of balance: after
one correction 3 cfs the other way, after two 9 cfs. -/
example : imbalanceAfterWeir 1 2 6 (headCorr 1 1 2) = -3 := by decide +kernel
example : imbalanceAfterWeir (-3) 2 6 (headCorr 1 (-3) 2) = 9 := by decide +kernel

end Extran3
