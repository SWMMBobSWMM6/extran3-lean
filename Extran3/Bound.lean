import Extran3.Basic
import Extran3.Momentum
/-!
# BOUND: weirs and pumps

## The submerged weir (listing lines 128-143, "DFK, 8/74")

```fortran
  420 RATIO=(Y2-YCREST(I))/(Y1-YCREST(I))                               BOUND 128
      IF((Y2-YCREST(I)).LE.0) GO TO 500                                 BOUND 129
      IF(RATIO.LE.0.3) GO TO 421                                        BOUND 130
      IF(RATIO.LE.0.75) GO TO 422                                       BOUND 131
      IF(RATIO.LE.0.85) GO TO 423                                       BOUND 132
      IF(RATIO.LE.0.95) GO TO 424                                       BOUND 133
      CONST=0.4-0.3*(RATIO-0.95)/0.05                                   BOUND 134
  421 CONST=1.                                                          BOUND 136
  422 CONST=1.0-0.1*(RATIO-0.3)/0.45                                    BOUND 138
  423 CONST=0.9-0.1*(RATIO-0.75)/0.1                                    BOUND 140
  424 CONST=0.8-0.4*(RATIO-0.85)/0.1                                    BOUND 142
  430 QWEIR=CONST*COEF(I)*WLEN(I)*(Y1-YCREST(I))**1.5                   BOUND 143
  500 QP(LINK)=DIR*QWEIR                                                BOUND 154
```
Y1 is the deeper side (BOUND 94-99 swap the two and set DIR = -1 when the second junction
is the deeper), so RATIO is at most 1.
-/
namespace Extran3

/-- BOUND 138, 140, 142, 134: the four sloping pieces as coded. -/
def piece2 (r : Rat) : Rat := 1 - (1/10) * (r - 3/10) / (45/100)
def piece3 (r : Rat) : Rat := 9/10 - (1/10) * (r - 3/4) / (1/10)
def piece4 (r : Rat) : Rat := 8/10 - (4/10) * (r - 17/20) / (1/10)
def piece5 (r : Rat) : Rat := 4/10 - (3/10) * (r - 19/20) / (5/100)

/-- BOUND 130-142. -/
def submergeConst (r : Rat) : Rat :=
  if r ≤ 3/10 then 1
  else if r ≤ 3/4 then piece2 r
  else if r ≤ 17/20 then piece3 r
  else if r ≤ 19/20 then piece4 r
  else piece5 r

/-- The pieces are straight lines: slopes -2/9, -1, -4 and -6. -/
theorem piece2_line (r : Rat) : 90 * piece2 r = 96 - 20 * r := by unfold piece2; grind
theorem piece3_line (r : Rat) : 20 * piece3 r = 33 - 20 * r := by unfold piece3; grind
theorem piece4_line (r : Rat) : 10 * piece4 r = 42 - 40 * r := by unfold piece4; grind
theorem piece5_line (r : Rat) : 10 * piece5 r = 61 - 60 * r := by unfold piece5; grind

/-- The five pieces meet: 1, 0.9, 0.8 and 0.4 at ratios 0.3, 0.75, 0.85 and 0.95, from
either side, so the factor has no jumps. -/
theorem submerge_joints :
    submergeConst (3/10) = 1 ∧ piece2 (3/10) = 1 ∧
    submergeConst (3/4) = 9/10 ∧ piece3 (3/4) = 9/10 ∧
    submergeConst (17/20) = 8/10 ∧ piece4 (17/20) = 8/10 ∧
    submergeConst (19/20) = 4/10 ∧ piece5 (19/20) = 4/10 := by decide +kernel

/-- **With the same water level on both sides the factor is 0.1, not 0.** -/
theorem submerge_at_equal_levels : submergeConst 1 = 1/10 := by decide +kernel

