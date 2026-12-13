/-!
# INDATA: the numbers EXTRAN gives the links it makes for itself

```fortran
      IF (NCOND(N).GT.90000) GO TO 280                                  INDATA 131
      NCOND(N)=N+90000                                                  INDATA 391
```
A conduit number above 90000 ends the list of conduit cards, so no conduit a user enters can
carry one.  Orifices, weirs, pumps and outfalls get the number 90000 + N, N being the link's
position in the arrays, and the report prints it in five columns (I5).
-/
namespace Extran3

def internalNo (n : Nat) : Nat := n + 90000

/-- The number fits five digits exactly when the position is at most 9,999. -/
theorem internal_fits (n : Nat) : internalNo n ≤ 99999 ↔ n ≤ 9999 := by unfold internalNo; omega

/-- Different positions get different numbers. -/
theorem internal_distinct (m n : Nat) (h : internalNo m = internalNo n) : m = n := by
  unfold internalNo at h; omega

/-- An internal number is never one a user's conduit could have. -/
theorem internal_not_user (n user : Nat) (hn : 1 ≤ n) (hu : user ≤ 90000) : internalNo n ≠ user := by
  unfold internalNo; omega

/-- The 1981 arrays (187 links) and the workbench's enlarged arrays (5,000) both fit. -/
example : internalNo 187 = 90187 ∧ internalNo 5000 = 95000 := by decide
theorem enlarged_fits (n : Nat) (h : n ≤ 5000) : internalNo n ≤ 99999 := by unfold internalNo; omega

end Extran3
