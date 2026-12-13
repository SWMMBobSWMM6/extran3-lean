import Extran3.Basic
/-!
# TRANSX: continuity at the junctions (listing lines 129-133, 163-168, 176-181, 199, 314, 355-364)

```fortran
      SUMQ(J)=QIN(J)                                                    TRANSX 131
      SUMQ(NL)=SUMQ(NL)-0.5*(QT(N)+QO(N))                               TRANSX 163
      SUMQ(NH)=SUMQ(NH)+0.5*(QT(N)+QO(N))                               TRANSX 166
      IF(NH.EQ.0)GO TO 130                                              TRANSX 179
  490 Y(J)=Y(J)+SUMQ(J)*DELT/AS(J)                                      TRANSX 314
      IF(Y(J).LT.0.) Y(J)=0.                                            TRANSX 316
      SUMQIN = SUMQIN + QIN(J)*DELT                                     TRANSX 355
      QOU(J)=QOU(J)+Q(N)*DELT                                           TRANSX 364
```
-/
namespace Extran3

/-- A link: upstream junction NL, downstream junction NH (`none` for NH = 0, an outfall),
and the flow the continuity sums use for it. -/
structure Link where
  nl : Nat
  nh : Option Nat
  q : Rat

/-- What one link adds to the flow sum of junction `j` (TRANSX 163 and 166). -/
def contrib (l : Link) (j : Nat) : Rat :=
  (if l.nh = some j then l.q else 0) - (if l.nl = j then l.q else 0)

/-- SUMQ(J) after all the links have been taken: the inflow QIN(J) plus every link's share. -/
def sumq (qin : Nat → Rat) : List Link → Nat → Rat
  | [], j => qin j
  | l :: ls, j => sumq qin ls j + contrib l j

/-- The sum of f(0) .. f(n-1). -/
def sumN : Nat → (Nat → Rat) → Rat
  | 0, _ => 0
  | n + 1, f => sumN n f + f n

theorem sumN_add (n : Nat) (f g : Nat → Rat) : sumN n (fun j => f j + g j) = sumN n f + sumN n g := by
  induction n with
  | zero => simp only [sumN]; grind
  | succ n ih => simp only [sumN]; rw [ih]; grind

theorem sumN_sub (n : Nat) (f g : Nat → Rat) : sumN n (fun j => f j - g j) = sumN n f - sumN n g := by
  induction n with
  | zero => simp only [sumN]; grind
  | succ n ih => simp only [sumN]; rw [ih]; grind

theorem sumN_mul (n : Nat) (f : Nat → Rat) (c : Rat) : sumN n (fun j => f j * c) = sumN n f * c := by
  induction n with
  | zero => simp [sumN]
  | succ n ih => simp only [sumN]; rw [ih]; grind

theorem sumN_congr (n : Nat) (f g : Nat → Rat) (h : ∀ j, j < n → f j = g j) : sumN n f = sumN n g := by
  induction n with
  | zero => simp [sumN]
  | succ n ih =>
    simp only [sumN]
    rw [ih (fun j hj => h j (by omega)), h n (by omega)]

/-- A sum that is `x` at one index below `n` and zero elsewhere is `x`. -/
theorem sumN_single (n a : Nat) (x : Rat) (h : a < n) : sumN n (fun j => if a = j then x else 0) = x := by
  induction n with
  | zero => omega
  | succ n ih =>
    simp only [sumN]
    rcases Nat.lt_or_ge a n with h1 | h1
    · rw [ih h1]
      have : (if a = n then x else (0 : Rat)) = 0 := by
        have : a ≠ n := by omega
        simp [this]
      rw [this]; grind
    · have e : a = n := by omega
      subst e
      have z : sumN a (fun j => if a = j then x else (0 : Rat)) = 0 := by
        have : sumN a (fun j => if a = j then x else (0 : Rat)) = sumN a (fun _ => (0 : Rat)) :=
          sumN_congr a _ _ (fun j hj => by
            have : a ≠ j := by omega
            simp [this])
        rw [this]
        clear this ih h h1
        induction a with
        | zero => simp [sumN]
        | succ m ihm => simp only [sumN]; rw [ihm]; grind
      rw [z]; simp only [if_true]; grind

/-- A link's ends are junction numbers below `n`. -/
def Link.ok (n : Nat) (l : Link) : Prop := l.nl < n ∧ ∀ b, l.nh = some b → b < n

/-- Over all junctions, a link between two junctions adds nothing, and a link to an outfall
takes its flow out of the system. -/
theorem sumN_contrib (n : Nat) (l : Link) (h : l.ok n) :
    sumN n (contrib l) = -(if l.nh = none then l.q else 0) := by
  unfold contrib
  rw [sumN_sub]
  have e2 : sumN n (fun j => if l.nl = j then l.q else 0) = l.q := sumN_single n l.nl l.q h.1
  rw [e2]
  cases hnh : l.nh with
  | none =>
    have : sumN n (fun j => if (none : Option Nat) = some j then l.q else 0) = 0 := by
      have : sumN n (fun j => if (none : Option Nat) = some j then l.q else 0) = sumN n (fun j => (0 : Rat) * 0) :=
        sumN_congr n _ _ (fun j _ => by simp)
      rw [this, sumN_mul]; grind
    rw [this]; simp only [if_true]; grind
  | some b =>
    have hb := h.2 b hnh
    have : sumN n (fun j => if some b = some j then l.q else 0) = l.q := by
      have : sumN n (fun j => if some b = some j then l.q else 0) = sumN n (fun j => if b = j then l.q else 0) :=
        sumN_congr n _ _ (fun j _ => by simp)
      rw [this]; exact sumN_single n b l.q hb
    rw [this]
    have : (if (some b : Option Nat) = none then l.q else (0 : Rat)) = 0 := by simp
    rw [this]; grind

