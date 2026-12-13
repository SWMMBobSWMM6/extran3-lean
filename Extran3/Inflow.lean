import Extran3.Basic
/-!
# INFLOW: the inflow a time step is given from the hydrograph cards (listing lines 96-141)

```fortran
  100 QIN(J)=QINST(J)                                                   INFLOW 23
      SLOPE=(QCARD(L,2)-QCARD(L,1))/(TE-TEO)                            INFLOW 105
      Q1=QCARD(L,1)+SLOPE*(TIMEO-TEO)                                   INFLOW 106
      Q2=QCARD(L,2)                                                     INFLOW 107
  340 QIN(J)=QIN(J)+0.5*(Q1+Q2)*(TE-TIMEO)                              INFLOW 108
      Q2=QCARD(L,1)+SLOPE*(TIME-TEO)                                    INFLOW 126
  400 QIN(J)=QIN(J)+0.5*(Q1+Q2)*TTT                                     INFLOW 129
  440 QIN(J)=QIN(J)/DELT                                                INFLOW 132
```
INDATA 304 has already multiplied the constant inflow by DELT (`QINST(J)=QINST(J)*DELT`), so
QIN is a volume until line 132 divides it by DELT.
-/
namespace Extran3

/-- The hydrograph between two cards: a straight line through (t0, q1) with slope `s`. -/
def lineAt (q1 s t0 t : Rat) : Rat := q1 + s * (t - t0)

/-- INFLOW 108 and 129: half the sum of the end flows times the interval. -/
def trapVol (qa qb a b : Rat) : Rat := (1/2) * (qa + qb) * (b - a)

/-- On a straight line the trapezoid is the interval times the flow at its midpoint: the
exact volume under the line. -/
theorem trap_exact (q1 s t0 a b : Rat) :
    trapVol (lineAt q1 s t0 a) (lineAt q1 s t0 b) a b = (b - a) * lineAt q1 s t0 ((a + b) / 2) := by
  unfold trapVol lineAt; grind

/-- Two pieces of the same line add up to the whole. -/
theorem trap_additive (q1 s t0 a c b : Rat) :
    trapVol (lineAt q1 s t0 a) (lineAt q1 s t0 c) a c + trapVol (lineAt q1 s t0 c) (lineAt q1 s t0 b) c b
      = trapVol (lineAt q1 s t0 a) (lineAt q1 s t0 b) a b := by
  unfold trapVol lineAt; grind

/-- INFLOW 23 and 132 around the volume: QIN = (QINST x DELT + volume) / DELT. -/
def stepInflow (qinst vol dt : Rat) : Rat := (qinst * dt + vol) / dt

/-- **The inflow a step gets is the constant inflow plus the mean of the hydrograph over the
step**, exactly, when no card falls inside the step. -/
theorem step_inflow_is_mean (qinst q1 s t0 a dt : Rat) (hdt : dt ≠ 0) :
    stepInflow qinst (trapVol (lineAt q1 s t0 a) (lineAt q1 s t0 (a + dt)) a (a + dt)) dt
      = qinst + lineAt q1 s t0 (a + dt / 2) := by
  unfold stepInflow trapVol lineAt; grind

/-- When a card time `te` falls inside the step, line 108 takes the volume up to the card on
the old line and line 129 the rest on the new line (which starts at the card's flow): the
step's volume is still the exact volume under the broken line. -/
theorem step_inflow_across_card (qinst q1 s t0 a te b qe s2 : Rat) (hb : b ≠ a)
    (hcont : lineAt q1 s t0 te = qe) :
    stepInflow qinst (trapVol (lineAt q1 s t0 a) qe a te + trapVol qe (lineAt qe s2 te b) te b) (b - a) * (b - a)
      = qinst * (b - a) + (te - a) * lineAt q1 s t0 ((a + te) / 2) + (b - te) * lineAt qe s2 te ((te + b) / 2) := by
  have hne : b - a ≠ 0 := by grind
  unfold stepInflow
  have e1 := trap_exact q1 s t0 a te
  rw [hcont] at e1
  have e2 : trapVol qe (lineAt qe s2 te b) te b = (b - te) * lineAt qe s2 te ((te + b) / 2) := by
    have := trap_exact qe s2 te te b
    have h0 : lineAt qe s2 te te = qe := by unfold lineAt; grind
    rw [h0] at this; exact this
  rw [e1, e2]; grind

/-- Volume taken over a run of steps at times `ts`, all on one line. -/
def runVol (q1 s t0 : Rat) : Rat → List Rat → Rat
  | _, [] => 0
  | a, b :: r => trapVol (lineAt q1 s t0 a) (lineAt q1 s t0 b) a b + runVol q1 s t0 b r

def lastTime : Rat → List Rat → Rat
  | a, [] => a
  | _, b :: r => lastTime b r

/-- **Over any run of steps the volumes add up to the volume under the hydrograph**, with
nothing lost or made between steps, whatever the step lengths. -/
theorem run_volume_exact (q1 s t0 : Rat) (ts : List Rat) : ∀ a : Rat,
    runVol q1 s t0 a ts = trapVol (lineAt q1 s t0 a) (lineAt q1 s t0 (lastTime a ts)) a (lastTime a ts) := by
  induction ts with
  | nil => intro a; simp only [runVol, lastTime]; unfold trapVol; grind
  | cons b r ih =>
    intro a
    simp only [runVol, lastTime]
    rw [ih b]
    exact trap_additive q1 s t0 a b (lastTime b r)

/-- The hydrograph of EXAM57 between 0.25 h (25 cfs) and 0.5 h (50 cfs), three 10-second
steps from 900 s: 762.5 ft3, which is 30 s at the mid-time flow of 25.417 cfs. -/
example : runVol 25 (25/900) 900 900 [910, 920, 930] = 1525/2 := by decide +kernel

end Extran3
