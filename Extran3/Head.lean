import Extran3.Basic
/-!
# HEAD: the surface area a conduit gives its two junctions, and the area the flow uses

```fortran
  160 FASNH=1.0                                                         HEAD 57
      AS(NL)=AS(NL)+0.25*(BNL+BMID)*LEN(N)                              HEAD 64
      AS(NH)=AS(NH)+0.25*(BMID+BNH)*LEN(N)*FASNH                        HEAD 65
  260 AREA=0.25*(ANL+2.*AMID+ANH)                                       HEAD 129
      HRAD=0.25*(RNL+2.*RMID+RNH)                                       HEAD 132
```
-/
namespace Extran3

def asUp (bnl bmid len : Rat) : Rat := (1/4) * (bnl + bmid) * len
def asDown (bmid bnh len fasnh : Rat) : Rat := (1/4) * (bmid + bnh) * len * fasnh

/-- In the normal case (FASNH = 1) the two shares add up to the conduit's whole water
surface by the same 1-2-1 rule that weights the area and the radius. -/
theorem as_shares_sum (bnl bmid bnh len : Rat) :
    asUp bnl bmid len + asDown bmid bnh len 1 = len * ((bnl + 2 * bmid + bnh) / 4) := by
  unfold asUp asDown; grind

/-- HEAD 53: the share of the downstream half given to the downstream junction when its
depth lies between critical and normal depth. -/
def fasnh (ynh yc ynorm : Rat) : Rat := (ynh - amin1 yc ynorm) / absq (ynorm - yc)

/-- It is a fraction between 0 and 1 on the branch that computes it (HEAD 51-52 put YNH
between the smaller and the larger of YC and YNORM).  If YC = YNORM the branch divides zero
by zero; the theorem needs them different. -/
theorem fasnh_range (ynh yc ynorm : Rat) (hne : yc ≠ ynorm)
    (h1 : amin1 yc ynorm ≤ ynh) (h2 : ynh ≤ amax1 yc ynorm) :
    0 ≤ fasnh ynh yc ynorm ∧ fasnh ynh yc ynorm ≤ 1 := by
  unfold fasnh
  have hd : 0 < absq (ynorm - yc) := by unfold absq; split <;> grind
  have hn : ynh - amin1 yc ynorm ≤ absq (ynorm - yc) := by
    unfold amin1 amax1 at *; unfold absq; split <;> split <;> grind
  exact ⟨div_nonneg' (by grind) hd, div_le_one' hd hn⟩

/-! ## Defect 4 (HEAD 86): the same variable passed for two results
```fortran
      CALL HYDRAD(N,NKLASS(N),YMID,RMID,AMID,RMID)                      HEAD 86
      AS(NH)=AS(NH)+0.25*(BMID+BNH)*LEN(N)                              HEAD 89
```
HYDRAD's dummy arguments are (N,KLASS,DEPTH,HRAD,AREA,WIDTH) and it stores WIDTH, then AREA,
then HRAD.  Fortran passes addresses, so here WIDTH and HRAD are one cell. -/

/-- Memory: cell number to value. -/
def store (m : Nat → Rat) (c : Nat) (v : Rat) : Nat → Rat := fun i => if i = c then v else m i

/-- What HYDRAD leaves in memory: width, area, radius, stored in that order. -/
def hydradStores (m : Nat → Rat) (cR cA cW : Nat) (r a w : Rat) : Nat → Rat :=
  store (store (store m cW w) cA a) cR r

/-- As printed (cW = cR): RMID ends up holding the radius, the width is lost, and BMID is
not touched at all.  HEAD 89 then uses whatever BMID held from an earlier call. -/
theorem head86_as_printed (m : Nat → Rat) (cR cA cB : Nat) (r a w : Rat)
    (h1 : cB ≠ cR) (h2 : cB ≠ cA) :
    hydradStores m cR cA cR r a w cR = r ∧ hydradStores m cR cA cR r a w cB = m cB := by
  unfold hydradStores store; constructor <;> grind

/-- As fixed (the last argument is BMID): BMID receives the width. -/
theorem head86_fixed (m : Nat → Rat) (cR cA cB : Nat) (r a w : Rat)
    (h1 : cB ≠ cR) (h2 : cB ≠ cA) :
    hydradStores m cR cA cB r a w cB = w := by
  unfold hydradStores store; grind

end Extran3