/-- Which piece applies, with its line. -/
theorem submerge_cases (r : Rat) :
    (r ≤ 3/10 ∧ submergeConst r = 1) ∨
    (3/10 < r ∧ r ≤ 3/4 ∧ 90 * submergeConst r = 96 - 20 * r) ∨
    (3/4 < r ∧ r ≤ 17/20 ∧ 20 * submergeConst r = 33 - 20 * r) ∨
    (17/20 < r ∧ r ≤ 19/20 ∧ 10 * submergeConst r = 42 - 40 * r) ∨
    (19/20 < r ∧ 10 * submergeConst r = 61 - 60 * r) := by
  unfold submergeConst
  by_cases h1 : r ≤ 3/10
  · left; simp only [h1, if_true]; exact ⟨trivial, trivial⟩
  · by_cases h2 : r ≤ 3/4
    · right; left; simp only [h1, h2, if_true, if_false]
      exact ⟨by grind, trivial, piece2_line r⟩
    · by_cases h3 : r ≤ 17/20
      · right; right; left; simp only [h1, h2, h3, if_true, if_false]
        exact ⟨by grind, trivial, piece3_line r⟩
      · by_cases h4 : r ≤ 19/20
        · right; right; right; left; simp only [h1, h2, h3, h4, if_true, if_false]
          exact ⟨by grind, trivial, piece4_line r⟩
        · right; right; right; right; simp only [h1, h2, h3, h4, if_false]
          exact ⟨by grind, piece5_line r⟩

/-- For every ratio up to 1 the factor is at least 0.1 and at most 1. -/
theorem submerge_range (r : Rat) (h : r ≤ 1) : 1/10 ≤ submergeConst r ∧ submergeConst r ≤ 1 := by
  have c := submerge_cases r
  generalize submergeConst r = x at *
  rcases c with ⟨_, e⟩ | ⟨_, _, e⟩ | ⟨_, _, e⟩ | ⟨_, _, e⟩ | ⟨_, e⟩ <;> constructor <;> grind

/-- The factor never rises as the weir drowns. -/
theorem submerge_antitone (r s : Rat) (h : r ≤ s) : submergeConst s ≤ submergeConst r := by
  have c := submerge_cases r
  have d := submerge_cases s
  generalize submergeConst r = x at *
  generalize submergeConst s = y at *
  rcases c with ⟨_, e⟩ | ⟨_, _, e⟩ | ⟨_, _, e⟩ | ⟨_, _, e⟩ | ⟨_, e⟩ <;>
    rcases d with ⟨_, f⟩ | ⟨_, _, f⟩ | ⟨_, _, f⟩ | ⟨_, _, f⟩ | ⟨_, f⟩ <;> grind

/-- The flow BOUND gives a submerged weir, signed (BOUND 94-99, 128-154).  `k` is
COEF x WLEN and `p y` stands for (y - YCREST)**1.5, positive whenever y is above the crest. -/
def weirFlow (k : Rat) (p : Rat → Rat) (crest y1 y2 : Rat) : Rat :=
  if y1 - y2 < 0 then
    -(submergeConst ((y1 - crest) / (y2 - crest)) * k * p y2)
  else
    submergeConst ((y2 - crest) / (y1 - crest)) * k * p y1

/-- **Two pools at the same level, both above the crest: the weir carries a tenth of its
free discharge from its first junction to its second.** -/
theorem weir_flows_at_equal_levels (k : Rat) (p : Rat → Rat) (crest y : Rat) (hy : crest < y) :
    weirFlow k p crest y y = (1/10) * k * p y := by
  unfold weirFlow
  have e : (y - crest) / (y - crest) = 1 := by
    have : y - crest ≠ 0 := by grind
    grind
  have : ¬ (y - y < 0) := by grind
  simp only [this, if_false, e, submerge_at_equal_levels]

