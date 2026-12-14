# extran3-lean

Lean 4 proofs about EXTRAN III, the Extended Transport block of SWMM Version III
(Camp Dresser & McKee, 1981), with the compiled program run beside them and EPA SWMM 5.2.4 as an outside reference.
Stages 1 to 9, v0.9.0, 14 December 2026.

The Fortran is the listing printed in the 1981 user's manual, as transcribed in the
EXTRAN III reconstruction project (`port/` of `extran3-1981.zip`). Each Lean file quotes the
listing lines it transcribes, with their routine and line number.

## What is here

| File | Listing | Theorems |
|---|---|---|
| `Extran3/Basic.lean` | AMAX1, AMIN1, ABS, SIGN over exact rationals; division lemmas | 13 |
| `Extran3/RunLength.lean` | TRANSX 105-108: steps a run takes | 5 |
| `Extran3/Tables.lean` | BLOCK DATA: ANORM, HRNORM, TWNORM (390 values) | 15 |
| `Extran3/Hydrad.lean` | HYDRAD: table lookup, rectangle, trapezoid | 21 |
| `Extran3/Depthx.lean` | DEPTHX: critical and normal depth search | 7 |
| `Extran3/Head.lean` | HEAD: surface-area shares, FASNH, line 86 | 4 |
| `Extran3/HeadCase.lean` | HEAD 28-52, 93-105: which end gets a critical section; a dry pipe's surface area (stage 4) | 11 |
| `Extran3/Momentum.lean` | TRANSX 144-162, 256-258: the flow update, the reversal rule | 14 |
| `Extran3/Reversal.lean` | forms of the reversal rule, with SWMM 5's dwflow.c 263-267 (stage 4) | 7 |
| `Extran3/Iteration.lean` | TRANSX 324-344: the surcharge pass, in a two-junction model, without and with storage (stages 5, 6) | 5 |
| `Extran3/Junction.lean` | TRANSX 129-181, 314-316, 355-364: continuity | 11 |
| `Extran3/Surcharge.lean` | TRANSX 208-225, 307-340: surcharged heads, ERROR, TOL | 20 |
| `Extran3/Bound.lean` | BOUND 128-154, 175-235: submerged weir, pumps | 21 |
| `Extran3/Output.lean` | TRANSX 459, 473; OUTPUT 62: the continuity check | 6 |
| `Extran3/Arrays.lean` | INDATA 131, 391: internal link numbers | 4 |
| `Extran3/Inflow.lean` | INFLOW 96-141: inflow from the hydrograph cards (stage 2) | 5 |
| `Extran3/Orifice.lean` | INDATA 392-398, 739: an orifice made into a pipe (stage 2) | 4 |

173 theorems and 49 worked examples. Core Lean 4.24.0, no Mathlib, no `sorry`, no
`native_decide`. `lake env lean Axioms.lean` prints the axioms of the 166 public theorems:
propext, Classical.choice and Quot.sound only.

## Build

```sh
lake build
lake env lean Axioms.lean
lake env lean Check.lean > engine/lean_values.txt      # worked values for the engine comparison
```

## The engine side

