import Extran3.Basic
/-!
# TRANSX: the flow update in one conduit (listing lines 144-150 and 248-254)

```fortran
      DELQ4=+DELT2*V(N)**2*(ANH-ANL)/LEN(N)                             TRANSX 144
      DELQ3=2.*V(N)*(A(N)-AT(N))                                        TRANSX 145
      DELQ2=-(DELT2*32.2*(H(N,2)-H(N,1))/LEN(N))*A(N)                   TRANSX 146
      QNEW=QO(N)+DELQ2+DELQ3+DELQ4                                      TRANSX 147
      AKON=-DELT2*(ROUGH(N)/HRAD**1.33333)*ABS(V(N))                    TRANSX 148
      DELQ1=AKON*QNEW/(1.-AKON)                                         TRANSX 149
      QT(N)=QNEW+DELQ1                                                  TRANSX 150
  101 DQDH=1./(1.-AKON)*32.2*DELT2*A(N)/LEN(N)                          TRANSX 162
```
`k` below stands for -AKON = DELT2 x (ROUGH/HRAD**1.33333) x |V|, which is never negative.
-/
namespace Extran3

/-- TRANSX 149-150 with AKON = -k. -/
def flowUpd (qnew k : Rat) : Rat := qnew + (-k) * qnew / (1 - (-k))

/-- The two lines are one division: Q = QNEW / (1 + k). -/
theorem flowUpd_eq (qnew k : Rat) (hk : 0 ≤ k) : flowUpd qnew k = qnew / (1 + k) := by
  unfold flowUpd
  have : (1 : Rat) + k ≠ 0 := by grind
  grind

/-- **Friction is taken at the new flow.**  The result satisfies Q = QNEW - k Q: the friction
term uses the flow being solved for, with the old velocity only in the coefficient. -/
theorem flowUpd_implicit (qnew k : Rat) (hk : 0 ≤ k) :
    flowUpd qnew k = qnew - k * flowUpd qnew k := by
  rw [flowUpd_eq qnew k hk]
  have : (1 : Rat) + k ≠ 0 := by grind
  grind

/-- Friction never reverses a flow and never enlarges it. -/
theorem flowUpd_pos (qnew k : Rat) (hk : 0 ≤ k) (hq : 0 ≤ qnew) :
    0 ≤ flowUpd qnew k ∧ flowUpd qnew k ≤ qnew := by
  rw [flowUpd_eq qnew k hk]
  exact ⟨div_nonneg' hq (by grind), div_le_self' hq (by grind)⟩

theorem flowUpd_neg (qnew k : Rat) (hk : 0 ≤ k) (hq : qnew ≤ 0) :
    qnew ≤ flowUpd qnew k ∧ flowUpd qnew k ≤ 0 := by
  have h := flowUpd_pos (-qnew) k hk (by grind)
  have e : flowUpd (-qnew) k = -flowUpd qnew k := by
    rw [flowUpd_eq _ k hk, flowUpd_eq _ k hk]
    have : (1 : Rat) + k ≠ 0 := by grind
    grind
  grind

/-- However large the friction coefficient, the update cannot blow up: |Q| <= |QNEW|. -/
theorem flowUpd_abs_le (qnew k : Rat) (hk : 0 ≤ k) : absq (flowUpd qnew k) ≤ absq qnew := by
  rcases Rat.le_total (a := 0) (b := qnew) with h | h
  · have := flowUpd_pos qnew k hk h
    unfold absq; split <;> split <;> grind
  · have := flowUpd_neg qnew k hk h
    unfold absq; split <;> split <;> grind

/-- The half-step flow as a function of the two heads, with the area, velocity and radius
held at the values HEAD returned (TRANSX 144-150).  `g` is 32.2, `rest` is QO+DELQ3+DELQ4. -/
def flowOfHeads (rest dt g a len k h1 h2 : Rat) : Rat :=
  flowUpd (rest + (-(dt * g * (h2 - h1) / len)) * a) k

/-- TRANSX 162. -/
def dqdh (dt g a len k : Rat) : Rat := 1 / (1 - (-k)) * g * dt * a / len