/-- **A submerged weir is never at rest.**  With both levels above the crest the flow is at
least a tenth of the free discharge of the deeper side, one way or the other. -/
theorem weir_never_at_rest (k : Rat) (p : Rat → Rat) (crest y1 y2 : Rat) (hk : 0 < k)
    (hp : ∀ y, crest < y → 0 < p y) (h1 : crest < y1) (h2 : crest < y2) :
    weirFlow k p crest y1 y2 ≠ 0 := by
  unfold weirFlow
  split
  · have hr : (y1 - crest) / (y2 - crest) ≤ 1 := div_le_one' (by grind) (by grind)
    have hc := (submerge_range _ hr).1
    have : 0 < submergeConst ((y1 - crest) / (y2 - crest)) * k * p y2 :=
      Rat.mul_pos (Rat.mul_pos (by grind) hk) (hp y2 h2)
    grind
  · have hr : (y2 - crest) / (y1 - crest) ≤ 1 := div_le_one' (by grind) (by grind)
    have hc := (submerge_range _ hr).1
    have : 0 < submergeConst ((y2 - crest) / (y1 - crest)) * k * p y1 :=
      Rat.mul_pos (Rat.mul_pos (by grind) hk) (hp y1 h1)
    grind

/-- The flow jumps by a fifth of the free discharge as the deeper side changes: +0.1 at
equal levels, and for the second pool higher by any amount the flow is negative. -/
theorem weir_sign_flips (k : Rat) (p : Rat → Rat) (crest y1 y2 : Rat) (hk : 0 < k)
    (hp : ∀ y, crest < y → 0 < p y) (h1 : crest < y1) (h12 : y1 < y2) :
    weirFlow k p crest y1 y2 < 0 ∧ 0 < weirFlow k p crest y1 y1 := by
  constructor
  · unfold weirFlow
    have : y1 - y2 < 0 := by grind
    simp only [this, if_true]
    have hr : (y1 - crest) / (y2 - crest) ≤ 1 := div_le_one' (by grind) (by grind)
    have hc := (submerge_range _ hr).1
    have : 0 < submergeConst ((y1 - crest) / (y2 - crest)) * k * p y2 :=
      Rat.mul_pos (Rat.mul_pos (by grind) hk) (hp y2 (by grind))
    grind
  · rw [weir_flows_at_equal_levels k p crest y1 h1]
    exact Rat.mul_pos (Rat.mul_pos (by decide +kernel) hk) (hp y1 h1)

/-! ### What a whole model does with it: the reversal rule holds the weir at 0.001 cfs

TRANSX applies its reversal rule to weirs too (TRANSX 286-288).  With the two pools level,
the half-step flow from BOUND is positive (first junction to second).  That flow tips the
half-step levels the other way, so the full-step flow from BOUND is negative, and the rule
then replaces it. -/
theorem weir_pinned_by_reversal_rule (k : Rat) (p : Rat → Rat) (crest y q : Rat) (hy : crest < y)
    (hk : 0 < k) (hp : 0 < p y) (hq : q < 0) :
    noReversal (weirFlow k p crest y y) q = -(1/1000) := by
  have hpos : 0 < weirFlow k p crest y y := by
    rw [weir_flows_at_equal_levels k p crest y hy]
    exact Rat.mul_pos (Rat.mul_pos (by decide +kernel) hk) hp
  rw [noReversal_spec _ q (Or.inr ⟨by grind, hq⟩)]
  simp only [hq, if_true]

/-! ## The off-line pump and its wet well (listing lines 178-214)

```fortran
  715 IF(QINJ.LT.0.) QINJ=0.                                            BOUND 178
      VWELL(I)=VWELL(I)+QINJ*DELT2                                      BOUND 182
  720 QOUT=0.0                                                          BOUND 184
      IF(VWELL(I)) 800,800,740                                          BOUND 185
  740 QOUT=PRATE(I,1)                                                   BOUND 186
      IF(VWELL(I)-VRATE(I,1)) 800,760,760                               BOUND 187
  760 QOUT=PRATE(I,2)                                                   BOUND 188
      IF(VWELL(I)-VRATE(I,2)) 800,780,780                               BOUND 189
  780 QOUT=PRATE(I,3)                                                   BOUND 190
  800 VNEW=VWELL(I)-QOUT*DELT2                                          BOUND 192
      IF(VNEW) 820,820,840                                              BOUND 194
  820 QOUT=VWELL(I)/DELT2                                               BOUND 195
      VWELL(I)=0.0                                                      BOUND 196
  840 IF(VRATE(I,3)-VNEW) 860,860,870                                   BOUND 201
  860 DIFF=(VNEW-VRATE(I,3))/DELT2                                      BOUND 202
      VWELL(I)=VRATE(I,3)                                               BOUND 203
      QOUT=PRATE(I,3)                                                   BOUND 204
      QP(N)=QP(N)-SIGN(DIFF,QP(N))                                      BOUND 208
  870 VWELL(I)=VNEW                                                     BOUND 213
```
-/

