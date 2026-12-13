#!/usr/bin/env python3
"""fix_variants.py TOOLS OUT - stage 4: one engine per fix.  TOOLS is tools/ of
extran3-1981.zip; its defect_variants.py holds each of the ten fixes as a patch to the
as-printed port.  This builds OUT/<fix>/ext for every fix by itself, plus 'printed' (none)
and 'corrected' (all ten).  Run with python3 -I."""
import sys, os, shutil, subprocess
tools, out = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
src = open(os.path.join(tools, 'defect_variants.py')).read()
i, j = src.index("import os, shutil"), src.index("if len(sys.argv) < 2")
ns = {}
exec(src[i:j].replace("os.path.dirname(os.path.abspath(__file__))", repr(tools)), ns)
P, SRC, FL, PORT = ns['P'], ns['SRC'], ns['FL'], ns['PORT']
TEN = ['trapz', 'exp', 'rect', 'headb', 'vleft', 'itmax', 'pump', 'pumpdry', 'rectcap', 'vinit']
for name, fixes in [('printed', []), ('corrected', TEN)] + [(k, [k]) for k in TEN]:
    d = os.path.join(out, name); shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    for f in SRC: shutil.copy(os.path.join(PORT, f), d)
    for k in fixes:
        for f, old, new in (P[k] if isinstance(P[k], list) else [P[k]]):
            s = open(os.path.join(d, f)).read(); assert s.count(old) == 1, (name, k, f)
            open(os.path.join(d, f), 'w').write(s.replace(old, new))
    subprocess.run(['gfortran', *FL, *SRC, '-o', 'ext'], cwd=d, check=True); print(name, fixes)
