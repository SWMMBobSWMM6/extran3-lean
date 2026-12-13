#!/usr/bin/env python3
"""instrument.py SRC OUT - copy a port of EXTRAN III and add counters to TRANSX.

Nothing that computes a result is changed.  The counters are printed at the end of the
report on lines that begin ' LEAN'.  Run with python3 -I.
  ICYC NTCYC NPTOT     steps run, steps asked, plot points          (RunLength.lean)
  CLAMP                 water made by `IF(Y(J).LT.0.) Y(J)=0.`, ft3, and how often (Junction.lean)
  FLOOR                 times the surcharge floor YCROWN-0.001 acted               (Surcharge.lean)
  SURSTEPS BLIND LIMIT  accepted steps with a surcharged junction; of those, steps where |ERROR|
                        passed the test although one junction's |SUMQS| was above TOL; and
                        steps that ended at the iteration limit with |ERROR| above TOL (Surcharge.lean)
  WORST                 the largest |SUMQS| on a step that passed the test, with its ERROR and TOL
  ITER                  surcharge iterations in the whole run
  BOOK                  sum of 0.5 (QO - Q) DELT over outfalls, and 0.5 DELT (Q0 - Qn) (Junction.lean)
  RESID                 sum over accepted steps of SUMQS x DELT at surcharged junctions that are
                        not flooded (water the step left unplaced), ft3; the part of it at
                        junctions held at YCROWN-0.001; and the number of such junction-steps
  FREE                  sum of the change in 0.5 (Q+QO) DELT that the surcharge iterations made
                        at free-surface junctions after their depth was already set, ft3
  VOLERR                water that appeared (+) or vanished (-) step by step: the change in
                        the volume held in conduits (area x length, HEAD's own area), storage
                        units and wet wells, less (inflow - outfall flow - flooding) x DELT;
                        summed over steps with no surcharged junction, then over steps with
                        one or more; then the two step counts
  PUMPIT                passes of the off-line pump code made during surcharge iterations
                        (IT > 0), and the inflow volume QINJ x DELT2 those passes added      (Bound.lean)
  WEIR                  weir evaluations with the downstream level above the crest, and those
                        with the level ratio above 0.95                                      (Bound.lean)
  REVERSAL              times TRANSX 258 or 288 replaced a flow by 0.001 cfs; the largest flow so
                        replaced, cfs; the sum of the flows replaced x DELT, ft3            (Momentum.lean)
  TOLZERO               accepted steps with a surcharged junction and TOL below 0.01 cfs; of
                        those, steps that ran to the iteration limit                       (Surcharge.lean)
  SURVOL                conduit volume that changed because surcharged junctions changed head:
                        at each accepted step, the volume (HEAD's area x length) with every
                        junction at its new head, less the volume with the surcharged junctions
                        put back to their heads at the start of the step; summed over the run,
                        ft3.  A surcharged junction has no storage term, so nothing pays for
                        this.  Second number: the part from steps where it was positive  (Output.lean)
  VWELL                 wet well volumes at the end
"""
import sys, os, shutil
src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
for f in os.listdir(src):
    if f.endswith('.f'):
        shutil.copy(os.path.join(src, f), os.path.join(out, f))
p = os.path.join(out, 'transx.f'); s = open(p).read()
def rep(a, b, which=0):
    global s
    idx = -1
    for _ in range(which + 1):
        idx = s.index(a, idx + 1)
    s = s[:idx] + b + s[idx + len(a):]
rep("      COMMON/SURCHG/SURTOL,ITMAX\n",
    "      COMMON/SURCHG/SURTOL,ITMAX\n"
    "      COMMON/PUMP/ NPUMP,LPUMP(20),PRATE(20,3),VRATE(20,3),VWELL(20),\n"
    "     1 JPFUL(20),IPTYP(20)\n"
    "      DOUBLE PRECISION DDIFF,DCLAMP,DRESID,DFLRES,DFREE\n"
    "      DOUBLE PRECISION DVOL,DVOLO,DNET,DDSUR,DDFRE,DVOL0,DREV\n"
    "      DIMENSION QSAV(187),YSAV(187)\n"
    "      DOUBLE PRECISION DUNP,DUNPUP,DVMIX,DVNEW\n"
    "      COMMON/LEANC/NPIT,XPIN,NW95,NWSUB\n")
