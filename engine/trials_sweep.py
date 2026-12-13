#!/usr/bin/env python3
"""trials_sweep.py SWMM5 INPS OUT > tsv - stage 5: every SWMM 5 model run in EPA SWMM 5.2.4
with MAX_TRIALS 8 (its default), 30 and 100, HEAD_TOLERANCE as written, nothing else changed.
One line per model: largest depth at every numbered node in each run, the node that moves most
between 8 and 100 trials, and the continuity error of each run.  Run with python3 -I."""
import sys, os, re, glob, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sweep3lib import swmm_peaks
exe, inps, out = sys.argv[1:4]; os.makedirs(out, exist_ok=True)
T = (8, 30, 100)
print('model\t' + '\t'.join(f'cont{t}' for t in T) + '\tnode\t' + '\t'.join(f'depth{t}' for t in T) + '\tmaxmove8_100\tmaxmove8_30')
for p in sorted(glob.glob(os.path.join(inps, '*.inp'))):
    n = os.path.basename(p)[:-4]; s = open(p, errors='replace').read(); res = {}
    for t in T:
        m = re.sub(r'MAX_TRIALS\s+\d+', f'MAX_TRIALS           {t}', s) if 'MAX_TRIALS' in s else s.replace('[OPTIONS]\n', f'[OPTIONS]\nMAX_TRIALS           {t}\n', 1)
        q = os.path.join(out, f'{n}.{t}.inp'); r = q[:-4] + '.rpt'; open(q, 'w').write(m)
        try: subprocess.run([exe, q, r, q[:-4] + '.out'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)
        except subprocess.TimeoutExpired: pass
        for e in ('.out', '.inp'):
            try: os.remove(q[:-4] + e)
            except OSError: pass
        res[t] = swmm_peaks(r)
    nodes = [j for j in res[8][0] if j.isdigit() and all(j in res[t][0] for t in T)]
    if not nodes: print(n + '\t' * 9); continue
    mv = max(nodes, key=lambda j: abs(res[100][0][j] - res[8][0][j]))
    m30 = max(abs(res[30][0][j] - res[8][0][j]) for j in nodes)
    print('\t'.join([n] + [res[t][1] for t in T] + [mv] + [str(res[t][0][mv]) for t in T] + [f'{res[100][0][mv]-res[8][0][mv]:.2f}', f'{m30:.2f}'])); sys.stdout.flush()