/-- Flow leaving the system through outfall links. -/
def outflow : List Link → Rat
  | [] => 0
  | l :: ls => outflow ls + (if l.nh = none then l.q else 0)

/-- **The flow sums add up.**  Over every junction, SUMQ totals the inflow less the outfall
flow: whatever one junction loses through a link another gains, for any network, loops
and all. -/
theorem sumq_total (n : Nat) (qin : Nat → Rat) (links : List Link) (h : ∀ l, l ∈ links → l.ok n) :
    sumN n (sumq qin links) = sumN n qin - outflow links := by
  induction links with
  | nil =>
    have : sumN n (sumq qin []) = sumN n qin := sumN_congr n _ _ (fun j _ => rfl)
    rw [this]; simp only [outflow]; grind
  | cons l ls ih =>
    have e : sumN n (sumq qin (l :: ls)) = sumN n (fun j => sumq qin ls j + contrib l j) := rfl
    rw [e, sumN_add, ih (fun l' hl' => h l' (List.mem_cons_of_mem _ hl')),
        sumN_contrib n l (h l List.mem_cons_self)]
    simp only [outflow]; grind

/-- TRANSX 314 without the test that follows it. -/
def freeStep (y sumq dt as : Rat) : Rat := y + sumq * dt / as

/-- **One free-surface step moves exactly the water the flows say.**  Summed over the
junctions, surface area times rise equals DELT times (inflow - outfall flow), provided no
junction has zero surface area and none is reset by TRANSX 316. -/
theorem free_step_conserves (n : Nat) (qin y as : Nat → Rat) (dt : Rat) (links : List Link)
    (h : ∀ l, l ∈ links → l.ok n) (has : ∀ j, j < n → as j ≠ 0) :
    sumN n (fun j => as j * (freeStep (y j) (sumq qin links j) dt (as j) - y j))
      = dt * (sumN n qin - outflow links) := by
  have e : sumN n (fun j => as j * (freeStep (y j) (sumq qin links j) dt (as j) - y j))
      = sumN n (fun j => sumq qin links j * dt) :=
    sumN_congr n _ _ (fun j hj => by
      have := has j hj
      unfold freeStep; grind)
  rw [e, sumN_mul, sumq_total n qin links h]; grind

/-! ## The reset of a negative depth (TRANSX 316 and 200) makes water -/

/-- `IF(Y(J).LT.0.) Y(J)=0.` -/
def clamp0 (y : Rat) : Rat := if y < 0 then 0 else y

/-- The reset never lowers a depth, and when it acts the junction holds AS x |Y| more water
than the flows gave it. -/
theorem clamp0_ge (y : Rat) : y ≤ clamp0 y := by unfold clamp0; split <;> grind
theorem clamp0_water (y as : Rat) (hy : y < 0) : as * (clamp0 y - y) = as * (-y) := by
  unfold clamp0; split <;> grind

/-! ## Two ways of adding up an outfall's volume

The junction equations use the mean of the old and new flow, 0.5 (Q + QO) (TRANSX 273), but
the outflow total of the report uses the new flow alone, Q(N) x DELT (TRANSX 364). -/

/-- Sum of 0.5 (previous + this) over the steps. -/
def trapSum : Rat → List Rat → Rat
  | _, [] => 0
  | q0, q :: r => (q0 + q) / 2 + trapSum q r
/-- Sum of the new flows over the steps. -/
def rectSum : List Rat → Rat
  | [] => 0
  | q :: r => q + rectSum r
/-- The flow at the end of the run. -/
def lastFlow : Rat → List Rat → Rat
  | q0, [] => q0
  | _, q :: r => lastFlow q r

/-- **The two totals differ by half a step of (first flow - last flow), whatever happens in
between.**  The difference does not grow with the length of the run. -/
theorem outfall_bookkeeping (q0 : Rat) (qs : List Rat) :
    trapSum q0 qs - rectSum qs = (q0 - lastFlow q0 qs) / 2 := by
  induction qs generalizing q0 with
  | nil => simp only [trapSum, rectSum, lastFlow]; grind
  | cons q r ih =>
    simp only [trapSum, rectSum, lastFlow]
    have := ih q
    grind

/-- An outfall that starts dry and ends at 40 cfs: the report's total is 20 x DELT more than
the junction equations moved. -/
example : trapSum 0 [10, 30, 40] - rectSum [10, 30, 40] = -20 := by decide +kernel

end Extran3
