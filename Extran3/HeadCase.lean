import Extran3.Head
/-!
# HEAD 28-52: which end of a conduit is given a critical section

```fortran
      IF(YNL.LE.0..AND.YNH.LE.0.) GO TO 220                             HEAD 28
      IF(YNL)10,10,20                                                   HEAD 29
   10 IF(HEAD2-ZP(N,1)) 240,15,15                                       HEAD 31
   15 IF(ZP(N,1).LE.Z(NL)) GO TO 160                                    HEAD 32
      GO TO 200                                                         HEAD 34
   20 IF(YNH) 25,25,30                                                  HEAD 36
   25 IF(ZP(N,2).LE.Z(NH)) GO TO 160                                    HEAD 37
      Y2=AMIN1(YC,YNORM)                                                HEAD 39
      GO TO 180                                                         HEAD 40
   30 IF(QP) 35,50,50                                                   HEAD 42
   35 IF(ZP(N,1)-Z(NL)) 160,160,40                                      HEAD 44
   40 CALL DEPTHX(N,NKLASS(N),QP,YC,YNORM,TIME,ICYC)                    HEAD 45
      IF(YC-YNL) 160,160,200                                            HEAD 46
   50 IF(ZP(N,2)-Z(NH)) 160,160,55                                      HEAD 48
   55 CALL DEPTHX(N,NKLASS(N),QP,YC,YNORM,TIME,ICYC)                    HEAD 49
      Y2=AMIN1(YC,YNORM)                                                HEAD 50
      IF(Y2-YNH) 120,120,180                                            HEAD 51
  120 IF(YNH-AMAX1(YC,YNORM)) 140,140,160                               HEAD 52
  140 FASNH=(YNH-Y2)/ABS(YNORM-YC)                                      HEAD 53
```
Labels: 220 dry pipe, 240 dry upstream end, 160 normal, 140 blend, 180 critical section
downstream, 200 critical section upstream.  YC and YNORM come from DEPTHX and are inputs here.
-/
namespace Extran3

inductive Branch where
  | dry | dryUp | normal | blend | critDown | critUp
  deriving DecidableEq, Repr

/-- What HEAD is given: depths above the pipe's two inverts, the downstream head, the pipe
inverts, the junction inverts, the flow, and DEPTHX's critical and normal depths. -/
structure HeadIn where
  ynl : Rat
  ynh : Rat
  head2 : Rat
  zp1 : Rat
  zp2 : Rat
  zNL : Rat
  zNH : Rat
  qp : Rat
  yc : Rat
  ynorm : Rat

/-- HEAD 28-52.  Line 28 (both ends dry) is folded into the test of line 29: the order of
the tests is the listing's. -/
def headCase (i : HeadIn) : Branch :=
  if i.ynl ≤ 0 then
    (if i.ynh ≤ 0 then .dry
     else if i.head2 - i.zp1 < 0 then .dryUp else if i.zp1 ≤ i.zNL then .normal else .critUp)
  else if i.ynh ≤ 0 then
    (if i.zp2 ≤ i.zNH then .normal else .critDown)
  else if i.qp < 0 then
    (if i.zp1 - i.zNL ≤ 0 then .normal else if i.yc - i.ynl ≤ 0 then .normal else .critUp)
  else
    (if i.zp2 - i.zNH ≤ 0 then .normal
     else if amin1 i.yc i.ynorm - i.ynh ≤ 0 then
       (if i.ynh - amax1 i.yc i.ynorm ≤ 0 then .blend else .normal)
     else .critDown)

/-- A pipe whose two inverts are at (or below) its junctions' inverts never gets a critical
section: DEPTHX is not consulted for it, whatever the flow. -/
theorem no_offset_never_critical (i : HeadIn) (h1 : i.zp1 ≤ i.zNL) (h2 : i.zp2 ≤ i.zNH) :
    headCase i = .dry ∨ headCase i = .dryUp ∨ headCase i = .normal := by
  unfold headCase; grind

/-- A critical section downstream needs the pipe to enter above the junction's invert. -/
theorem critDown_needs_drop (i : HeadIn) (h : headCase i = .critDown) : i.zNH < i.zp2 := by
  unfold headCase at h; grind

/-- A critical section upstream needs the pipe to leave above the junction's invert. -/
theorem critUp_needs_drop (i : HeadIn) (h : headCase i = .critUp) : i.zNL < i.zp1 := by
  unfold headCase at h; grind

/-- The blend is reached only with YNH between the smaller and the larger of YC and YNORM,
which is what `fasnh_range` asks for: on that branch FASNH is a fraction. -/
theorem blend_range (i : HeadIn) (h : headCase i = .blend) :
    amin1 i.yc i.ynorm ≤ i.ynh ∧ i.ynh ≤ amax1 i.yc i.ynorm := by
  unfold headCase at h; grind

/-- Positive flow into a drop: three outcomes, by where YNH lies against YC and YNORM. -/
theorem positive_drop (i : HeadIn) (hl : 0 < i.ynl) (hh : 0 < i.ynh) (hq : 0 ≤ i.qp)
    (hd : i.zNH < i.zp2) :
    headCase i = (if i.ynh < amin1 i.yc i.ynorm then .critDown
                  else if i.ynh ≤ amax1 i.yc i.ynorm then .blend else .normal) := by
  unfold headCase; grind

