#!/usr/bin/env python3
"""tables.py BLKDAT.F [TABLES.LEAN] - read ANORM, HRNORM and TWNORM from the DATA statements
of the listing (port/blkdat.f) and print them as the Lean lists of Extran3/Tables.lean
(values x 10,000).  With a second argument, check that file holds exactly these numbers.
Run with python3 -I."""
import re, sys
src = open(sys.argv[1]).read()
def table(name):
    body = re.search(r'DATA %s/(.*?)/' % name, src, re.S).group(1)
    vals = []
    for line in body.split('\n'):
        if line.strip():
            vals += re.findall(r'\d*\.\d+', line[6:])
    assert len(vals) == 130, (name, len(vals))
    out = []
    for v in vals:
        a, b = v.split('.'); out.append(int((a or '0') + (b + '0000')[:4]))
    return [out[k * 26:(k + 1) * 26] for k in range(5)]
T = {'anormT': table('ANORM'), 'hrnormT': table('HRNORM'), 'twnormT': table('TWNORM')}
def lean(name, t):
    rows = ',\n   '.join('[' + ', '.join(str(v) for v in r) + ']' for r in t)
    return f'def {name} : List (List Nat) :=\n  [{rows}]\n'
if len(sys.argv) > 2:
    text = open(sys.argv[2]).read(); ok = True
    for name, t in T.items():
        if lean(name, t) not in text: ok = False; print('MISMATCH', name)
    print('Tables.lean holds the listing\'s 390 table values' if ok else 'Tables.lean differs from the listing')
    sys.exit(0 if ok else 1)
for name, t in T.items(): print(lean(name, t))
