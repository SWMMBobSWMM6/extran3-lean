import Extran3
/-!
Worked values of the Lean transcriptions, printed for `engine/compare.py` to set beside what
the compiled 1981 routines return for the same inputs.  Exact rationals, shown as decimals.
-/
open Extran3

def cellOf (f : Rat) : Nat := if f ≥ 1 then 25 else (Rat.floor (25 * f)).toNat
def show6 (label : String) (x : Rat) : IO Unit :=
  IO.println s!"{label} {(x.num.toNat * 1000000 / x.den : Nat)} {if x < 0 then "-" else "+"}"
def showAbs (label : String) (x : Rat) : IO Unit :=
  IO.println s!"{label} {if x < 0 then "-" else ""}{((absq x).num.toNat * 1000000 / (absq x).den : Nat)}e-6"

def depths : List Rat := [1/2, 1, 2, 3, 384/100, 39/10, 4]

#eval do
  for d in depths do
    let f := d / 4
    showAbs s!"circ_area {d}" (tabArea (12566/1000) 0 (cellOf f) f)
    showAbs s!"circ_width {d}" (widthAt 4 0 (cellOf f) f)
    showAbs s!"egg_area {d}" (tabArea 10 3 (cellOf f) f)
  showAbs "circ_width 401/100" (widthAt 4 0 25 (401/400))
  for d in [(2 : Rat), 3, 5] do
    showAbs s!"rect_area_printed {d}" (rectAreaPrinted 4 d)
    showAbs s!"rect_area_fixed {d}" (rectAreaFixed 4 3 d)
    showAbs s!"rect_width_fixed {d}" (rectWidthFixed 4 3 d)
  showAbs "rect_hrad_printed 5" (rectHradPrinted 4 5)
  for d in [(1 : Rat), 2, 3, 5] do
    showAbs s!"trap_area {d}" (trapAreaHydrad 9 3 3 d)
    showAbs s!"trap_width {d}" (trapWidth 9 3 3 d)
  for r in [(1 : Rat), 3000/3001, 2999/3000, 6/7, 2/3, 3/10, 3/35] do
    showAbs s!"submerge {r}" (submergeConst r)
  showAbs "well 2" (wellPasses 12 10 2 5 9 1000 2000 3000 2 100)
  showAbs "well 3" (wellPasses 12 10 2 5 9 1000 2000 3000 3 100)
  showAbs "well 4" (wellPasses 12 10 2 5 9 1000 2000 3000 4 100)
  showAbs "well 5" (wellPasses 12 10 2 5 9 1000 2000 3000 5 100)
  for n in [1080, 1440, 2880, 1800, 3600, 720] do
    IO.println s!"steps {n} {stepsRun n}"