/-- The pump schedule (BOUND 184-190). -/
def pumpRate (v p1 p2 p3 v1 v2 : Rat) : Rat :=
  if v ≤ 0 then 0 else if v < v1 then p1 else if v < v2 then p2 else p3

/-- Result of one pass: new well volume, pump flow, and the flow turned back up the inlet
pipe when the well is full. -/
structure WellOut where
  v : Rat
  qout : Rat
  diff : Rat
deriving DecidableEq

/-- One pass of BOUND 178-214. -/
def wellStep (v qinj dt2 p1 p2 p3 v1 v2 v3 : Rat) : WellOut :=
  let qin := if qinj < 0 then 0 else qinj
  let vw := v + qin * dt2
  let q := pumpRate vw p1 p2 p3 v1 v2
  let vnew := vw - q * dt2
  if vnew ≤ 0 then ⟨0, vw / dt2, 0⟩
  else if v3 ≤ vnew then ⟨v3, p3, (vnew - v3) / dt2⟩
  else ⟨vnew, q, 0⟩

/-- If the well would end the pass at or above VRATE3, the schedule had already chosen the
third rate (stage volumes in order, rates not negative). -/
theorem rate_when_full (vw dt2 p1 p2 p3 v1 v2 v3 : Rat) (hdt : 0 < dt2) (h12 : v1 ≤ v2)
    (h23 : v2 ≤ v3) (hp1 : 0 ≤ p1) (hp2 : 0 ≤ p2)
    (hpos : ¬ (vw - pumpRate vw p1 p2 p3 v1 v2 * dt2 ≤ 0))
    (hfull : v3 ≤ vw - pumpRate vw p1 p2 p3 v1 v2 * dt2) :
    pumpRate vw p1 p2 p3 v1 v2 = p3 := by
  have m1 : 0 ≤ p1 * dt2 := Rat.mul_nonneg hp1 (Rat.le_of_lt hdt)
  have m2 : 0 ≤ p2 * dt2 := Rat.mul_nonneg hp2 (Rat.le_of_lt hdt)
  unfold pumpRate at *
  by_cases a : vw ≤ 0
  · simp only [a, if_true] at hpos; grind
  · by_cases b : vw < v1
    · simp only [a, b, if_true, if_false] at hfull; grind
    · by_cases c : vw < v2
      · simp only [a, b, c, if_true, if_false] at hfull; grind
      · simp only [a, b, c, if_false]

