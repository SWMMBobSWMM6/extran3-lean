C     harness_hydrad.f - call HYDRAD of the listing at the depths Lean evaluates.
      PROGRAM HHYD
      COMMON/PIPE/LEN(187),NJUNC(187,2),AFULL(187),AT(187),
     1 Q(187),V(187),VT(187),DEEP(187),A(187),WIDE(187),RFULL(187),
     2 NKLASS(187),ZP(187,2),QT(187),QO(187),H(187,2),NCOND(187),
     3 ROUGH(187)
      COMMON/TRAP/STHETA(200),SPHI(200)
      REAL LEN
      DIMENSION D(12)
      DATA D/0.,0.5,1.0,2.0,3.0,3.84,3.9,4.0,4.01,5.0,0.,0./
C---- 1: circular, 4 ft
      NKLASS(1)=1
      DEEP(1)=4.
      WIDE(1)=4.
      AFULL(1)=12.566
      RFULL(1)=1.
C---- 2: rectangular, 4 ft wide by 3 ft deep
      NKLASS(2)=2
      DEEP(2)=3.
      WIDE(2)=4.
      AFULL(2)=12.
      RFULL(2)=12./14.
C---- 3: trapezoid, bottom 9 ft, side slopes 3 and 3, 9 ft deep
      NKLASS(3)=6
      DEEP(3)=9.
      WIDE(3)=9.
      STHETA(3)=3.
      SPHI(3)=3.
C---- 4: egg, 4 ft
      NKLASS(4)=4
      DEEP(4)=4.
      WIDE(4)=4.
      AFULL(4)=10.
      RFULL(4)=1.
      DO 20 N=1,4
      DO 10 I=1,10
      DD=D(I)
      CALL HYDRAD(N,NKLASS(N),DD,HR,AR,WD)
      WRITE(6,100) N,D(I),AR,WD,HR
  100 FORMAT(' HYD ',I2,F8.3,3F12.5)
   10 CONTINUE
   20 CONTINUE
      END
