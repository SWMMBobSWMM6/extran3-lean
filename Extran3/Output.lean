import Extran3.Basic
/-!
# OUTPUT and the end of TRANSX: the continuity check of the report

```fortran
  800 VLEFT=VLEFT+Y(J)*ASTORE(J)                                        TRANSX 459
      VLEFT = VLEFT + 0.5*(ANH + ANL)*LEN(N)                            TRANSX 473
      PCTERR = ((SUMQIN-SUMOUT-VLEFT)/SUMQIN)*100.                      OUTPUT 62
```
-/
namespace Extran3

/-- OUTPUT 62 as printed. -/
def pctPrinted (sumqin sumout vleft : Rat) : Rat := (sumqin - sumout - vleft) / sumqin * 100
/-- As fixed: the volume in the system at the start (VINIT) counted as water supplied. -/
def pctFixed (sumqin vinit sumout vleft : Rat) : Rat :=
  (sumqin + vinit - sumout - vleft) / (sumqin + vinit) * 100

/-- **Defect 10: a run that loses and makes no water at all still prints an error, equal to
the starting volume as a share of the inflow.**  The fixed formula prints zero.  (With no
inflow at all the Fortran divides by zero; Lean's `x / 0 = 0` hides that, so the theorem is
to be read for SUMQIN not zero.) -/
theorem pct_perfect_run (sumqin vinit sumout vleft : Rat)
    (hbal : sumqin + vinit = sumout + vleft) :
    pctPrinted sumqin sumout vleft = -(vinit / sumqin) * 100 ∧ pctFixed sumqin vinit sumout vleft = 0 := by
  unfold pctPrinted pctFixed
  constructor <;> grind

/-- 100,000 ft3 in, 2,000 ft3 in the pipes at the start, everything accounted for: -2 %
as printed. -/
example : pctPrinted 100000 97000 5000 = -2 ∧ pctFixed 100000 2000 97000 5000 = 0 := by decide +kernel

/-- With no starting volume the two agree. -/
theorem pct_same_when_empty (sumqin sumout vleft : Rat) :
    pctFixed sumqin 0 sumout vleft = pctPrinted sumqin sumout vleft := by
  unfold pctPrinted pctFixed; grind

/-! ## Defect 6 (TRANSX 459): the storage area is looked up by junction, not by storage unit

`DO 800 I=1,NSTORE` / `J=JSTORE(I)` / `VLEFT=VLEFT+Y(J)*ASTORE(J)`: ASTORE has one entry per
storage unit (20 of them), J is a junction's position (up to 187). -/
def storedPrinted (y astore : Nat → Rat) (j _i : Nat) : Rat := y j * astore j
def storedFixed (y astore : Nat → Rat) (j i : Nat) : Rat := y j * astore i

/-- The two agree only when the junction's position equals the storage unit's number (or
the areas happen to match). -/
theorem stored_same_iff (y astore : Nat → Rat) (j i : Nat) (hy : y j ≠ 0) :
    storedPrinted y astore j i = storedFixed y astore j i ↔ astore j = astore i := by
  unfold storedPrinted storedFixed
  constructor
  · intro h
    have : y j * (astore j - astore i) = 0 := by grind
    rcases Rat.mul_eq_zero.mp this with a | b
    · exact absurd a hy
    · grind
  · intro h; rw [h]

/-- One storage unit of 10,000 ft2 at the junction in position 7, 3 ft deep: 30,000 ft3
there, none of it counted as printed (ASTORE(7) is zero). -/
example : storedPrinted (fun _ => 3) (fun i => if i = 1 then 10000 else 0) 7 1 = 0 ∧
    storedFixed (fun _ => 3) (fun i => if i = 1 then 10000 else 0) 7 1 = 30000 := by decide +kernel

/-! ## Two rules for the water in a conduit

The flow equation uses AREA = 0.25 (ANL + 2 AMID + ANH) (HEAD 129); the volume left at the
end of the run uses 0.5 (ANH + ANL) (TRANSX 473). -/
def volFlowRule (anl amid anh len : Rat) : Rat := (1/4) * (anl + 2 * amid + anh) * len
def volLeftRule (anl anh len : Rat) : Rat := (1/2) * (anh + anl) * len

/-- They differ by a quarter of the length times (ANL + ANH - 2 AMID)... -/
theorem vol_rules_differ (anl amid anh len : Rat) :
    volLeftRule anl anh len - volFlowRule anl amid anh len = len * (anl + anh - 2 * amid) / 4 := by
  unfold volLeftRule volFlowRule; grind

/-- ...which is zero when the area is linear in depth (a rectangle), the mid-depth being the
mean of the end depths (HEAD 58). -/
theorem vol_rules_agree_rect (w ynl ynh len : Rat) :
    volLeftRule (w * ynl) (w * ynh) len = volFlowRule (w * ynl) (w * ((ynl + ynh) / 2)) (w * ynh) len := by
  unfold volLeftRule volFlowRule; grind

/-- **A surcharged end still moves water in the pipe.**  Take a rectangular conduit whose
upstream end is above the crown (its end area stays at the full area `af`) while the middle
is not yet full.  Raising the upstream head by `d` raises the mid-depth by d/2 (HEAD 58) and
the water in the pipe, by the flow rule, by W x d x LEN / 4.  The junction equation for a
surcharged junction has no storage term to pay for it. -/
theorem surcharged_end_fills_pipe (w af ynl ynh anh len d : Rat) :
    volFlowRule af (w * ((ynl + d + ynh) / 2)) anh len - volFlowRule af (w * ((ynl + ynh) / 2)) anh len
      = w * d * len / 4 := by
  unfold volFlowRule; grind

/-- A trapezoid (bottom 2, side slopes 1 and 1, area y (2 + y)), 1 ft deep at one end and
3 ft at the other, 100 ft long: 900 ft3 by the end rule, 850 by the flow rule. -/
example : volLeftRule 3 15 100 = 900 ∧ volFlowRule 3 8 15 100 = 850 := by decide +kernel

end Extran3