/-- **DQDH is exactly the change in flow per foot of upstream head**, and minus that per
foot of downstream head, for the flow formula as coded (area and friction held). -/
theorem dqdh_upstream (rest dt g a len k h1 h2 d : Rat) (hk : 0 ≤ k) (hl : len ≠ 0) :
    flowOfHeads rest dt g a len k (h1 + d) h2 - flowOfHeads rest dt g a len k h1 h2
      = dqdh dt g a len k * d := by
  unfold flowOfHeads dqdh
  rw [flowUpd_eq _ k hk, flowUpd_eq _ k hk]
  have : (1 : Rat) + k ≠ 0 := by grind
  grind

theorem dqdh_downstream (rest dt g a len k h1 h2 d : Rat) (hk : 0 ≤ k) (hl : len ≠ 0) :
    flowOfHeads rest dt g a len k h1 (h2 + d) - flowOfHeads rest dt g a len k h1 h2
      = -(dqdh dt g a len k * d) := by
  unfold flowOfHeads dqdh
  rw [flowUpd_eq _ k hk, flowUpd_eq _ k hk]
  have : (1 : Rat) + k ≠ 0 := by grind
  grind

/-- DQDH is never negative. -/
theorem dqdh_nonneg (dt g a len k : Rat) (hk : 0 ≤ k) (hdt : 0 ≤ dt) (hg : 0 ≤ g) (ha : 0 ≤ a)
    (hl : 0 < len) : 0 ≤ dqdh dt g a len k := by
  unfold dqdh
  have h1 : (0 : Rat) ≤ 1 / (1 - (-k)) := div_nonneg' (by grind) (by grind)
  have h2 := Rat.mul_nonneg (Rat.mul_nonneg (Rat.mul_nonneg h1 hg) hdt) ha
  exact div_nonneg' h2 hl

/-! ## The normal-flow limit (TRANSX 152-160) and what DQDH then stands for

```fortran
      IF(H(N,1) .GT. ZCROWN(NL)) GO TO 101                              TRANSX 152
      IF(QT(N).LE.0.) GO TO 101                                         TRANSX 155
      IF(DELH-DELZP) 100,101,101                                        TRANSX 156
  100 QNORM=SQRT(32.2*(ZP(N,1)-ZP(N,2))/(LEN(N)*ROUGH(N)))              TRANSX 157
     1 *ANL*RNL**0.6667
      IF(QNORM.GT.QT(N)) GO TO 101                                      TRANSX 159
      QT(N)=QNORM                                                       TRANSX 160
  101 DQDH=1./(1.-AKON)*32.2*DELT2*A(N)/LEN(N)                          TRANSX 162
```
QNORM is built from the upstream end alone (ANL, RNL). -/

/-- TRANSX 159-160. -/
def limitNormal (qt qnorm : Rat) : Rat := if qnorm > qt then qt else qnorm

/-- The limit can only lower a flow. -/
theorem limitNormal_le (qt qnorm : Rat) : limitNormal qt qnorm ≤ qt := by
  unfold limitNormal; split <;> grind

/-- When the limit applies, the flow no longer changes with the downstream head, yet label
101 adds the same DQDH to both junctions' SUMAL as if it did. -/
theorem limited_flow_ignores_downstream_head (rest dt g a len k h1 h2 d qnorm : Rat)
    (hlim1 : qnorm ≤ flowOfHeads rest dt g a len k h1 h2)
    (hlim2 : qnorm ≤ flowOfHeads rest dt g a len k h1 (h2 + d)) :
    limitNormal (flowOfHeads rest dt g a len k h1 (h2 + d)) qnorm
      - limitNormal (flowOfHeads rest dt g a len k h1 h2) qnorm = 0 := by
  unfold limitNormal; split <;> split <;> grind

/-! ## "Do not allow a flow reversal in one time step" (TRANSX 256-258)

```fortran
      DIRQT=SIGN(1.,QT(N))                                              TRANSX 256
      DIRQ=SIGN(1.,Q(N))                                                TRANSX 257
      IF(DIRQT/DIRQ.LT.0.) Q(N)=0.001*DIRQ                              TRANSX 258
```
-/
def noReversal (qt q : Rat) : Rat := if sign1 qt / sign1 q < 0 then (1/1000) * sign1 q else q

