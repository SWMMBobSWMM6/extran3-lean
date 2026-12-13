#!/usr/bin/env python3
"""well_iter.patch.py SRC OUT - trial patch for finding 2 (python3 -I).

BOUND 178-214 run again on every surcharge iteration when the junction above the wet well's
inlet pipe is surcharged, and each pass adds QINJ x DELT2 to the well.  The patch keeps the
well volume as it stood at the start of the full-step pass (IT = 0) and puts it back before
each repeat, so an iteration recomputes the pass and does not add another one.
Two lines after label 715, one DIMENSION.  A trial, tested only on the decks named in the
findings document.
"""
import sys, os, shutil
src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
for f in os.listdir(src):
    if f.endswith('.f'):
        shutil.copy(os.path.join(src, f), os.path.join(out, f))
p = os.path.join(out, 'bound.f'); s = open(p).read()
a = "      DIMENSION YDEP(187),YDEPT(187),QP(187)\n"
assert s.count(a) == 1
s = s.replace(a, a + "      DIMENSION VSAVE(20)\n")
a = "  715 IF(QINJ.LT.0.) QINJ=0.\n"
assert s.count(a) == 1
s = s.replace(a, a + "      IF(IT.LE.0) VSAVE(I)=VWELL(I)\n      IF(IT.GT.0) VWELL(I)=VSAVE(I)\n")
open(p, 'w').write(s)
print('patched', p)
