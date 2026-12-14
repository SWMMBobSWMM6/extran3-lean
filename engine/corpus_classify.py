#!/usr/bin/env python3
"""corpus_classify.py TSV... > tsv - stage 9: for each corpus model whose largest peak moved a foot
or more between released and patched SWMM 5.2.4, the kind of node that moved: a junction on a
FORCE_MAIN cross section, a junction 100 ft deep or more, or other; and which way it moved.
Run from the corpus folder with python3 -I."""
import sys, re, collections
rows = []
for f in sys.argv[1:]:
    for l in open(f):
        p = l.rstrip('\n').split('\t')
        if len(p) >= 13 and p[1] == 'ok' and p[2] == 'ok' and p[7] and abs(float(p[7])) >= 1: rows.append(p)
def sec(t, n):
    m = re.search(r'\[' + n + r'\](.*?)(?:\n\[|\Z)', t, re.S)
    return [l.split() for l in (m.group(1).split('\n') if m else []) if l.strip() and not l.strip().startswith(';')]
print('model\tnode\treleased\tpatched\tchange\tkind')
for p in rows:
    t = open(p[0], errors='replace').read(); node = p[6]
    fm = {q[0] for q in sec(t, 'XSECTIONS') if len(q) > 1 and q[1].upper() == 'FORCE_MAIN'}
    ends = set()
    for q in sec(t, 'CONDUITS'):
        if len(q) > 2 and q[0] in fm: ends |= {q[1], q[2]}
    md = None
    for q in sec(t, 'JUNCTIONS'):
        if q[0] == node and len(q) > 2:
            try: md = float(q[2])
            except ValueError: pass
    kind = 'force main' if node in ends else 'deep junction' if (md is not None and md >= 100) else 'other'
    print('\t'.join([p[0], node, p[9], p[10], p[7], kind]))