# volume held at the start of the step, from the areas HEAD has just returned
rep("  120 CONTINUE\n",
    "  120 CONTINUE\n"
    "      DVOL=0.D0\n"
    "      DO 9120 N=1,NTC\n"
    " 9120 DVOL=DVOL+DBLE(A(N))*DBLE(LEN(N))\n"
    "      IF(NSTORE.EQ.0) GO TO 9122\n"
    "      DO 9121 I=1,NSTORE\n"
    " 9121 DVOL=DVOL+DBLE(Y(JSTORE(I)))*DBLE(ASTORE(I))\n"
    " 9122 IF(NPUMP.EQ.0) GO TO 9124\n"
    "      DO 9123 I=1,NPUMP\n"
    " 9123 IF(IPTYP(I).EQ.1) DVOL=DVOL+DBLE(VWELL(I))\n"
    " 9124 IF(ICYC.EQ.1) DVOL0=DVOL\n"
    "      IF(ICYC.LE.1) GO TO 9125\n"
    "      IF(LSUR.GT.0) DDSUR=DDSUR+(DVOL-DVOLO-DNET)\n"
    "      IF(LSUR.GT.0) NDSUR=NDSUR+1\n"
    "      IF(LSUR.LE.0) DDFRE=DDFRE+(DVOL-DVOLO-DNET)\n"
    "      IF(LSUR.LE.0) NDFRE=NDFRE+1\n"
    " 9125 DVOLO=DVOL\n")
# the reversal rule, conduits (TRANSX 258) and other links (TRANSX 288)
for a, lab in (("      IF(DIRQT/DIRQ.LT.0.) Q(N)=0.001*DIRQ\n", "9258"), ("      IF(DIRQT/DIRQ .LT. 0.) Q(N)=0.001*DIRQ\n", "9288")):
    rep(a, "      IF(DIRQT/DIRQ.GE.0.) GO TO " + lab + "\n"
           "      NREV=NREV+1\n"
           "      DREV=DREV+DBLE(ABS(Q(N)))*DBLE(DELT)\n"
           "      IF(ABS(Q(N)).GT.XREVMX) XREVMX=ABS(Q(N))\n"
           " " + lab + " CONTINUE\n" + a)
# depths at the start of the step; surface areas after the first full-step pass
rep("   60 QO(N)=Q(N)\n",
    "   60 QO(N)=Q(N)\n"
    "      DO 9060 J=1,NJ\n"
    " 9060 YSAV(J)=Y(J)\n")
# the full-step reset of a negative depth (the second of the two)
rep("      IF(Y(J).LT.0.) Y(J)=0.\n",
    "      IF(Y(J).LT.0.) DCLAMP=DCLAMP-DBLE(AS(J))*DBLE(Y(J))\n"
    "      IF(Y(J).LT.0.) NCLAMP=NCLAMP+1\n"
    "      IF(Y(J).LT.0.) Y(J)=0.\n")
rep("      IF(Y(J).LT.YCROWN) Y(J)=YCROWN-0.001\n",
    "      IF(Y(J).LT.YCROWN) NFLOOR=NFLOOR+1\n"
    "      IF(Y(J).LT.YCROWN) Y(J)=YCROWN-0.001\n")
