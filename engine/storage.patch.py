#!/usr/bin/env python3
"""storage.patch.py SRC OUT AMIN - stage 6 trial: a surcharged junction keeps a surface area of
AMIN ft2 (a manhole).  Its continuity then reads AMIN*(Y-Y0)/DELT = SUMQS, so the Newton step of
TRANSX 348 (and 232 at the half step) gains AMIN/DELT in its denominator and the storage term in
its residual, and ERROR (TRANSX 353) sums that residual.  Y0 is the depth at the start of the
step, saved after label 34.  AMIN = 0 gives back the listing.  Builds OUT/ext.  A trial, not a
release.  Run with python3 -I."""
import sys, os, shutil, subprocess
src, out, amin = sys.argv[1], sys.argv[2], float(sys.argv[3])
os.makedirs(out, exist_ok=True)
fs = sorted(f for f in os.listdir(src) if f.endswith('.f'))
for f in fs: shutil.copy(os.path.join(src, f), out)
p = os.path.join(out, 'transx.f'); s = open(p).read()
def rep(a, b):
    global s
    assert s.count(a) == 1, a
    s = s.replace(a, b)
A = f'{amin:.4f}'
rep("      COMMON/SURCHG/SURTOL,ITMAX\n", "      COMMON/SURCHG/SURTOL,ITMAX\n      DIMENSION YSTART(187)\n")
rep("   34 ICYC=ICYC+1\n", "   34 ICYC=ICYC+1\n      DO 9034 J=1,187\n 9034 YSTART(J)=Y(J)\n")
rep("      YT(J)=Y(J)+CORR*SUMQS(J)/DENOM\n",
    f"      DENOM=DENOM+{A}/DELT2\n      YT(J)=Y(J)+CORR*SUMQS(J)/DENOM\n")
rep("      Y(J)=YT(J)+CORR*SUMQS(J)/DENOM\n",
    f"      DENOM=DENOM+{A}/DELT\n      RESJ=SUMQS(J)-{A}*(YT(J)-YSTART(J))/DELT\n      Y(J)=YT(J)+CORR*RESJ/DENOM\n")
rep("      IF((Y(J)+Z(J)).LT.GRELEV(J)) ERROR=ERROR+SUMQS(J)\n",
    "      IF((Y(J)+Z(J)).LT.GRELEV(J)) ERROR=ERROR+RESJ\n")
open(p, 'w').write(s)
FL = "-std=legacy -ffixed-line-length-72 -fno-automatic -finit-local-zero -O0 -w".split()
subprocess.run(['gfortran', *FL, *fs, '-o', 'ext'], cwd=out, check=True); print('built', out, 'AMIN', A)
