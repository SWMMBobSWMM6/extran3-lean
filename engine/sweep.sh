#!/bin/sh
# sweep.sh DECKS BIN OUT - run every deck through the as-printed engine, the same engine with
# the wet-well trial patch, and the instrumented engine; one TSV line per deck.
DECKS=$1; BIN=$2; OUT=$3; mkdir -p "$OUT"
printf 'deck\tfinished\tcont_pct\tpatch_same\titer\tsursteps\tblind\tlimit\tworst\tworst_err\tworst_tol\tfloor\tclampft3\tnclamp\tresid\tresid_floor\tvol_free\tvol_sur\tpumpit\tpumpin\tweir_sub\tweir95\tsumqin\ticyc\tntcyc\n'
for d in "$DECKS"/*.dat; do
  n=$(basename "$d" .dat)
  timeout 120 "$BIN/extran3" "$d" "$OUT/$n.p" >/dev/null 2>&1
  timeout 120 "$BIN/x3pw_port" "$d" "$OUT/$n.w" >/dev/null 2>&1
  timeout 120 "$BIN/x3i_port" "$d" "$OUT/$n.i" >/dev/null 2>&1
  fin=0; grep -aq 'ERROR IN CONTINUITY' "$OUT/$n.p" && fin=1
  cont=$(grep -a 'ERROR IN CONTINUITY' "$OUT/$n.p" | sed 's/.*= *//' | tr -d ' ')
  same=0; cmp -s "$OUT/$n.p" "$OUT/$n.w" && same=1
  g() { grep -a "LEAN $1" "$OUT/$n.i" | head -1 | sed "s/.*LEAN $1//" | tr -s ' ' | sed 's/^ //'; }
  set -- $(g ITER); it=$1
  set -- $(g 'SURSTEPS BLIND'); ss=$1; bl=$2; lm=$3
  set -- $(g WORST); w1=$1; w2=$2; w3=$3
  set -- $(g FLOOR); fl=$1
  set -- $(g CLAMP); c1=$1; c2=$2
  set -- $(g RESID); r1=$1; r2=$2
  set -- $(g VOLERR); v1=$1; v2=$2
  set -- $(g PUMPIT); p1=$1; p2=$2
  set -- $(g WEIR); x1=$1; x2=$2
  set -- $(g SUMQIN); sq=$1
  set -- $(g 'ICYC NTCYC NPTOT'); ic=$1; nt=$2
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$n" "$fin" "$cont" "$same" "$it" "$ss" "$bl" "$lm" "$w1" "$w2" "$w3" "$fl" "$c1" "$c2" "$r1" "$r2" "$v1" "$v2" "$p1" "$p2" "$x1" "$x2" "$sq" "$ic" "$nt"
done
