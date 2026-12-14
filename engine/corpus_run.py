#!/usr/bin/env python3
"""corpus_run.py STOCK PATCHED LIST OUTDIR WORKER NWORKERS >> tsv - stage 9: every model of LIST
(size<TAB>path, one per line; the corpus's dynamic-wave models with the EXTRAN surcharge method)
run as written in EPA SWMM 5.2.4 as released and with swmm524_manhole.patch.  The input file is
read where it lies, so files it names are found; the report and output go to OUTDIR and are
deleted once read.  Per model: the error of each run, the continuity error of each, the number of
nodes, the largest change in a node's peak depth and where, the nodes changed by 0.1 ft or more,
and the seconds each run took.  Resumable: models already in OUTDIR/done-WORKER are skipped.
Run with python3 -I."""
import sys, os, subprocess, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sweep3lib import swmm_peaks
stock, patched, lst, out, w, nw = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], int(sys.argv[5]), int(sys.argv[6])
os.makedirs(out, exist_ok=True)
done_f = os.path.join(out, f'done-{w}')
done = set(open(done_f).read().split('\n')) if os.path.exists(done_f) else set()
items = [l.split('\t', 1)[1] for l in open(lst).read().split('\n') if l.strip()]
for k, path in enumerate(items):
    if k % nw != w or path in done: continue
    res = {}
    for b, exe in (('stock', stock), ('patched', patched)):
        r = os.path.join(out, f'w{w}.{b}.rpt'); o = r[:-4] + '.out'
        t0 = time.time()
        try:
            subprocess.run([exe, os.path.abspath(path), r, o], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=300)
            d, c, e = swmm_peaks(r); status = e or 'ok'
        except subprocess.TimeoutExpired:
            d, c, status = {}, '', 'timeout'
        res[b] = (d, c, status, time.time() - t0)
        for f in (r, o):
            try: os.remove(f)
            except OSError: pass
    a, b = res['stock'][0], res['patched'][0]
    js = [j for j in a if j in b]
    if js:
        j = max(js, key=lambda j: abs(b[j] - a[j])); mx = b[j] - a[j]
        n01 = sum(abs(b[x] - a[x]) >= 0.1 for x in js)
    else: j, mx, n01 = '', '', ''
    print('\t'.join(str(x) for x in (path, res['stock'][2], res['patched'][2], res['stock'][1], res['patched'][1], len(js), j,
                                      f'{mx:.3f}' if mx != '' else '', n01, a.get(j, ''), b.get(j, ''), f"{res['stock'][3]:.1f}", f"{res['patched'][3]:.1f}")))
    sys.stdout.flush()
    with open(done_f, 'a') as fh: fh.write(path + '\n')
