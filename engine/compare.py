#!/usr/bin/env python3
"""compare.py - set the Lean model's worked values (lean Check.lean) beside the compiled 1981
routines (engine/harness_*.out).  Run from the project root with python3 -I.
Also compares the circular columns of the BLOCK DATA tables with the exact circle."""
import re, sys, math, subprocess
lean = {}
for line in open('engine/lean_values.txt'):
    m = re.match(r'(\S+) (\S+) (-?\d+)e-6$', line.strip())
    if m: lean[(m.group(1), m.group(2))] = int(m.group(3)) / 1e6
def frac(x):
    a = x.split('/'); return float(a[0]) / float(a[1]) if len(a) == 2 else float(a[0])
lean = {(k, round(frac(d), 6)): v for (k, d), v in lean.items()}
hyd = {}
for build in ('printed', 'fixed'):
    for line in open(f'engine/harness_hydrad_{build}.out'):
        t = line.split()
        if t and t[0] == 'HYD': hyd[(build, int(t[1]), round(float(t[2]), 6))] = tuple(float(x) for x in t[3:6])
n = bad = 0; worst = 0.0
def chk(label, a, b, tol=2e-4):
    global n, bad, worst
    n += 1; d = abs(a - b); rel = d / max(1.0, abs(b)); worst = max(worst, rel)
    if rel > tol: bad += 1; print('  DIFFERS', label, a, b)
for (k, d), v in sorted(lean.items()):
    if k == 'circ_area': chk(f'{k} {d}', hyd[('printed', 1, d)][0], v)
    if k == 'circ_width': chk(f'{k} {d}', hyd[('printed', 1, d)][1], v)
    if k == 'egg_area': chk(f'{k} {d}', hyd[('printed', 4, d)][0], v)
    if k == 'rect_area_printed': chk(f'{k} {d}', hyd[('printed', 2, d)][0], v)
    if k == 'rect_area_fixed': chk(f'{k} {d}', hyd[('fixed', 2, d)][0], v)
    if k == 'rect_width_fixed': chk(f'{k} {d}', hyd[('fixed', 2, d)][1], v)
    if k == 'rect_hrad_printed': chk(f'{k} {d}', hyd[('printed', 2, d)][2], v)
    if k == 'trap_area': chk(f'{k} {d}', hyd[('printed', 3, d)][0], v)
    if k == 'trap_width': chk(f'{k} {d}', hyd[('printed', 3, d)][1], v)
# weir: Q = CONST x 9 x (ymax-2)^1.5, signed
for line in open('engine/harness_bound.out'):
    m = re.match(r'\s*WEIR\s+Y1=\s*([\d.]+)\s+Y2=\s*([\d.]+)\s+Q=\s*(-?[\d.]+)', line)
    if not m: continue
    y1, y2, q = map(float, m.groups()); hi, lo = max(y1, y2), min(y1, y2)
    r = round((lo - 2) / (hi - 2), 6) if lo > 2 else None
    const = abs(q) / (9 * (hi - 2) ** 1.5)
    key = min((k for k in lean if k[0] == 'submerge'), key=lambda k: abs(k[1] - (r if r is not None else 0)))
    if r is not None: chk(f'weir factor at ratio {r}', const, lean[key], 5e-4)
    else: chk('free weir factor', const, 1.0, 5e-4)
    if y1 == y2: print(f'  weir at equal levels {y1}: Q = {q} cfs (sign +)')
# pump
vw = [float(m.group(1)) for m in re.finditer(r'PUMP  IT=\s*\d+\s+VWELL=\s*([\d.]+)', open('engine/harness_bound.out').read())]
for i, k in enumerate((2, 3, 4, 5)): chk(f'well after {k} passes', vw[i + 1], lean[('well', float(k))])
print(f'{n} values compared, {bad} differ, largest relative difference {worst:.2e}')
# circular columns against the exact circle
src = open(sys.argv[1]).read() if len(sys.argv) > 1 else None
if src:
    def tab(name):
        body = re.search(r'DATA %s/(.*?)/' % name, src, re.S).group(1)
        v = []
        for l in body.split('\n'):
            v += [float(x) for x in re.findall(r'\d*\.\d+', l[6:])]
        return v[:26]
    A, R, W = tab('ANORM'), tab('HRNORM'), tab('TWNORM')
    da = dr = dw = 0
    for i in range(26):
        f = i / 25
        th = 2 * math.acos(1 - 2 * f)
        a = (th - math.sin(th)) / (2 * math.pi); w = math.sin(th / 2)
        r = (1 - math.sin(th) / th) if th > 0 else 0
        da = max(da, abs(A[i] - a))
        if 1 <= i <= 24: dw = max(dw, abs(W[i] - w)); dr = max(dr, abs(R[i] - r))
    print(f'circular table against the exact circle: area within {da:.5f}, width within {dw:.5f} (rows 2-25), radius within {dr:.5f} (rows 2-25)')
    print(f'  rows 1 and 26: width {W[0]} and {W[25]} where the circle has 0; radius {R[0]} at zero depth where the circle has 0')