rep("  565 DO 950 J=1,NJ\n",
    "  565 XEMAX=0.\n"
    "      NSJ=0\n"
    "      DO 951 J=1,NJ\n"
    "      IF(JCHECK(J).NE.IND(2)) GO TO 951\n"
    "      IF((Y(J)+Z(J)).GE.GRELEV(J)) GO TO 951\n"
    "      NSJ=NSJ+1\n"
    "      IF(ABS(SUMQS(J)).GT.XEMAX) XEMAX=ABS(SUMQS(J))\n"
    "  951 CONTINUE\n"
    "      IF(NSJ.GT.0) NSURST=NSURST+1\n"
    "      IF(NSJ.GT.0.AND.XEMAX.GT.TOL.AND.ABS(ERROR).LE.TOL)\n"
    "     1 NBLIND=NBLIND+1\n"
    "      IF(NSJ.GT.0.AND.ABS(ERROR).GT.TOL) NLIMIT=NLIMIT+1\n"
    "      IF(NSJ.GT.0.AND.TOL.LT.0.01) NTOLZ=NTOLZ+1\n"
    "      IF(NSJ.GT.0.AND.TOL.LT.0.01.AND.ABS(ERROR).GT.TOL)\n"
    "     1 NTOLZL=NTOLZL+1\n"
    "      IF(NSJ.EQ.0.OR.ABS(ERROR).GT.TOL) GO TO 9951\n"
    "      IF(XEMAX.GT.XWORST) XWTOL=TOL\n"
    "      IF(XEMAX.GT.XWORST) XWERR=ERROR\n"
    "      IF(XEMAX.GT.XWORST) XWORST=XEMAX\n"
    " 9951 CONTINUE\n"
    "      NITTOT=NITTOT+IT\n"
    "      DO 952 J=1,NJ\n"
    "      IF(JCHECK(J).NE.IND(2)) GO TO 952\n"
    "      IF((Y(J)+Z(J)).GE.GRELEV(J)) GO TO 952\n"
    "      DRESID=DRESID+DBLE(SUMQS(J))*DBLE(DELT)\n"
    "      IF(Y(J).GE.0.96*(ZCROWN(J)-Z(J))) GO TO 952\n"
    "      DFLRES=DFLRES+DBLE(SUMQS(J))*DBLE(DELT)\n"
    "      NFLRES=NFLRES+1\n"
    "  952 CONTINUE\n"
    "      IF(IT.LE.0) GO TO 954\n"
    "      DO 953 N=1,NTL\n"
    "      DQ=0.5*(Q(N)-QSAV(N))*DELT\n"
    "      NL=NJUNC(N,1)\n"
    "      NH=NJUNC(N,2)\n"
    "      IF(JCHECK(NL).EQ.IND(1).AND.JSKIP(NL).LE.0) DFREE=DFREE-DBLE(DQ)\n"
    "      IF(NH.EQ.0) GO TO 953\n"
    "      IF(JCHECK(NH).EQ.IND(1).AND.JSKIP(NH).LE.0) DFREE=DFREE+DBLE(DQ)\n"
    "  953 CONTINUE\n"
    "  954 CONTINUE\n"
    "      NSTAR=0\n"
    "      DO 9567 J=1,NJ\n"
    " 9567 IF(JCHECK(J).EQ.IND(2)) NSTAR=NSTAR+1\n"
    "      IF(NSTAR.EQ.0) GO TO 9569\n"
    "      DVMIX=0.D0\n"
    "      DVNEW=0.D0\n"
    "      DO 9568 N=1,NTC\n"
    "      NL=NJUNC(N,1)\n"
    "      NH=NJUNC(N,2)\n"
    "      XH1=Y(NL)+Z(NL)\n"
    "      XH2=Y(NH)+Z(NH)\n"
    "      IF(JCHECK(NL).EQ.IND(2)) XH1=YSAV(NL)+Z(NL)\n"
    "      IF(JCHECK(NH).EQ.IND(2)) XH2=YSAV(NH)+Z(NH)\n"
    "      CALL HEAD(N,NL,NH,XH1,XH2,Q(N),XA,XV,XR,XA1,XA2,XR1,TIME,ICYC)\n"
    "      DVMIX=DVMIX+DBLE(XA)*DBLE(LEN(N))\n"
    "      XH1=Y(NL)+Z(NL)\n"
    "      XH2=Y(NH)+Z(NH)\n"
    "      CALL HEAD(N,NL,NH,XH1,XH2,Q(N),XA,XV,XR,XA1,XA2,XR1,TIME,ICYC)\n"
    "      DVNEW=DVNEW+DBLE(XA)*DBLE(LEN(N))\n"
    " 9568 CONTINUE\n"
    "      DUNP=DUNP+(DVNEW-DVMIX)\n"
    "      IF(DVNEW.GT.DVMIX) DUNPUP=DUNPUP+(DVNEW-DVMIX)\n"
    " 9569 CONTINUE\n"
    "      DNET=0.D0\n"
    "      LSUR=0\n"
    "      DO 9565 J=1,NJ\n"
    "      IF(JCHECK(J).EQ.IND(2)) LSUR=LSUR+1\n"
    "      IF(Y(J).EQ.GRELEV(J)-Z(J)) DNET=DNET-DBLE(SUMQS(J))*DBLE(DELT)\n"
    " 9565 DNET=DNET+DBLE(QIN(J))*DBLE(DELT)\n"
    "      N1=NTC+1\n"
    "      DO 9566 N=N1,NTL\n"
    "      IF(NJUNC(N,2).NE.0) GO TO 9566\n"
    "      DNET=DNET-0.5D0*(DBLE(Q(N))+DBLE(QO(N)))*DBLE(DELT)\n"
    " 9566 CONTINUE\n"
    "      DO 950 J=1,NJ\n")
