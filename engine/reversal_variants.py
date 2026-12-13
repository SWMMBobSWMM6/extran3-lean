#!/usr/bin/env python3
"""reversal_variants.py SRC OUT - stage 4: trial forms of the reversal rule (finding X3-10).
The rule stands twice in TRANSX: line 258 for conduits, line 288 for weirs, orifices, pumps
and outfalls.  Each place is given one of four forms, 16 engines in all, OUT/<c><o>/ext:
  k  keep     IF(DIRQT/DIRQ.LT.0.) Q(N)=0.001*DIRQ                      (the listing)
  r  remove   no rule
  a  average  on a reversal, Q(N)=0.5*(QT(N)+Q(N))
  s  SWMM 5   average, and if that still reverses, 0.001 cfs in the new direction
              (the form of dwflow.c: q = (1-omega)*qLast + omega*q;
                                     if ( q * qLast < 0.0 ) q = 0.001 * SGN(q);  omega = 0.5)
Run with python3 -I."""
import sys, os, shutil, subprocess
src, out = sys.argv[1], sys.argv[2]
FL = "-std=legacy -ffixed-line-length-72 -fno-automatic -finit-local-zero -O0 -w".split()
A = ("      IF(DIRQT/DIRQ.LT.0.) Q(N)=0.001*DIRQ\n", "      IF(DIRQT/DIRQ .LT. 0.) Q(N)=0.001*DIRQ\n")
FORM = {'k': None,
        'r': "C     (reversal rule removed)\n",
        'a': "      IF(DIRQT/DIRQ.LT.0.) Q(N)=0.5*(QT(N)+Q(N))\n",
        's': "      IF(DIRQT/DIRQ.LT.0.) Q(N)=0.5*(QT(N)+Q(N))\n      IF(QT(N)*Q(N).LT.0.) Q(N)=0.001*SIGN(1.,Q(N))\n"}
for c in 'kras':
    for o in 'kras':
        d = os.path.join(out, c + o); shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
        fs = sorted(f for f in os.listdir(src) if f.endswith('.f'))
        for f in fs: shutil.copy(os.path.join(src, f), d)
        p = os.path.join(d, 'transx.f'); s = open(p).read()
        for a, form in ((A[0], FORM[c]), (A[1], FORM[o])):
            assert s.count(a) == 1
            if form: s = s.replace(a, form)
        open(p, 'w').write(s)
        subprocess.run(['gfortran', *FL, *fs, '-o', 'ext'], cwd=d, check=True)
print('built 16 engines in', out)
