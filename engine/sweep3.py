#!/usr/bin/env python3
"""sweep3.py DECKS INPS BIN OUT > tsv - stage 3: EPA SWMM 5.2.4 as the outside reference.
For every deck: the SWMM 5 model the workbench's writer makes of it (engine/deck2inp.js) is
run in a native SWMM 5.2.4, and the largest depth at each node is compared with the same
junction in four EXTRAN III engines: as printed, bugs fixed, and each without the reversal
rule (engine/no_reversal.patch.py).  One line per deck.  Run with python3 -I."""
import sys, os, subprocess, glob, re, statistics
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from peaks import peaks
decks, inps, binn, out = sys.argv[1:5]
os.makedirs(out, exist_ok=True)
ENG = [('printed', 'extran3'), ('fixed', 'extran3_fixed'), ('norev', 'x3nr_port'), ('norev_fixed', 'x3nr_port_fixed')]
def run(args):
    try: subprocess.run(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=300)
    except subprocess.TimeoutExpired: pass
def swmm_peaks(rpt):
    if not os.path.exists(rpt): return {}, '', 'no report'
    t = open(rpt, errors='replace').read()
    err = re.search(r'ERROR \d+[^\n]*', t)
    d = {}
    m = re.search(r'Node Depth Summary(.*?)\n\s*\n\s*\*{5}', t, re.S)
    if m:
        for line in m.group(1).split('\n'):
            p = line.split()
            if len(p) >= 7 and p[1] in ('JUNCTION', 'OUTFALL', 'STORAGE', 'DIVIDER'):
                try: d[p[0]] = float(p[3])
                except ValueError: pass
    c = re.search(r'Flow Routing Continuity.*?Continuity Error \(%\) \.+\s*(-?[\d.]+)', t, re.S)
    return d, (c.group(1) if c else ''), (err.group(0)[:60] if err else '')
cols = ['deck', 'swmm_nodes', 'swmm_cont', 'swmm_error', 'compared']
for k, _ in ENG: cols += [f'{k}_cont', f'{k}_median', f'{k}_max', f'{k}_worst_node', f'{k}_worst_extran', f'{k}_worst_swmm']
print('\t'.join(cols))
for d in sorted(glob.glob(os.path.join(decks, '*.dat'))):
    n = os.path.basename(d)[:-4]
    inp = os.path.join(inps, n + '.inp'); rpt = os.path.join(out, n + '.rpt')
    if os.path.exists(inp): run([os.path.join(binn, 'swmm5'), inp, rpt, os.path.join(out, n + '.out')])
    try: os.remove(os.path.join(out, n + '.out'))
    except OSError: pass
    sw, sc, se = swmm_peaks(rpt)
    res = {}
    for k, exe in ENG:
        r = os.path.join(out, f'{n}.{k}'); run([os.path.join(binn, exe), d, r])
        res[k] = peaks(r) if os.path.exists(r) else ({}, {}, '')
    # nodes the writer adds (an outfall OUTnnn for a weir to nowhere) have no junction to compare with
    common = [j for j in sw if j.isdigit() and all(int(j) in res[k][0] for k, _ in ENG)]
    row = [n, len(sw), sc, se, len(common)]
    for k, _ in ENG:
        dep, _, cont = res[k]
        if common:
            diffs = [(abs(dep[int(j)] - sw[j]), j) for j in common]
            mx, wj = max(diffs)
            row += [cont, f'{statistics.median(x for x, _ in diffs):.3f}', f'{mx:.3f}', wj, dep[int(wj)], sw[wj]]
        else: row += [cont, '', '', '', '', '']
    print('\t'.join(str(x) for x in row)); sys.stdout.flush()
