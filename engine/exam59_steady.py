#!/usr/bin/env python3
"""exam59_steady.py - stage 5: the steady depths of EXAM59 at its plateau inflow of 108 cfs, by
hand: every pipe full, Manning friction (n = 0.013, US units, 1.486), no other losses, the free
outfall 10013 at the full depth of its 2.95-ft pipe (critical depth for 108 cfs is above the
crown).  Inverts from the deck.  Run with python3 -I."""
import math
Q, n = 108.0, 0.013
def loss(D, L):
    A = math.pi * D * D / 4; R = D / 4
    return L * (n * Q / (1.486 * A * R ** (2 / 3))) ** 2
inv = {10001: 118.0, 10002: 117.5, 10003: 117.0, 10004: 116.5, 10005: 116.0, 10006: 115.5,
       10007: 82.2, 10008: 81.7, 10009: 81.2, 10010: 80.7, 10011: 80.2, 10012: 79.7, 10013: 79.2}
H = {10013: 79.2 + 2.95}
for j in (10012, 10011, 10010, 10009, 10008, 10007): H[j] = H[j + 1] + loss(2.95, 500)
for j in (10006, 10005, 10004, 10003, 10002, 10001): H[j] = H[j + 1] + loss(6.0, 500)
print('loss per 500 ft: 2.95-ft pipe %.2f ft, 6-ft pipe %.3f ft' % (loss(2.95, 500), loss(6.0, 500)))
for j in sorted(H): print(j, 'head %.2f ft' % H[j], 'depth %.2f ft' % (H[j] - inv[j]))
