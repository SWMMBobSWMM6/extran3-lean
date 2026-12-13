#!/usr/bin/env python3
"""trace.patch.py SRC OUT C1 C2 - stage 5: a copy of TRANSX that prints every pass of the
surcharge iteration in cycles C1 to C2: ' LIT cycle pass ERROR TOL Y(1..8)'.  Changes no
result.  Builds OUT/ext.  Run with python3 -I."""
import sys, os, shutil, subprocess
src, out, c1, c2 = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
os.makedirs(out, exist_ok=True)
fs = sorted(f for f in os.listdir(src) if f.endswith('.f'))
for f in fs: shutil.copy(os.path.join(src, f), out)
p = os.path.join(out, 'transx.f'); s = open(p).read()
a = "  561 IT=IT+1\n"; assert s.count(a) == 1
s = s.replace(a, f"  561 IF(ICYC.GE.{c1}.AND.ICYC.LE.{c2}) WRITE(N6,9902) ICYC,IT,\n"
                 "     * ERROR,TOL,(Y(J),J=1,8)\n 9902 FORMAT(' LIT',I6,I4,2F9.3,8F7.2)\n      IT=IT+1\n")
open(p, 'w').write(s)
FL = "-std=legacy -ffixed-line-length-72 -fno-automatic -finit-local-zero -O0 -w".split()
subprocess.run(['gfortran', *FL, *fs, '-o', 'ext'], cwd=out, check=True); print('built', out)
