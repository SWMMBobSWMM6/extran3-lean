#!/usr/bin/env python3
"""edge.patch.py DIR - stage 4 counter, added to a copy already made by tools/instrument.py.
A conduit with one surcharged end and one free-surface end: the free junction is stepped on
the first pass of the surcharge iteration with the first-pass flow (TRANSX 311, 314), and the
later passes change that flow (TRANSX 232-234 recompute it) without stepping the junction
again.  EDGE is the water this makes: at each accepted step, for each such conduit,
0.5*(first-pass flow - accepted flow)*DELT, signed as a gain of the free junction.
Prints ' LEAN EDGE net, sum of sizes, count'.  Changes no result.  Run with python3 -I."""
import sys, os
p = os.path.join(sys.argv[1], 'transx.f'); s = open(p).read()
def rep(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a)
    s = s.replace(a, b)
a = "      COMMON/SURCHG/SURTOL,ITMAX\n"
i = s.index(a) + len(a)
s = s[:i] + "      COMMON/LEANE/QF1(187),DEDGE,DEDGA,DEDD,NEDGE\n      DOUBLE PRECISION DEDGE,DEDGA,DEDD\n" + s[i:]
rep("  341 DQDH=1./(1.-AKON)*32.2*DELT*AT(N)/LEN(N)\n",
    "  341 DQDH=1./(1.-AKON)*32.2*DELT*AT(N)/LEN(N)\n      IF(IT.EQ.0) QF1(N)=Q(N)\n")
rep("  565 XEMAX=0.\n",
    "  565 XEMAX=0.\n"
    "      DO 9571 N=1,NTC\n"
    "      NL=NJUNC(N,1)\n"
    "      NH=NJUNC(N,2)\n"
    "      IF(JCHECK(NL).EQ.IND(2).AND.JCHECK(NH).EQ.IND(2)) GO TO 9571\n"
    "      IF(JCHECK(NL).NE.IND(2).AND.JCHECK(NH).NE.IND(2)) GO TO 9571\n"
    "      DEDD=0.5D0*DBLE(QF1(N)-Q(N))*DBLE(DELT)\n"
    "      IF(JCHECK(NL).NE.IND(2)) DEDD=-DEDD\n"
    "      DEDGE=DEDGE+DEDD\n"
    "      DEDGA=DEDGA+DABS(DEDD)\n"
    "      IF(DEDD.NE.0.D0) NEDGE=NEDGE+1\n"
    " 9571 CONTINUE\n")
rep("      WRITE(N6,*) 'LEAN SUMQIN',SUMQIN\n",
    "      WRITE(N6,*) 'LEAN EDGE',DEDGE,DEDGA,NEDGE\n      WRITE(N6,*) 'LEAN SUMQIN',SUMQIN\n")
open(p, 'w').write(s); print('patched', p)
