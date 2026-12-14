#!/usr/bin/env python3
"""area_sweep.py SWMM_STOCK SWMM_PATCHED OUT INP... > tsv - stage 9: each model at MIN_SURFAREA
1, 4, 12.566, 50 and 200 ft2 and MAX_TRIALS 8 and 100, in SWMM 5.2.4 as released and with
swmm524_manhole.patch.  The node whose peak moves most between 8 and 100 trials, its depths, and
the continuity error at 8 trials.  Run with python3 -I."""
import sys, os, re, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sweep3lib import swmm_peaks
stock, patched, out = sys.argv[1:4]; os.makedirs(out, exist_ok=True)
print('model\tbuild\tarea_ft2\tnode\tdepth8\tdepth100\tmove\tcont8')
for inp in sys.argv[4:]:
    n = os.path.basename(inp)[:-4]; S = open(inp, errors='replace').read()
    for b, exe in (('released', stock), ('manhole', patched)):
        for a in ('1', '4', '12.566', '50', '200'):
            res = {}
            for t in (8, 100):
                s = re.sub(r'MIN_SURFAREA\s+[\d.]+', f'MIN_SURFAREA         {a}', S)
                s = re.sub(r'MAX_TRIALS\s+\d+', f'MAX_TRIALS           {t}', s)
                q = os.path.join(out, f'{n}.inp'); open(q, 'w').write(s)
                subprocess.run([exe, q, q[:-4] + '.rpt', q[:-4] + '.out'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=1200)
                res[t] = swmm_peaks(q[:-4] + '.rpt')
            js = [j for j in res[8][0] if j in res[100][0]]
            j = max(js, key=lambda j: abs(res[100][0][j] - res[8][0][j]))
            print(f'{n}\t{b}\t{a}\t{j}\t{res[8][0][j]}\t{res[100][0][j]}\t{res[100][0][j]-res[8][0][j]:.2f}\t{res[8][1]}'); sys.stdout.flush()
