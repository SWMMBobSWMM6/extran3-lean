#!/usr/bin/env python3
"""exam59_passes.py EXTRAN_FIXED SWMM5 DECK INP OUT > tsv - stage 5: EXAM59's largest depth at
junction 10001 against the number of passes each program may make in a time step.
EXTRAN III (bugs fixed, which reads ITMAX from card 3): SURTOL 0.05, ITMAX 1 to 100.
EPA SWMM 5.2.4 (SURCHARGE_METHOD EXTRAN, as written): MAX_TRIALS 1 to 100, at ROUTING_STEP
2.5 s (as written) and 0.5 s.  Run with python3 -I."""
import sys, os, re, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from peaks import peaks
from sweep3lib import swmm_peaks
ext, swmm, deck, inp, out = sys.argv[1:6]; os.makedirs(out, exist_ok=True)
L = open(deck).read().split('\n'); S = open(inp, errors='replace').read()
print('program\tsetting\tvalue\tstep_s\tdepth_10001\tcontinuity_pct')
for it in (1, 2, 4, 8, 15, 30, 60, 100):
    M = list(L); M[3] = L[3][:50] + f'{it:5d}' + '  .05'
    open(os.path.join(out, 't.dat'), 'w').write('\n'.join(M))
    subprocess.run([ext, os.path.join(out, 't.dat'), os.path.join(out, 't.out')], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    d, _, c = peaks(os.path.join(out, 't.out'))
    print(f'EXTRAN III\tITMAX\t{it}\t2.5\t{d.get(10001)}\t{c}')
for step in ('2.5', '0.5'):
    for t in (1, 2, 4, 8, 15, 30, 60, 100):
        s = re.sub(r'MAX_TRIALS\s+\d+', f'MAX_TRIALS           {t}', S)
        s = re.sub(r'ROUTING_STEP\s+[\d.]+', f'ROUTING_STEP         {step}', s)
        q = os.path.join(out, 'm.inp'); open(q, 'w').write(s)
        subprocess.run([swmm, q, q[:-4] + '.rpt', q[:-4] + '.out'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        d, c, _ = swmm_peaks(q[:-4] + '.rpt')
        print(f'SWMM 5.2.4\tMAX_TRIALS\t{t}\t{step}\t{d.get("10001")}\t{c}')
