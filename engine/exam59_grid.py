#!/usr/bin/env python3
"""exam59_grid.py EXE DECK OUT TAG > tsv - stage 6: EXAM59 (SURTOL 0.05) at DELT 2.5, 1.25 and
0.625 s (NTCYC and the two print cycles scaled to keep 3 hours) and ITMAX 1, 8, 30, 100, in one
engine.  Largest depth at junction 10001 and the continuity error.  Run with python3 -I."""
import sys, os, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from peaks import peaks
exe, deck, out, tag = sys.argv[1:5]; os.makedirs(out, exist_ok=True)
L = open(deck).read().split('\n'); c = L[3]
print('engine\tdelt\titmax\tdepth_10001\tcontinuity_pct')
for dt, k in (('2.5', 1), ('1.25', 2), ('.625', 4)):
    for it in (1, 8, 30, 100):
        M = list(L); M[3] = f'{4320*k:5d}{dt:>5s}{c[10:35]}{640*k:5d}{800*k:5d}{c[45:50]}{it:5d}  .05'
        d0 = os.path.join(out, f'{tag}.dat'); o = os.path.join(out, f'{tag}.out'); open(d0, 'w').write('\n'.join(M))
        subprocess.run([exe, d0, o], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=1800)
        d, _, cc = peaks(o); print(f'{tag}\t{dt}\t{it}\t{d.get(10001)}\t{cc}'); sys.stdout.flush()
