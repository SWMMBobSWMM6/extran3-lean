#!/usr/bin/env python3
"""swmm_grid.py SWMM5 INP OUT TAG > tsv - stage 7: one SWMM 5 model at ROUTING_STEP 2.5, 1.25,
0.625 and 0.5 s and MAX_TRIALS 1, 8, 30, 100, nothing else changed.  Largest depth at every
node, and the routing continuity error.  Run with python3 -I."""
import sys, os, re, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sweep3lib import swmm_peaks
exe, inp, out, tag = sys.argv[1:5]; os.makedirs(out, exist_ok=True)
S = open(inp, errors='replace').read()
print('engine\tstep_s\ttrials\tnode\tdepth\tcontinuity_pct')
for step in ('2.5', '1.25', '0.625', '0.5'):
    for t in (1, 8, 30, 100):
        s = re.sub(r'MAX_TRIALS\s+\d+', f'MAX_TRIALS           {t}', S)
        s = re.sub(r'ROUTING_STEP\s+[\d.]+', f'ROUTING_STEP         {step}', s)
        q = os.path.join(out, f'{tag}.inp'); open(q, 'w').write(s)
        subprocess.run([exe, q, q[:-4] + '.rpt', q[:-4] + '.out'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=1800)
        d, c, _ = swmm_peaks(q[:-4] + '.rpt')
        for n in sorted(d): print(f'{tag}\t{step}\t{t}\t{n}\t{d[n]}\t{c}')
        sys.stdout.flush()
