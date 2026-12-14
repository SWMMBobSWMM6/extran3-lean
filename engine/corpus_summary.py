#!/usr/bin/env python3
"""corpus_summary.py TSV... - stage 9: summary of corpus_run.py output.  Run with python3 -I."""
import sys, json, collections
rows = []
for f in sys.argv[1:]:
    for l in open(f):
        p = l.rstrip('\n').split('\t')
        if len(p) >= 13 and p[0] != 'model': rows.append(p)
def fl(x):
    try: return float(x)
    except ValueError: return None
ok = [r for r in rows if r[1] == 'ok' and r[2] == 'ok']
both_err = [r for r in rows if r[1] != 'ok' and r[2] != 'ok']
diff_status = [r for r in rows if (r[1] == 'ok') != (r[2] == 'ok')]
ch = [r for r in ok if r[7] and abs(float(r[7])) >= 0.1]
ch1 = [r for r in ok if r[7] and abs(float(r[7])) >= 1]
up = [r for r in ch1 if float(r[7]) > 0]
cs = [(abs(fl(r[4])) - abs(fl(r[3])), r) for r in ok if fl(r[3]) is not None and fl(r[4]) is not None]
S = {'models': len(rows), 'ran': len(ok), 'both_error': len(both_err), 'status_differs': [r[0] for r in diff_status],
     'errors': collections.Counter(r[1][:40] for r in both_err).most_common(6),
     'changed01': len(ch), 'changed1': len(ch1), 'changed1_up': len(up), 'changed5': sum(abs(float(r[7])) >= 5 for r in ch),
     'cont_worse': sum(d > .1 for d, _ in cs), 'cont_better': sum(d < -.1 for d, _ in cs), 'cont_same': sum(abs(d) <= .1 for d, _ in cs),
     'cont_gt1_stock': sum(abs(fl(r[3])) > 1 for _, r in cs), 'cont_gt1_patched': sum(abs(fl(r[4])) > 1 for _, r in cs),
     'cont_gt5_stock': sum(abs(fl(r[3])) > 5 for _, r in cs), 'cont_gt5_patched': sum(abs(fl(r[4])) > 5 for _, r in cs),
     'worst_worse': [[r[0], r[3], r[4]] for d, r in sorted(cs, key=lambda x: -x[0])[:8]],
     'best_better': [[r[0], r[3], r[4]] for d, r in sorted(cs, key=lambda x: x[0])[:5]],
     'largest_change': [[r[0], r[6], r[9], r[10], r[7]] for r in sorted(ch, key=lambda r: -abs(float(r[7])))[:10]],
     'by_folder': collections.Counter(r[0].split('/')[1] for r in ch1).most_common(10),
     'seconds_stock': round(sum(float(r[11]) for r in rows)), 'seconds_patched': round(sum(float(r[12]) for r in rows))}
print(json.dumps(S, indent=1))