/-- **One pass keeps the well's water account exact**: new volume = old + (inflow let in -
pump flow) x DELT2, in the dry, the full and the ordinary case alike. -/
theorem well_conserves (v qinj dt2 p1 p2 p3 v1 v2 v3 : Rat) (hdt : 0 < dt2) (h12 : v1 ≤ v2)
    (h23 : v2 ≤ v3) (hp1 : 0 ≤ p1) (hp2 : 0 ≤ p2) (hq : 0 ≤ qinj) :
    (wellStep v qinj dt2 p1 p2 p3 v1 v2 v3).v
      = v + (qinj - (wellStep v qinj dt2 p1 p2 p3 v1 v2 v3).diff) * dt2
          - (wellStep v qinj dt2 p1 p2 p3 v1 v2 v3).qout * dt2 := by
  have hne : dt2 ≠ 0 := by grind
  have hq' : ¬ (qinj < 0) := by grind
  simp only [wellStep, hq', if_false]
  by_cases a : v + qinj * dt2 - pumpRate (v + qinj * dt2) p1 p2 p3 v1 v2 * dt2 ≤ 0
  · simp only [a, if_true]; grind
  · by_cases b : v3 ≤ v + qinj * dt2 - pumpRate (v + qinj * dt2) p1 p2 p3 v1 v2 * dt2
    · have r := rate_when_full (v + qinj * dt2) dt2 p1 p2 p3 v1 v2 v3 hdt h12 h23 hp1 hp2 a b
      simp only [a, b, if_true, if_false]
      rw [r]; grind
    · simp only [a, b, if_false]; grind

/-- The well never ends a pass below empty or above VRATE3. -/
theorem well_bounds (v qinj dt2 p1 p2 p3 v1 v2 v3 : Rat) (h3 : 0 ≤ v3) :
    0 ≤ (wellStep v qinj dt2 p1 p2 p3 v1 v2 v3).v ∧ (wellStep v qinj dt2 p1 p2 p3 v1 v2 v3).v ≤ v3 := by
  simp only [wellStep]
  generalize (if qinj < 0 then 0 else qinj) = qin
  by_cases a : v + qin * dt2 - pumpRate (v + qin * dt2) p1 p2 p3 v1 v2 * dt2 ≤ 0
  · simp only [a, if_true]; constructor <;> grind
  · by_cases b : v3 ≤ v + qin * dt2 - pumpRate (v + qin * dt2) p1 p2 p3 v1 v2 * dt2
    · simp only [a, b, if_true, if_false]; constructor <;> grind
    · simp only [a, b, if_false]; constructor <;> grind

/-- BOUND 178: flow leaving the well up its inlet pipe is treated as no flow at all, so the
well's volume does not fall although the pipe carries water away from it. -/
theorem well_ignores_backflow (v qinj dt2 p1 p2 p3 v1 v2 v3 : Rat) (h : qinj < 0) :
    wellStep v qinj dt2 p1 p2 p3 v1 v2 v3 = wellStep v 0 dt2 p1 p2 p3 v1 v2 v3 := by
  simp only [wellStep, h, if_true]
  have : ¬ ((0 : Rat) < 0) := by grind
  simp only [this, if_false]

/-! ### BOUND is called once per half step, and once more for every surcharge iteration

TRANSX calls BOUND at the half step and at the full step (TRANSX 172 and 282), and the full
step call is inside the iteration loop (label 330).  For IT > 0, BOUND 175-177 skips the
pump only when neither the junction above the inlet pipe nor the well is surcharged:
```fortran
  711 IF(IT) 715,715,712                                                BOUND 175
  712 IF(Y(JUP).GT.0.96*(ZCROWN(JUP)-Z(JUP))) GO TO 715                 BOUND 176
      IF(Y(J1).LE.0.96*(ZCROWN(J1)-Z(J1))) GO TO 900                    BOUND 177
```
So with the junction above surcharged, every iteration runs lines 178-214 again and the
well takes in, and pumps out, another DELT2 of flow.  A time step is 2 x DELT2. -/

/-- The well after `m` passes at a steady inflow. -/
def wellPasses (qinj dt2 p1 p2 p3 v1 v2 v3 : Rat) : Nat → Rat → Rat
  | 0, v => v
  | m + 1, v => wellPasses qinj dt2 p1 p2 p3 v1 v2 v3 m (wellStep v qinj dt2 p1 p2 p3 v1 v2 v3).v

/-- A well holding 100 ft3, 12 cfs coming in, the pump at its first rate of 2 cfs,
DELT2 = 10 s (a 20-second step).  Two passes, one time step: 300 ft3, which is
100 + (12 - 2) x 20.  With three surcharge iterations, five passes: 600 ft3 at the end of
the same 20 seconds. -/
example : wellPasses 12 10 2 5 9 1000 2000 3000 2 100 = 300 := by decide +kernel
example : wellPasses 12 10 2 5 9 1000 2000 3000 5 100 = 600 := by decide +kernel

/-- In the ordinary range (no stage crossed) `m` passes move m x (QINJ - rate) x DELT2,
where a time step should move 2 x (QINJ - rate) x DELT2. -/
def steadyPasses (v net dt2 : Rat) : Nat → Rat
  | 0 => v
  | m + 1 => steadyPasses v net dt2 m + net * dt2

theorem steadyPasses_eq (v net dt2 : Rat) (m : Nat) : steadyPasses v net dt2 m = v + m * (net * dt2) := by
  induction m with
  | zero => simp only [steadyPasses]; simp; grind
  | succ k ih =>
    simp only [steadyPasses]; rw [ih]
    have : ((k + 1 : Nat) : Rat) = (k : Rat) + 1 := by push_cast; rfl
    rw [this]; grind

/-- The surplus booked by `k` iterations is k x (QINJ - rate) x DELT2. -/
theorem iteration_surplus (v net dt2 : Rat) (k : Nat) :
    steadyPasses v net dt2 (2 + k) - steadyPasses v net dt2 2 = k * (net * dt2) := by
  rw [steadyPasses_eq, steadyPasses_eq]
  have : ((2 + k : Nat) : Rat) = 2 + (k : Rat) := by push_cast; rfl
  rw [this]
  have : ((2 : Nat) : Rat) = 2 := by rfl
  rw [this]; grind

/-! ## The in-line pump (listing lines 222-235): defects 7 and 8 of the workbench's list

```fortran
      IF(YDEP(J1)-0.001) 882,882,885                                    BOUND 222
  884 QOUT=QINJ                                                         BOUND 229
  885 QOUT = PRATE(I,1)                                                 BOUND 232
      IF(YDEP(J1).GT.VRATE(I,1)) QOUT = PRATE(I,2)                      BOUND 233
      IF(YDEP(J2).GT.VRATE(I,2)) QOUT = PRATE(I,3)                      BOUND 234
```
-/
def inlinePrinted (y1 y2 qinj p1 p2 p3 d1 d2 : Rat) : Rat :=
  if y1 ≤ 1/1000 then qinj
  else if y2 > d2 then p3 else if y1 > d1 then p2 else p1

def inlineFixed (y1 qinj p1 p2 p3 d1 d2 : Rat) : Rat :=
  if y1 ≤ 1/1000 then amin1 qinj p1
  else if y1 > d2 then p3 else if y1 > d1 then p2 else p1

/-- Defect 8: as printed, a pump whose inlet is dry passes whatever flows in, with no
regard to its rates. -/
theorem inline_dry_printed (y2 qinj p1 p2 p3 d1 d2 : Rat) :
    inlinePrinted 0 y2 qinj p1 p2 p3 d1 d2 = qinj := by
  unfold inlinePrinted
  have : (0 : Rat) ≤ 1/1000 := by decide +kernel
  simp only [this, if_true]

/-- Fixed: never more than the first rate. -/
theorem inline_dry_fixed (qinj p1 p2 p3 d1 d2 : Rat) :
    inlineFixed 0 qinj p1 p2 p3 d1 d2 ≤ p1 := by
  unfold inlineFixed
  have : (0 : Rat) ≤ 1/1000 := by decide +kernel
  simp only [this, if_true]
  exact amin1_le_right qinj p1

/-- Defect 7: as printed, the third rate is switched by the depth at the pump's outlet.
Rates 5, 10, 20 cfs at depths 8 and 25 ft: with 30 ft at the inlet and 1 ft at the outlet
the printed code pumps 10 cfs, the fixed code 20; with 2 ft at the inlet and 30 ft at the
outlet the printed code pumps 20 cfs, the fixed code 5. -/
example : inlinePrinted 30 1 0 5 10 20 8 25 = 10 ∧ inlineFixed 30 0 5 10 20 8 25 = 20 := by
  decide +kernel
example : inlinePrinted 2 30 0 5 10 20 8 25 = 20 ∧ inlineFixed 2 0 5 10 20 8 25 = 5 := by
  decide +kernel

end Extran3