/-- Adverse flow out of a drop: two outcomes and no blend. -/
theorem adverse_drop (i : HeadIn) (hl : 0 < i.ynl) (hh : 0 < i.ynh) (hq : i.qp < 0)
    (hd : i.zNL < i.zp1) :
    headCase i = (if i.yc ≤ i.ynl then .normal else .critUp) := by
  unfold headCase; grind

/-! ## The share of surface area each junction gets from its half of the pipe

HEAD 64-65 (normal, blend), 77 (critical downstream: nothing to NH), 89 (critical upstream:
nothing to NL). -/
def shareDown (b : Branch) (ynh yc ynorm : Rat) : Rat :=
  match b with
  | .normal => 1
  | .blend => fasnh ynh yc ynorm
  | .critDown => 0
  | _ => 1

def shareUp (b : Branch) : Rat :=
  match b with
  | .critUp => 0
  | _ => 1

/-- At the lower end of the blend FASNH is 0: it meets the critical-downstream branch. -/
theorem blend_meets_critDown (yc ynorm : Rat) : fasnh (amin1 yc ynorm) yc ynorm = 0 := by
  unfold fasnh
  have h : amin1 yc ynorm - amin1 yc ynorm = 0 := by grind
  rw [h, Rat.div_def, Rat.zero_mul]

/-- At the upper end of the blend FASNH is 1: it meets the normal branch. -/
theorem blend_meets_normal (yc ynorm : Rat) (hne : yc ≠ ynorm) :
    fasnh (amax1 yc ynorm) yc ynorm = 1 := by
  unfold fasnh
  have hd : absq (ynorm - yc) ≠ 0 := by unfold absq; split <;> grind
  have hn : amax1 yc ynorm - amin1 yc ynorm = absq (ynorm - yc) := by
    unfold amax1 amin1 absq; split <;> split <;> grind
  rw [hn, Rat.div_def, Rat.mul_inv_cancel _ hd]

/-- So the downstream junction's share runs from 0 to 1 without a step as YNH rises from the
smaller to the larger of YC and YNORM (positive flow). -/
theorem down_share_no_step (yc ynorm : Rat) (hne : yc ≠ ynorm) :
    shareDown .blend (amin1 yc ynorm) yc ynorm = shareDown .critDown 0 yc ynorm ∧
    shareDown .blend (amax1 yc ynorm) yc ynorm = shareDown .normal 0 yc ynorm := by
  unfold shareDown
  exact ⟨blend_meets_critDown yc ynorm, blend_meets_normal yc ynorm hne⟩

/-- The upstream junction has no such blend: under adverse flow out of a drop its share is
1 with YNL at YC and 0 with YNL any amount below it. -/
theorem up_share_steps (i : HeadIn) (hh : 0 < i.ynh) (hq : i.qp < 0) (hd : i.zNL < i.zp1)
    (hyc : 0 < i.yc) (e : Rat) (he : 0 < e) (he2 : e < i.yc) :
    shareUp (headCase { i with ynl := i.yc }) = 1 ∧
    shareUp (headCase { i with ynl := i.yc - e }) = 0 := by
  constructor
  · rw [adverse_drop { i with ynl := i.yc } hyc hh hq hd]
    have h0 : i.yc ≤ i.yc := Rat.le_refl
    simp [shareUp, h0]
  · rw [adverse_drop { i with ynl := i.yc - e } (by show 0 < i.yc - e; grind) hh hq hd]
    have h0 : ¬ i.yc ≤ i.yc - e := by grind
    simp [shareUp, h0]

/-! ## A dry pipe still gives its junctions surface area
```fortran
  220 HEAD1=HEAD2                                                       HEAD 93
      YMID=0.                                                           HEAD 94
      CALL HYDRAD(N,NKLASS(N),YMID,RMID,AMID,BMID)                      HEAD 95
      IF(YNL.LT.-0.001) GO TO 230                                       HEAD 104
      AS(NL)=AS(NL)+BMID*LEN(N)/2.                                      HEAD 105
```
BMID is the table width at depth zero.  For a circular pipe that is the first TWNORM row,
0.3919 of the diameter (`twnorm_end_rows`, finding X3-8), so a junction whose pipes are all
dry has a surface area above zero and TRANSX 314 does not divide by zero. -/
def dryShare (bmid len : Rat) : Rat := bmid * len / 2

theorem dry_share_pos (bmid len : Rat) (hb : 0 < bmid) (hl : 0 < len) : 0 < dryShare bmid len := by
  unfold dryShare
  exact div_pos' (Rat.mul_pos hb hl) (by grind)

/-- A dry 4-ft circular pipe 400 ft long gives each junction 313.52 ft2. -/
example : dryShare ((3919 : Rat) / 10000 * 4) 400 = 31352 / 100 := by decide +kernel

-- worked cases
example : headCase { ynl := 2, ynh := 1, head2 := 11, zp1 := 12, zp2 := 10, zNL := 12, zNH := 8,
                     qp := 5, yc := 3/2, ynorm := 2 } = .critDown := by decide +kernel
example : headCase { ynl := 2, ynh := 7/4, head2 := 47/4, zp1 := 12, zp2 := 10, zNL := 12, zNH := 8,
                     qp := 5, yc := 3/2, ynorm := 2 } = .blend := by decide +kernel
example : headCase { ynl := 2, ynh := 3, head2 := 13, zp1 := 12, zp2 := 10, zNL := 12, zNH := 8,
                     qp := 5, yc := 3/2, ynorm := 2 } = .normal := by decide +kernel

end Extran3