# the flows of the first pass, kept when the first iteration starts
rep("  561 IT=IT+1\n",
    "  561 IT=IT+1\n"
    "      IF(IT.NE.1) GO TO 9561\n"
    "      DO 9560 N=1,NTL\n"
    " 9560 QSAV(N)=Q(N)\n"
    " 9561 CONTINUE\n")
rep("      QOU(J)=QOU(J)+Q(N)*DELT\n",
    "      QOU(J)=QOU(J)+Q(N)*DELT\n"
    "      DDIFF=DDIFF+0.5D0*(DBLE(QO(N))-DBLE(Q(N)))*DBLE(DELT)\n"
    "      IF(ICYC.EQ.1) XQ0=XQ0+QO(N)\n")
rep("      CALL OUTPUT\n",
    "      XQN=0.\n"
    "      N1=NTC+1\n"
    "      DO 9601 N=N1,NTL\n"
    "      IF(NJUNC(N,2).EQ.0) XQN=XQN+Q(N)\n"
    " 9601 CONTINUE\n"
    "      WRITE(N6,*) 'LEAN ICYC NTCYC NPTOT',ICYC,NTCYC,NPTOT\n"
    "      WRITE(N6,*) 'LEAN CLAMP',DCLAMP,NCLAMP\n"
    "      WRITE(N6,*) 'LEAN FLOOR',NFLOOR\n"
    "      WRITE(N6,*) 'LEAN SURSTEPS BLIND',NSURST,NBLIND,NLIMIT\n"
    "      WRITE(N6,*) 'LEAN WORST',XWORST,XWERR,XWTOL\n"
    "      WRITE(N6,*) 'LEAN ITER',NITTOT\n"
    "      WRITE(N6,*) 'LEAN BOOK',DDIFF,0.5*DELT*(XQ0-XQN)\n"
    "      WRITE(N6,*) 'LEAN RESID',DRESID,DFLRES,NFLRES\n"
    "      WRITE(N6,*) 'LEAN FREE',DFREE\n"
    "      WRITE(N6,*) 'LEAN VOLERR',DDFRE,DDSUR,NDFRE,NDSUR\n"
    "      WRITE(N6,*) 'LEAN VOL0 VOLEND',DVOL0,DVOL\n"
    "      WRITE(N6,*) 'LEAN PUMPIT',NPIT,XPIN\n"
    "      WRITE(N6,*) 'LEAN WEIR',NWSUB,NW95\n"
    "      WRITE(N6,*) 'LEAN REVERSAL',NREV,XREVMX,DREV\n"
    "      WRITE(N6,*) 'LEAN TOLZERO',NTOLZ,NTOLZL\n"
    "      WRITE(N6,*) 'LEAN SURVOL',DUNP,DUNPUP\n"
    "      WRITE(N6,*) 'LEAN SUMQIN',SUMQIN\n"
    "      IF(NPUMP.GT.0) WRITE(N6,*) 'LEAN VWELL',(VWELL(I),I=1,NPUMP)\n"
    "      CALL OUTPUT\n")
open(p, 'w').write(s)
print('instrumented', p)
# BOUND: two counters, shared with TRANSX through COMMON/LEANC/
p = os.path.join(out, 'bound.f'); s = open(p).read()
rep("      COMMON/BND/ NFREE,JFREE(25),NTIDE,JTIDE(25),NGATE,JGATE(25)\n",
    "      COMMON/BND/ NFREE,JFREE(25),NTIDE,JTIDE(25),NGATE,JGATE(25)\n"
    "      COMMON/LEANC/NPIT,XPIN,NW95,NWSUB\n")
rep("  715 IF(QINJ.LT.0.) QINJ=0.\n",
    "  715 IF(QINJ.LT.0.) QINJ=0.\n"
    "      IF(IT.GT.0) NPIT=NPIT+1\n"
    "      IF(IT.GT.0) XPIN=XPIN+QINJ*DELT2\n")
rep("  420 RATIO=(Y2-YCREST(I))/(Y1-YCREST(I))\n",
    "  420 RATIO=(Y2-YCREST(I))/(Y1-YCREST(I))\n"
    "      IF(RATIO.GT.0.) NWSUB=NWSUB+1\n"
    "      IF(RATIO.GT.0.95) NW95=NW95+1\n")
open(p, 'w').write(s)
print('instrumented', p)
