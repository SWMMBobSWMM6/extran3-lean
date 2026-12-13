#!/usr/bin/env python3
"""no_reversal.patch.py SRC OUT - trial: take out the two lines of TRANSX that replace a flow
by 0.001 cfs when the half-step and full-step flows have opposite signs (TRANSX 258 and 288).
A trial for finding X3-10, not a proposed fix.  Run with python3 -I."""
import sys, os, shutil
src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
for f in os.listdir(src):
    if f.endswith('.f'):
        shutil.copy(os.path.join(src, f), os.path.join(out, f))
p = os.path.join(out, 'transx.f'); s = open(p).read()
a = "      IF(DIRQT/DIRQ.LT.0.) Q(N)=0.001*DIRQ\n"; assert s.count(a) == 1
s = s.replace(a, "C     IF(DIRQT/DIRQ.LT.0.) Q(N)=0.001*DIRQ\n")
a = "      IF(DIRQT/DIRQ .LT. 0.) Q(N)=0.001*DIRQ\n"; assert s.count(a) == 1
s = s.replace(a, "C     IF(DIRQT/DIRQ .LT. 0.) Q(N)=0.001*DIRQ\n")
open(p, 'w').write(s); print('patched', p)
