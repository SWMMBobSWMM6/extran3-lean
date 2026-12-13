C     harness_bound.f - call BOUND of the 1981 listing directly.
C     1. a transverse weir with the same depth on both sides
C     2. an off-line pump: half step, full step, then three surcharge iterations
      PROGRAM HBOUND
      INCLUDE 'commons.inc'
      DIMENSION YD(187),YDT(187),QQ(187)
      N6=6
      NTIDE=1
      NSTORE=0
      NORIF=0
      NPUMP=0
      NFREE=0
      NGATE=0
      ICYC=2
      DELT=20.
      DELT2=10.
C---- weir: link 1 from junction 1 to junction 2, crest 2 ft, top 10 ft,
C     length 3 ft, coefficient 3.0
      NWEIR=1
      LWEIR(1)=1
      KWEIR(1)=1
      YCREST(1)=2.
      YTOP(1)=10.
      WLEN(1)=3.
      COEF(1)=3.
      COEFS(1)=0.
      NJUNC(1,1)=1
      NJUNC(1,2)=2
      DO 10 K=1,7
      YD(1)=5.
      YD(2)=5.
      IF(K.EQ.2) YD(2)=5.001
      IF(K.EQ.3) YD(2)=4.999
      IF(K.EQ.4) YD(2)=4.0
      IF(K.EQ.5) YD(2)=2.9
      IF(K.EQ.6) YD(2)=1.0
      IF(K.EQ.7) YD(2)=5.5
      QQ(1)=0.
      CALL BOUND(YD,YDT,QQ,0.,DELT2,0)
      WRITE(6,100) YD(1),YD(2),QQ(1)
  100 FORMAT(' WEIR  Y1=',F7.3,'  Y2=',F7.3,'  Q=',F10.5)
   10 CONTINUE
C---- off-line pump: conduit 1 from junction 1 into wet well 2, pump link 2
      NWEIR=0
      NPUMP=1
      LPUMP(1)=2
      IPTYP(1)=1
      NJUNC(1,1)=1
      NJUNC(1,2)=2
      NJUNC(2,1)=2
      NJUNC(2,2)=3
      NCHAN(2,1)=1
      NKLASS(1)=1
      DEEP(1)=4.
      WIDE(1)=4.
      AFULL(1)=12.566
      RFULL(1)=1.
      LEN(1)=1000.
      ROUGH(1)=32.2*0.013**2/2.208
      ZP(1,1)=1.
      ZP(1,2)=0.
      PRATE(1,1)=2.
      PRATE(1,2)=5.
      PRATE(1,3)=9.
      VRATE(1,1)=1000.
      VRATE(1,2)=2000.
      VRATE(1,3)=3000.
      Z(1)=0.
      ZCROWN(1)=4.
      Z(2)=-100.
      ZCROWN(2)=4.
      DO 30 M=1,2
      VWELL(1)=100.
C     M=1: junction 1 surcharged (5 ft over a 4 ft crown); M=2: not
      Y(1)=5.
      IF(M.EQ.2) Y(1)=1.
      Y(2)=0.
      WRITE(6,*) 'PUMP  Y(JUP)=',Y(1),'  VWELL at start', VWELL(1)
      DO 20 IT=0,3
      NREP=1
      IF(IT.EQ.0) NREP=2
      DO 20 K=1,NREP
      QQ(1)=12.
      CALL BOUND(YD,YDT,QQ,0.,DELT2,IT)
      WRITE(6,200) IT,VWELL(1),QQ(2)
  200 FORMAT(' PUMP  IT=',I2,'  VWELL=',F9.2,'  QPUMP=',F7.2)
   20 CONTINUE
   30 CONTINUE
      END