`engine/` and `tools/` hold what ties the Lean to the compiled program. `PORT` is `port/` of
`extran3-1981.zip`; `FL` is `-std=legacy -ffixed-line-length-72 -fno-automatic -finit-local-zero -O0 -w`
(the reconstruction project's own flags), gfortran 13.3.0.

| File | What it does |
|---|---|
| `tools/tables.py` | reads the three tables from `PORT/blkdat.f`; checks `Tables.lean` holds exactly those 390 numbers |
| `engine/harness_hydrad.f` | calls HYDRAD at the depths `Check.lean` evaluates |
| `engine/harness_bound.f`, `commons.inc` | calls BOUND for a weir at seven level pairs and an off-line pump through five passes |
| `engine/compare.py` | Lean values beside harness output: 51 values, 0 differ, largest relative difference 5e-6; circular table against the exact circle |
| `tools/instrument.py` | copies a port and adds counters to TRANSX and BOUND (lines beginning ` LEAN` in the report); changes no result |
| `engine/well_iter.patch.py` | trial patch for finding X3-2 |
| `engine/translate4.js` | writes the 164 SWMM 4 EXTRAN decks as 1981 cards with the workbench's translator |
| `engine/sweep.sh` | runs every deck through the plain, patched and instrumented engines |
| `engine/sweep7.tsv`, `sweep4.tsv` | stage 1 results for the 7 manual examples and the 164 SWMM 4 decks |
| `engine/no_reversal.patch.py` | trial engine without TRANSX 258 and 288 (finding X3-10); a trial, not a release |
| `engine/peaks.py`, `sweep2.py`, `sweep2_7.tsv`, `sweep2_4.tsv` | stage 2: every deck with and without the reversal rule, and the stage 2 counters |
| `engine/decks/` | three decks written for this work: two tanks joined by a weir (X3-1), with their reports from both engines |
| `engine/exam57_hand.py` | hand estimate of EXAM57's steady depth |
| `engine/swmm524_realpath.patch` | the one change EPA SWMM 5.2.4 (tag v5.2.4) needs to build and run under gcc 13 with a relative file name |
| `engine/deck2inp.js` | writes each deck as a SWMM 5 model with the workbench's writer |
| `engine/sweep3.py`, `sweep3_7.tsv`, `sweep3_4.tsv` | stage 3: SWMM 5.2.4 and four EXTRAN III engines on every deck, peak depth junction by junction |
| `engine/fix_variants.py` | stage 4: one engine per fix, from the workbench's own patches |
| `engine/reversal_variants.py` | stage 4: 16 engines, four forms of the reversal rule at each of its two places |
| `engine/score.py`, `sweep3lib.py` | one engine over the decks against the SWMM 5 reports of `sweep3.py` |
| `engine/stage4_fixes.tsv`, `stage4_rule.tsv`, `stage4_surtol.tsv`, `exam59_surtol.tsv`, `leftover_classes.json` | stage 4 results |
| `engine/trace.patch.py`, `stage5_trace.tsv` | stage 5: every pass of the surcharge iteration in chosen cycles; changes no result |
| `engine/exam59_passes.py`, `stage5_exam59.tsv`, `exam59_steady.py` | stage 5: EXAM59 against the pass limit in both programs; its steady depths by hand |
| `engine/trials_sweep.py`, `stage5_swmm_trials.tsv`, `stage5_itmax.tsv` | stage 5: 164 SWMM 5 models at MAX_TRIALS 8, 30, 100; 164 decks at ITMAX 8, 30, 100 |
| `engine/storage.patch.py`, `exam59_grid.py`, `stage6_storage.tsv`, `stage6_exam59_grid.tsv` | stage 6: trial engine with manhole storage at surcharged junctions; EXAM59 over DELT and ITMAX; the 164 decks |
| `engine/swmm524_storage.patch`, `swmm_grid.py`, `stage7_swmm_storage_trials.tsv`, `stage7_exam59_swmm_grid.tsv` | stage 7: the same storage term in SWMM 5.2.4's dynwave.c (trial build); EXAM59 over ROUTING_STEP and MAX_TRIALS; the 164 models |
| `engine/swmm524_manhole.patch`, `stage8_swmm_volume_trials.tsv`, `stage8_cross.tsv` | stage 8: storage plus the manhole water counted in SWMM 5's node volumes (includes the stage 7 change); 164 models; the two programs compared |
| `engine/corpus_run.py`, `corpus_summary.py`, `corpus_classify.py`, `area_sweep.py`; `stage9_corpus.tsv`, `stage9_corpus_summary.json`, `stage9_corpus_moved.tsv`, `stage9_area.tsv`, `stage9_quality.tsv` | stage 9: released and patched SWMM 5.2.4 over the 1729 corpus; manhole area; water quality |
| `engine/edge.patch.py` | a counter tried for X3-19; its Example 6 figure is not credible and it is not relied on |
| `engine/summarize.py`, `summary.json` | the numbers the document quotes, from the tables |
| `doc/figs.py`, `doc/build_docx.js` | figures and the findings document |

## Findings

See `EXTRAN III Lean Findings.docx` and `extran3-lean.md`. In short:

- **X3-10 (High).** The two lines meant to stop a flow reversing in one step (TRANSX 258, 288) replace a flow of any size by 0.001 cfs. In the SWMM 4 deck EXAM57 they act 406 times, on flows of up to 1,174 cfs, and the depth at the head of the system reaches 43.48 ft where a hand estimate gives 6.1 to 8.9 ft; without them it reaches 9.22 ft, and EPA SWMM 5.2.4 gives 6.75 ft. With the ten known bugs fixed, taking the two lines out moves 32 of the 164 SWMM 4 decks toward SWMM 5 and 10 away (largest move away 2.35 ft).
- **X3-19 (High).** The surcharge iteration moves each surcharged junction by its own imbalance alone (TRANSX 330). When a run of surcharged junctions is short of outlet, all their heads rise together, the imbalance hardly falls, and the step ends wherever the pass limit ends it. EXAM59 at junction 10001, bugs fixed, SURTOL 0.05: ITMAX 8 gives 52.14 ft (the steady depth by hand is 52.13), 30 gives 67.62, 100 gives 98.05. EPA SWMM 5.2.4 uses the same algorithm (dynwave.c 719-735) and does the same: MAX_TRIALS 8 gives 52.44 ft, 30 gives 70.20, 100 gives 100.77; at a 0.5-s step, 125.24 at 8 trials. Over 164 SWMM 5 models, going from 8 to 100 trials moves some node's peak depth a foot or more in 39 (31 up). A shorter step makes it worse in both programs (EXTRAN III, 1 pass: 52.14 / 55.12 / 84.86 ft at DELT 2.5 / 1.25 / 0.625 s). A trial engine giving each surcharged junction a 12.566-ft2 manhole (`engine/storage.patch.py`) gives 52.03 to 52.14 ft at every DELT and ITMAX tried, cuts the decks whose peaks move a foot or more between ITMAX 8 and 100 from 28 to 6, and moves 39 decks closer to SWMM 5 and 15 further (mean largest difference 3.56 to 2.37 ft). The same change in SWMM 5.2.4 (`engine/swmm524_storage.patch`) gives EXAM59 52.11 to 52.13 ft at every ROUTING_STEP from 2.5 to 0.5 s and MAX_TRIALS from 8 to 100, and cuts the models whose peaks move a foot or more between 8 and 100 trials from 39 to 11; but SWMM 5's continuity line gets worse in 42 of 164 models (5 better), because SWMM 5 gives a junction no volume, so the manhole water was not counted. `engine/swmm524_manhole.patch` counts it: continuity errors over 1 % fall to 44 models (49 as released), over 5 % to 5 (6), mean size 2.16 % (2.25), with the peaks unchanged from storage alone. With storage in both programs, EXTRAN III and SWMM 5 differ by a mean largest peak depth of 1.36 ft over 164 decks (3.56 ft without), 132 decks within a foot at every junction (103). Over 3,125 models of the 1729 corpus (all 3,018 up to 60 KB, 107 of 936 larger): none that runs as released fails patched; 427 change a peak by 0.1 ft or more, 318 by a foot (292 lower, 26 higher); continuity better in 121, worse in 79. Pressure networks built with 1,000-ft junctions fill far more slowly patched, so a release would need the manhole as its own option, not MIN_SURFAREA.
- **X3-3 (Medium).** The surcharge test sums imbalances with their signs, and a junction that drops out of surcharge during the iteration is skipped (TRANSX 308-344). Example 6, cycle 566: the test passes at 0.000 cfs with one junction out by 98.65 cfs.
- **X3-4 (Medium).** In the manual's seven examples the water the report says was made appears mainly in the steps with a surcharged junction. Half to three quarters of it is conduit volume moved by surcharged heads, which no junction equation pays for; the remaining quarter to a third is open.
- **X3-1 (Low).** A submerged weir's factor is 0.1, not 0, at equal levels (BOUND 134): 4.677 cfs with no head across the weir in the compiled BOUND. In a whole model the reversal rule holds the weir at 0.001 cfs and hides this; without the rule the weir carries +5 and -5 cfs in turn.
- **X3-2 (Low).** The off-line pump's wet well is stepped again on every surcharge iteration (BOUND 175-182): 600 ft3 where 300 is right. No deck in hand changes: 171 decks are byte-identical under the trial patch.
- **X3-17 (Low).** The surcharge tolerance has no floor: it is zero where the surcharged junctions' conduits carry no flow, and 99 % of the steps that stop at the 30-iteration limit in the 164 decks are of that kind.
- X3-5 to X3-16, X3-18 and X3-20: see the document.

The Lean also confirms eight of the ten defects the EXTRAN III Workbench fixes.

## Against EPA SWMM 5.2.4 (stage 3)

SWMM 5.2.4 (tag v5.2.4, gcc 13.3.0 -O2, one changed line) ran the workbench's SWMM 5 model of
all 171 decks with no error. Largest depth at each numbered junction, 1,372 junctions in the
164 SWMM 4 decks, each deck scored by the junction that differs most:

| | As printed | Bugs fixed | As printed, no rule | Bugs fixed, no rule |
|---|---|---|---|---|
| Mean of the largest difference, ft | 8.78 | 3.56 | 7.80 | 2.72 |
| Decks within 1 ft at every junction | 91 | 103 | 92 | 105 |
| Decks with a junction over 5 ft out | 33 | 29 | 25 | 21 |

- The ten fixes: 20 decks closer to SWMM 5, 144 the same, none further.
- Reversal rule out, bugs fixed: 32 closer, 122 the same, 10 further (largest 2.35 ft, STEEP_example1_2).
- Reversal rule out, as printed: 34 closer, 117 the same, 13 further (EXAM68 by 22 ft).
- Seven manual examples: the fixes bring 4 closer; the rule changes none.
- Correction to v0.2.0: EXAM68 was given as the case against taking the rule out (7.06 ft with
  it, 60 ft without). SWMM 5 gives 22.42 ft; the bugs-fixed build gives 22.26 ft with the rule
  or without it. EXAM68 shows the listing's other defects, not a need for the rule.

## Stage 4: what the reference settles

- Each fix by itself against SWMM 5 (164 decks): the closed-rectangle cap (HYDRAD 45) moves 4 decks and the mean largest difference from 8.78 to 4.05 ft; ITMAX from its card (TRANSX 340) moves 5 (to 6.49 ft); the trapezoid radius (DEPTHX 95) moves 12, none by more than 1.54 ft; HEAD 86 moves 1; the rectangle radius (DEPTHX 56) alone moves EXAM68 20 ft the wrong way; the other five move no peak depth.
- Seven forms of the conduit reversal line on the bugs-fixed build, mean largest difference: as listed 3.56 ft; removed 2.72; only if the new flow is smaller 2.83; halve 2.99; average 3.15; test against the start of the step 3.42; SWMM 5's own form (dwflow.c 263-267) 3.62. Removal is the best of them. The line for other links (TRANSX 288) changes one deck.
- Largest leftover differences: EXAM10, EXAM17, EXAM33 are dead-end junctions that SWMM 5 fills to their ground while EXTRAN III gives them the level of the storage junction beside them; EXAM6's junction 82310 is an off-line pump's wet well (not comparable); SWMM4_EXAM59 is SURTOL (X3-19).

```sh
# in the src/ directory of USEPA/Stormwater-Management-Model at tag v5.2.4
patch -p0 < engine/swmm524_realpath.patch
gcc -O2 -w -Isolver -Isolver/include -o BIN/swmm5 solver/*.c run/*.c -lm
node engine/deck2inp.js APP/src DECKS INPS
python3 -I engine/sweep3.py DECKS INPS BIN OUT > engine/sweep3_4.tsv
```

## What this does not show

- Nothing formal ties the Lean to the Fortran. The link is reading and running.
- Exact rationals, not single precision. SQRT, EXP and fractional powers are parameters.
- Not covered yet: sump orifices, side-flow weirs, the Armco gate, surcharged weirs, tide, outfalls, INFLOW's interface-file path, INDATA's card reading, coupled surcharged junctions.
- No whole-model run shows X3-2 changing a result.
- SWMM 5 is a different program run on the workbench's translation of each deck. A difference from it is not by itself an error in either. Only the largest depth at each junction was compared, not flows, timing or volumes. SWMM 5's own routing continuity error is over 1 % in 49 of the 164 models (on the other 115 the counts are 16 closer, 6 further for the rule; 16 closer, none further for the fixes).
- In 103 of the 164 decks the largest difference from SWMM 5 is the same in all four engines. Only the largest few were traced (stage 4).
- X3-19: the Lean model is linear and has no inertia; the overshoot is measured. Whether a fully converged step would give the right peak is not settled. X3-20 has no engine run.
- Stage 3 scored EXTRAN III against SWMM 5 at its default 8 trials; part of the agreement found is two programs stopping their iterations at similar places (X3-19).
- The engine without the reversal rule is a trial: 10 decks move away from SWMM 5 without it, and no replacement rule is offered.

## Licence

MIT, see `LICENSE`. It covers the Lean, the scripts, the harnesses and the documents of this
project. EXTRAN III itself (the 1981 listing, in `engine/blkdat.f` and quoted in the Lean files)
was written for the U.S. EPA by Camp Dresser & McKee. `engine/swmm524_realpath.patch` is a
change to EPA SWMM 5.2.4, which is in the public domain.

## AI use

Done with Claude, Anthropic's AI model, in a Claude session on 13 December 2026, at the
direction of Robert (Bob) Dickinson. Claude read the listing, chose what to transcribe, wrote
the Lean definitions and every proof, the Fortran harnesses, the counters, the two trial
engines, the three test decks, the scripts and this text, ran the engine, built EPA SWMM
5.2.4 with one changed line and ran it on the 171 decks, and built and ran the stage 4 engines. The checks are mechanical: the Lean kernel,
the harness comparison, byte comparison of reports, and SWMM 5 depths read from its reports by script. Whether each Lean function says what
the Fortran lines say rests on reading the two side by side. Bob is responsible for what is
published.
