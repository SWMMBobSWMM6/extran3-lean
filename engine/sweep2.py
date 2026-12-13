#!/usr/bin/env python3
"""sweep2.py DECKS BIN OUT > tsv - stage 2 sweep.  For every deck: the as-printed engine, the
trial engine without the reversal rule (engine/no_reversal.patch.py), and the instrumented
engine.  One line per deck: whether the report changes, the largest junction depth in each,
the largest change at any one junction, and the reversal and tolerance counters.
Run with python3 -I from the project root."""
import sys, os, subprocess, glob, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from peaks import peaks
decks, binn, out = sys.argv[1:4]
os.makedirs(out, exist_ok=True)
def run(exe, deck, rpt):
    try: subprocess.run([os.path.join(binn, exe), deck, rpt], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=180)
    except subprocess.TimeoutExpired: pass
cols = ['deck', 'changed', 'cont_printed', 'cont_norev', 'maxdepth_printed', 'maxdepth_norev', 'worst_junction', 'worst_depth_printed', 'worst_depth_norev',
        'maxflow_printed', 'maxflow_norev', 'nrev', 'revmax_cfs', 'rev_ft3', 'sumqin', 'tolzero', 'tolzero_limit', 'sursteps', 'limit', 'vol_free', 'vol_sur', 'resid', 'survol', 'survol_pos']
print('\t'.join(cols))
for d in sorted(glob.glob(os.path.join(decks, '*.dat'))):
    n = os.path.basename(d)[:-4]
    p, q, i = (os.path.join(out, n + e) for e in ('.p', '.n', '.i'))
    run('extran3', d, p); run('x3nr_port', d, q); run('x3i_port', d, i)
    dp, fp, cp = peaks(p); dn, fn, cn = peaks(q)
    same = open(p, 'rb').read() == open(q, 'rb').read()
    wj, wd = '', -1.0
    for j in dp:
        if j in dn and abs(dp[j] - dn[j]) > wd: wd, wj = abs(dp[j] - dn[j]), j
    t = open(i, errors='replace').read()
    def g(key, k):
        m = re.search(r'LEAN ' + key + r'\s+(.*)', t)
        return (m.group(1).split() + [''] * 5)[k] if m else ''
    row = [n, '0' if same else '1', cp, cn, max(dp.values()) if dp else '', max(dn.values()) if dn else '', wj, dp.get(wj, ''), dn.get(wj, ''),
           max(fp.values()) if fp else '', max(fn.values()) if fn else '', g('REVERSAL', 0), g('REVERSAL', 1), g('REVERSAL', 2), g('SUMQIN', 0),
           g('TOLZERO', 0), g('TOLZERO', 1), g('SURSTEPS BLIND', 0), g('SURSTEPS BLIND', 2),
           g('VOLERR', 0), g('VOLERR', 1), g('RESID', 0), g('SURVOL', 0), g('SURVOL', 1)]
    print('\t'.join(str(x) for x in row)); sys.stdout.flush()