/-- What the rule does: when the half-step and full-step flows have opposite signs, the
full-step flow becomes 0.001 cfs **in its own (the new) direction**.  The flow does reverse;
it is its size that is cut. -/
theorem noReversal_spec (qt q : Rat) (h : (qt < 0 ∧ 0 ≤ q) ∨ (0 ≤ qt ∧ q < 0)) :
    noReversal qt q = (if q < 0 then -(1/1000) else 1/1000) := by
  unfold noReversal sign1
  rcases h with ⟨a, b⟩ | ⟨a, b⟩
  · have e1 : (if qt < 0 then (-1 : Rat) else 1) = -1 := by grind
    have e2 : (if q < 0 then (-1 : Rat) else 1) = 1 := by grind
    rw [e1, e2]
    have : ((-1 : Rat) / 1 < 0) := by decide +kernel
    grind
  · have e1 : (if qt < 0 then (-1 : Rat) else 1) = 1 := by grind
    have e2 : (if q < 0 then (-1 : Rat) else 1) = -1 := by grind
    rw [e1, e2]
    have : ((1 : Rat) / (-1) < 0) := by decide +kernel
    grind

/-- Same sign: the flow is left alone. -/
theorem noReversal_same (qt q : Rat) (h : (qt < 0 ∧ q < 0) ∨ (0 ≤ qt ∧ 0 ≤ q)) :
    noReversal qt q = q := by
  unfold noReversal sign1
  rcases h with ⟨a, b⟩ | ⟨a, b⟩
  · have e1 : (if qt < 0 then (-1 : Rat) else 1) = -1 := by grind
    have e2 : (if q < 0 then (-1 : Rat) else 1) = -1 := by grind
    rw [e1, e2]
    have : ¬ ((-1 : Rat) / (-1) < 0) := by decide +kernel
    grind
  · have e1 : (if qt < 0 then (-1 : Rat) else 1) = 1 := by grind
    have e2 : (if q < 0 then (-1 : Rat) else 1) = 1 := by grind
    rw [e1, e2]
    have : ¬ ((1 : Rat) / 1 < 0) := by decide +kernel
    grind

/-- **The rule discards a flow of any size.**  When it acts, 0.001 cfs is all that is left,
whether the full-step flow was 1 cfs or 1,000. -/
theorem noReversal_any_size (qt q : Rat) (h : (qt < 0 ∧ 0 ≤ q) ∨ (0 ≤ qt ∧ q < 0)) :
    absq (noReversal qt q) = 1/1000 := by
  rw [noReversal_spec qt q h]
  unfold absq
  by_cases hq : q < 0
  · simp only [hq, if_true]
    have : (-(1/1000 : Rat)) < 0 := by decide +kernel
    simp only [this, if_true]; grind
  · simp only [hq, if_false]
    have : ¬ ((1/1000 : Rat) < 0) := by decide +kernel
    simp only [this, if_false]

/-- The flow taken out of the junction sums by the rule is the whole flow less 0.001 cfs. -/
theorem noReversal_removes (qt q : Rat) (h : 0 ≤ q) (hqt : qt < 0) :
    q - noReversal qt q = q - 1/1000 := by
  rw [noReversal_spec qt q (Or.inl ⟨hqt, h⟩)]
  have : ¬ (q < 0) := by grind
  simp only [this, if_false]

/-- The largest case met in the SWMM 4 decks (EXAM57): a full-step flow of 1,174 cfs against
a half-step flow the other way becomes 0.001 cfs. -/
example : noReversal (-1) 1174 = 1/1000 := by decide +kernel

/-- SIGN(1., 0.) is +1, so a half-step flow of exactly zero counts as forward: a conduit at
rest may start forward at any rate but backward only at 0.001 cfs in that step. -/
example : noReversal 0 (-5) = -(1/1000) := by decide +kernel
example : noReversal 0 5 = 5 := by decide +kernel

end Extran3
