#!/usr/bin/env python3
"""score.py EXE DECKS SWMM_RPTS OUT TAG > tsv - stage 4: one EXTRAN III engine against the
SWMM 5.2.4 reports that sweep3.py left in SWMM_RPTS.  For each deck: the junction whose
largest depth differs most from SWMM 5.  Run with python3 -I."""
import sys, os, subprocess, glob, statistics
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from peaks import peaks
from sweep3lib import swmm_peaks
exe, decks, rpts, out, tag = sys.argv[1:6]
os.makedirs(out, exist_ok=True)
print('deck\tcont\tmedian\tmax\tnode\textran\tswmm')
for d in sorted(glob.glob(os.path.join(decks, '*.dat'))):
    n = os.path.basename(d)[:-4]; r = os.path.join(out, f'{n}.{tag}')
    try: subprocess.run([exe, d, r], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=300)
    except subprocess.TimeoutExpired: pass
    sw = swmm_peaks(os.path.join(rpts, n + '.rpt'))[0]
    dep, _, cont = peaks(r) if os.path.exists(r) else ({}, {}, '')
    common = [j for j in sw if j.isdigit() and int(j) in dep]
    if not common: print(f'{n}\t{cont}\t\t\t\t\t'); continue
    diffs = [(abs(dep[int(j)] - sw[j]), j) for j in common]; mx, wj = max(diffs)
    print(f'{n}\t{cont}\t{statistics.median(x for x, _ in diffs):.3f}\t{mx:.3f}\t{wj}\t{dep[int(wj)]}\t{sw[wj]}'); sys.stdout.flush()
