#!/usr/bin/env python3
"""exam57_hand.py - a hand estimate of the steady depth at junction 10001 of EXAM57, to judge
which EXTRAN III variant is nearer.  Steady inflow 107 cfs; six 5-ft pipes; the last pipe is
steep, so critical depth at its upper end (junction 10006) controls.  Manning friction.
The loss in the adverse pipe 1005 is bracketed: full-pipe friction (low) and friction at
critical depth (high).  Run with python3 -I."""
import math
g, Q, D = 32.2, 107.0, 5.0
def geom(y):
    y = min(max(y, 1e-9), D); th = 2 * math.acos(1 - 2 * y / D)
    A = D * D / 8 * (th - math.sin(th)); P = D * th / 2; T = D * math.sin(th / 2)
    return A, A / P, T
lo, hi = 0.1, D - 1e-6
for _ in range(80):
    y = (lo + hi) / 2; A, R, T = geom(y)
    if Q * Q * T / (g * A ** 3) > 1: lo = y
    else: hi = y
yc = (lo + hi) / 2
def sf(n, A, R): return (n * (Q / A) / (1.486 * R ** (2 / 3))) ** 2
Af, Rf = math.pi * D * D / 4, D / 4
Ac, Rc, _ = geom(yc)
z = {10001: 78.5, 10002: 78.5, 10003: 78.5, 10004: 78.5, 10005: 78.0, 10006: 79.0, 10007: 73.0}
pipes = [(1001, .006, 200), (1002, .007, 200), (1003, .004, 200), (1004, .013, 200)]
qfull_1006 = 1.486 / .013 * Af * Rf ** (2 / 3) * math.sqrt((79.0 - 73.0) / 1100)
print(f'pipe 1006: full capacity {qfull_1006:.0f} cfs > {Q:.0f} cfs, so it runs part full; critical depth {yc:.2f} ft at junction 10006')
wl6 = z[10006] + yc
for name, s5 in (('low (full-pipe friction in 1005)', sf(.013, Af, Rf)), ('high (friction at critical depth in 1005)', sf(.013, Ac, Rc))):
    wl = wl6 + s5 * 1254
    for _, n, L in reversed(pipes): wl += sf(n, Af, Rf) * L
    print(f'{name}: water level at 10001 = {wl:.2f} ft, depth {wl - z[10001]:.2f} ft')
