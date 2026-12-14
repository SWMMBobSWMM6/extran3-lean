---
name: extran3-lean
version: 0.9.1
date: 2026-12-14
author: Robert Dickinson
subject: EXTRAN III (SWMM Version III Extended Transport block), CDM listing dated 20-MAY-81
source: port/ of extran3-1981.zip (the listing of manual pp. 167-228, transcribed from OCR); port_fixed/ for the bugs-fixed build
lean: 4.24.0, core only (no Mathlib); 173 theorems, 49 examples, 17 files; no sorry, no native_decide; axioms propext, Classical.choice, Quot.sound
engine: gfortran 13.3.0, -std=legacy -ffixed-line-length-72 -fno-automatic -finit-local-zero -O0
reference: EPA SWMM 5.2.4, USEPA/Stormwater-Management-Model tag v5.2.4 (commit 7952ca83), gcc 13.3.0 -O2, with engine/swmm524_realpath.patch (public domain)
units: US customary, as the listing (ft, cfs, ft3, g = 32.2)
links: {repo: "https://github.com/SWMMBobSWMM6/extran3-lean", document: "EXTRAN III Lean Findings.docx", archive: extran3-lean.zip}
license: MIT
ai_use: written with Claude (Anthropic) at Robert Dickinson's direction; see AI use
---

# extran3-lean: Lean 4 proofs about the 1981 EXTRAN III listing, with engine runs

## What it does

Transcribes routines of EXTRAN III into Lean 4 functions over exact rationals, proves what
they do for every input, and runs the compiled Fortran on the same inputs. Output: 173
theorems, 20 findings graded High, Medium, Low or Info, two trial engines, three test decks,
sweep tables for 171 decks, and a comparison of four EXTRAN III engines with EPA SWMM 5.2.4
on the same 171 decks.

## Method

1. Quote the listing lines (routine and line number) above each Lean definition.
2. State and prove theorems; where the code is wrong, prove a counterexample.
3. Call the compiled routine directly (HYDRAD, BOUND) and compare with Lean worked values.
4. Run the whole engine with counters added to TRANSX and BOUND that change no result.
5. Run EPA SWMM 5.2.4 on the workbench's SWMM 5 model of each deck and compare the largest
   depth at every numbered junction (stage 3).

Not modelled: single precision, SQRT, EXP, fractional powers (taken as parameters with the
properties a theorem needs).

## Theorems that the code is right

| Statement | Listing | Theorem |
|---|---|---|
| Q = QNEW/(1+k); Q = QNEW - kQ (friction at the new flow); abs Q <= abs QNEW | TRANSX 149-150 | `flowUpd_eq`, `flowUpd_implicit`, `flowUpd_abs_le` |
| DQDH is exactly dQ/dH upstream and -dQ/dH downstream | TRANSX 144-162 | `dqdh_upstream`, `dqdh_downstream` |
| The head correction is a Newton step; CORR leaves the fraction 1-CORR | TRANSX 330 | `full_step_zeroes`, `corr_leaves` |
| Sum of SUMQ over junctions = inflow - outfall flow, any network | TRANSX 131-181 | `sumq_total` |
| One free-surface step: sum AS x dY = DELT (inflow - outfall flow) | TRANSX 314 | `free_step_conserves` |
| Area columns strictly increasing; circular width symmetric; area symmetric to 1e-4 | BLKDAT | `anorm_strict`, `twnorm_circ_symmetric`, `anorm_circ_symmetric` |
| Table area never falls with depth; 0 <= area <= AFULL | HYDRAD 28-35 | `tabArea_mono`, `tabArea_bounds` |
| Depth search never divides by zero; 0 < DELTA <= 1 | DEPTHX 36-46 | `search_delta` |
| Submergence factor continuous and non-increasing | BOUND 130-142 | `submerge_joints`, `submerge_antitone` |
| One wet-well pass conserves; 0 <= VWELL <= VRATE3 | BOUND 178-214 | `well_conserves`, `well_bounds` |
| steps run >= NTCYC; < NTCYC + MP; = NTCYC iff MP divides NTCYC; passes <= 100 | TRANSX 105-108 | `stepsRun_ge`, `stepsRun_lt`, `stepsRun_eq_iff`, `passes_le_100` |
| TOL is the plain mean of QAVE | TRANSX 224 | `tol_is_mean` |
| Internal link number 90000+N fits I5 iff N <= 9999 | INDATA 391 | `internal_fits` |
| Each step's inflow is QINST plus the exact mean of the hydrograph; volumes add up over any run of steps | INFLOW 96-141 | `step_inflow_is_mean`, `step_inflow_across_card`, `run_volume_exact` |
| Steady full-pipe flow from the update: V^2 (ROUGH LEN) = g dH R^(4/3) | TRANSX 144-150 | `steady_flow` |
| Orifice pipe: wave takes two steps to cross; length at least 200 ft | INDATA 396-397 | `orifice_pipe_courant`, `orifice_pipe_min_length` |
| A pipe with no invert offsets never gets a critical section; a critical section needs a drop | HEAD 28-52 | `no_offset_never_critical`, `critDown_needs_drop`, `critUp_needs_drop` |
| Without storage a converged step puts the heads at the steady answer for the step's inflow; with storage sigma = AMIN/DELT a converged step raises the heads by at most I/sigma | TRANSX 348 (trial) | `no_storage_converged_is_steady`, `storage_bounds_step` |
| ERROR of a surcharged run depends on its outlet flow alone; a uniform head rise leaves the upstream imbalance unchanged | TRANSX 330, 335 | `err_is_inflow_minus_outlet`, `uniform_rise` |
| Positive flow: downstream surface-area share runs 0 to 1 with no step; FASNH computed only where it is a fraction | HEAD 51-53 | `positive_drop`, `down_share_no_step`, `blend_range` |
| A dry pipe gives each junction BMID LEN / 2 > 0 of surface area | HEAD 93-105 | `dry_share_pos` |
| SWMM 5's relaxed form acts only when the new flow is opposite and larger; the mean of two opposite flows is at most half the larger | dwflow.c 263-267 | `relaxed_reverses_iff`, `swmm5_acts_less`, `avg_bounded` |

## Findings

| No. | Grade | Listing | Finding | Lean | Engine |
|---|---|---|---|---|---|
| X3-1 | Low | BOUND 134 | Submergence factor is 0.1 at equal levels; a submerged weir is never at rest; in a whole model the reversal rule pins it at 0.001 cfs | `submerge_at_equal_levels`, `weir_never_at_rest`, `weir_sign_flips`, `weir_pinned_by_reversal_rule` | BOUND harness: depths 5.000/5.000 ft, crest 2, length 3, coefficient 3: +4.677 cfs; 5.000/5.001: -4.772 cfs. Two tanks deck: weir -0.00 cfs at 100 of 100 printed cycles as printed; +5/-5 cfs with 99 sign changes of 99 without TRANSX 258/288 |
| X3-2 | Low | BOUND 175-182 | Wet well stepped again on each surcharge iteration when the junction above is surcharged | `iteration_surplus`, `wellPasses` examples (300 vs 600 ft3) | harness 200, 300, 400, 500, 600; Example 6 makes 317 repeat passes, all with the well full at 1,200 ft3; trial patch leaves 171 decks byte-identical |
| X3-3 | Medium | TRANSX 308-344 | ERROR is a signed sum; a junction set to YCROWN-0.001 is skipped on later passes | `error_is_net`, `error_blind`, `dropped_junction_is_skipped` | Example 6 cycle 566: ERROR 0.000, TOL 1.898, junction 82309 out by -98.65 cfs. 7 examples: 14 of 3,022 surcharged steps pass with a junction above TOL, 9 stop at 30 iterations. 164 decks: 4,170 and 72,902 of 477,277 |
| X3-4 | Medium | TRANSX; HEAD 58 | Water made in the examples appears mainly in surcharged steps; 49 to 73 % of it is conduit volume moved by surcharged heads | `free_step_conserves`, `surcharged_end_fills_pipe` | as printed, ft3 appearing in surcharged steps / moved by surcharged heads / left at surcharged junctions: Ex1 12,798 / 7,588 / 1,243; Ex4 14,721 / 8,348 / 1,265; Ex5 14,128 / 10,363 / 382; Ex6 15,925 / 7,863 / 4,150; Ex7 14,033 / 8,407 / 1,081 (inflow 1,458,000) |
| X3-5 | Low | TRANSX 284-295, BOUND | Weirs and pumps add nothing to SUMAL | `weir_residual`, `weir_fixed` | not run |
| X3-6 | Low | BOUND 123 | `Z(J)` with J not set in the weir loop | reading only | none |
| X3-7 | Info | TRANSX 316 | Negative-depth reset makes AS x abs Y of water | `clamp0_water` | Ex3 333 ft3 (5 times), Ex7 115 ft3 (7 times); 20 of 164 decks |
| X3-8 | Info | HYDRAD 25-39, BLKDAT | Width at zero and at exactly full depth is the 0.04 / 0.96 row; row 27 read times zero | `twnorm_end_rows`, `full_depth_cell`, `width_above_full` | HYDRAD harness: 1.5676 ft at 0 and 4.000 ft, 0 at 4.010 ft (4-ft pipe) |
| X3-9 | Info | TRANSX 105-108 | NTCYC 99,999 runs 100,000 steps | `stepsRun` examples | 16 of 164 decks overrun; 0 of 7 examples |
| X3-10 | High | TRANSX 256-258, 288 | Reversal rule replaces a flow of any size by 0.001 cfs in the new direction | `noReversal_spec`, `noReversal_any_size`, `noReversal_removes` | EXAM57: 406 firings, largest flow replaced 1,174 cfs; depth at junction 10001: 43.48 ft printed, 17.87 fixed, 9.22 and 8.12 without the rule; hand estimate 6.1 to 8.9 ft. 164 decks: fires in 108 (87,564 times), on 10 cfs or more in 42; without it 108 reports change, a peak depth moves 1 ft or more in 35 (lower in 26, higher in 9); continuity smaller in 11, larger in 33. 7 examples: fires in 3, never above 0.32 cfs. SWMM 5.2.4: 6.75 ft at EXAM57 junction 10001; without the rule on the bugs-fixed build 32 decks closer to SWMM 5, 122 same, 10 further |
| X3-11 | Info | TRANSX 159-162 | Normal-flow-limited conduit still adds DQDH | `limited_flow_ignores_downstream_head` | none |
| X3-12 | Info | TRANSX 118, 224 | TOL = 1. counts only when nothing was surcharged at the half step | `tol_is_mean` | none |
| X3-13 | Info | HEAD 53, TRANSX 330, 223, OUTPUT 62 | Four divisions that can meet zero | `fasnh_range`, example | none |
| X3-14 | Info | BOUND 178; TRANSX 456-474 | Backflow from the well ignored; VWELL not in VLEFT | `well_ignores_backflow`; reading | all 7 examples end with VWELL = 0 |
| X3-15 | Info | HEAD 129, TRANSX 473 | Two rules for conduit volume differ by LEN (ANL+ANH-2AMID)/4 | `vol_rules_differ`, `vol_rules_agree_rect` | none |
| X3-16 | Info | TRANSX 273, 364 | Outfall totals differ by 0.5 DELT (Q0 - Qn) | `outfall_bookkeeping` | Example 1: -8.7516 ft3 both ways |
| X3-17 | Low | TRANSX 223-224, 338 | TOL has no floor: zero where the surcharged junctions' conduits carry no flow | `tol_zero_of_zero_flows`, `zero_tol_needs_exact_zero` | 164 decks: TOL below 0.01 cfs on 306,889 of 477,277 surcharged steps (50 decks); 72,287 of the 72,902 steps that stop at 30 iterations. 7 examples: none |
| X3-19 | High | TRANSX 324-344 | The surcharge iteration (Jacobi: each junction moved by its own SUMQS/SUMAL) stops wherever its pass limit stops it; tighter SURTOL or more passes raise peaks. SWMM 5.2.4 SURCHARGE_METHOD EXTRAN (dynwave.c 719-735) does the same | `err_is_inflow_minus_outlet`, `uniform_rise`, `err_keeps_fraction`; two-junction demo (I 10, a 99, b 1): second head +0.27 / +1.05 / +3.12 ft after 8 / 30 / 100 passes, ERROR 9.73 / 8.95 / 6.88 cfs | EXAM59 10001 (steady by hand 52.13 ft): EXTRAN III bugs fixed, SURTOL 0.05, ITMAX 1 / 2 / 4 / 8 / 15 / 30 / 60 / 100: 52.14 / 52.14 / 52.14 / 52.14 / 57.78 / 67.62 / 83.70 / 98.05 ft; SWMM 5.2.4 MAX_TRIALS same: 17.02 / 52.13 / 52.13 / 52.44 / 58.33 / 70.20 / 87.01 / 100.77 ft; at 0.5 s step: 15.83 / 41.97 / 108.94 / 125.24 / 157.77 / 168.22 / 182.00 / 182.00 ft. Trace cycle 1536 (ITMAX 30): ERROR 33.59 cfs at pass 0, 33.09 at pass 30, TOL 3.88; depth 6.01 to 29.76 ft in one step. 164 decks bugs fixed, ITMAX 8 vs 30: 24 closer to SWMM 5, 4 further, mean 3.97 to 3.24 ft; 100 vs 30: 7 closer, 6 further, mean 5.92 ft. EXAM57 ITMAX 8 / 10 / 30 / 100: 15.39 / 17.87 / 43.48 / 117.77 ft (SWMM 5 6.75). SWMM 5.2.4, 164 models, 8 to 100 trials: some node's peak moves >= 0.1 ft in 63, >= 1 ft in 39 (31 up, 8 down), >= 5 ft in 9. Stage 4 SURTOL data: SURTOL 0.5 / 0.05 / 0.01: 52.14 / 67.62 / 69.65 ft; 164 decks 0.5 vs 0.05: 33 further, 14 closer | EXAM59, junction 10001, bugs fixed, SURTOL 0.5 / 0.3 / 0.2 / 0.1 / 0.05 / 0.02 / 0.01 / 0.005: 52.14 / 52.14 / 56.92 / 63.19 / 67.62 / 69.84 / 69.65 / 69.67 ft; continuity 0.03 / -0.41 / -0.72 / -1.24 / -1.48 / -1.09 / -0.98 / -0.86 %; SWMM 5 52.44 ft. 164 decks at 0.5 then 0.05: 33 further from SWMM 5 (16 by 1 ft or more), 14 closer (3); mean largest difference 3.38, 3.68, 3.70 ft at 0.5, 0.05, 0.005 |
| X3-20 | Info | HEAD 44-46 | Adverse flow out of a drop: upstream junction's surface-area share steps from 1 to 0 at YNL = YC, with no blend | `adverse_drop`, `up_share_steps` | none |
| X3-18 | Info | INDATA 398, 739 | Orifice pipe: V^2 = Cd^2 2g dH x (2.208/1.49^2) x (R^1.33333/R^1.34) | `orifice_pipe_velocity` | none |

## Against EPA SWMM 5.2.4 (stage 3)

SWMM 5.2.4 ran all 171 models (`engine/deck2inp.js`), no errors. Compared: largest depth at
each numbered junction; 72 junctions in the 7 manual examples, 1,372 in the 164 SWMM 4 decks.
A deck's score is its junction with the largest absolute difference. "Closer", "same",
"further" use a 0.05 ft band on that score. Source: `engine/sweep3_7.tsv`, `sweep3_4.tsv`.

| 164 SWMM 4 decks | As printed | Bugs fixed | As printed, no rule | Bugs fixed, no rule |
|---|---|---|---|---|
| Mean of the largest difference, ft | 8.78 | 3.56 | 7.80 | 2.72 |
| Decks within 1 ft at every junction | 91 | 103 | 92 | 105 |
| Decks with a junction over 5 ft out | 33 | 29 | 25 | 21 |
| Median deck, median junction, ft | 0.145 | 0.095 | 0.145 | 0.095 |

| Change | Closer | Same | Further | Closer by 1 ft or more | Further by 1 ft or more | Largest move away, ft |
|---|---|---|---|---|---|---|
| Ten fixes (printed to fixed) | 20 | 144 | 0 | 14 | 0 | 0 |
| Rule out, as printed | 34 | 117 | 13 | 20 | 6 | 22.24 (SWMM4_EXAM68) |
| Rule out, bugs fixed | 32 | 122 | 10 | 19 | 4 | 2.35 (STEEP_example1_2) |
| Ten fixes, 115 models where SWMM 5 continuity is within 1 % | 16 | 99 | 0 | 13 | 0 | 0 |
| Rule out, bugs fixed, same 115 | 16 | 93 | 6 | 11 | 2 | 2.35 |

Seven manual examples: fixes 4 closer, 3 same; rule out changes none; median junction of the
median example 0.460 ft printed, 0.095 ft fixed.

| Deck, junction | SWMM 5 | As printed | Bugs fixed | As printed, no rule | Bugs fixed, no rule |
|---|---|---|---|---|---|
| EXAM57, 10001, ft | 6.75 | 43.48 | 17.87 | 9.22 | 8.12 |
| EXAM68, 10001, ft | 22.42 | 7.06 | 22.26 | 60.00 | 22.26 |
| EXAM64, 10001, ft | 47.44 | 420.00 | 46.92 | 420.00 | 46.92 |
| SWMM4_EXAM59, 10001, ft | 52.44 | 67.62 | 67.62 | 67.62 | 67.62 |

Build note. `src/solver/swmm5.c` (getAbsolutePath) as released:

```c
            realpath(fname, absPath);
```

`absPath` is `InpDir[MAXFNAME+1]` (260 characters); POSIX `realpath` needs PATH_MAX. glibc's
buffer check stops the program ("buffer overflow detected") when the file name is relative.
Changed to (`engine/swmm524_realpath.patch`):

```c
            {   // realpath needs a PATH_MAX buffer; absPath holds only `size` characters
                char fullPath[PATH_MAX];
                if (realpath(fname, fullPath)) sstrncpy(absPath, fullPath, size - 1);
            }
```

No other SWMM source line changed; no compiler check switched off.

## Stage 4: fixes, rule forms, leftovers (against SWMM 5.2.4, 164 decks)

Score: mean over decks of the largest junction peak-depth difference from SWMM 5; closer / further with a 0.05 ft band. Source: `engine/stage4_fixes.tsv`, `stage4_rule.tsv`.

| One fix in the as-printed engine | Mean, ft | Closer | Further |
|---|---|---|---|
| none | 8.78 | 0 | 0 |
| HYDRAD 45 closed-rectangle cap | 4.05 | 4 | 0 |
| TRANSX 340 ITMAX from card | 6.49 | 5 | 0 |
| DEPTHX 95 trapezoid radius | 8.69 | 12 | 0 |
| HEAD 86 | 8.78 | 1 | 0 |
| DEPTHX 56 rectangle radius | 9.03 | 0 | 2 (EXAM68, 20 ft) |
| DEPTHX 96-97 exponent; BOUND 234; BOUND 229; TRANSX 459; OUTPUT 62 | 8.78 | 0 | 0 |
| all ten | 3.56 | 20 | 0 |

| Conduit reversal line (TRANSX 258), bugs-fixed build | Mean, ft | Closer | Further | Decks overflowing (left out) |
|---|---|---|---|---|
| as listed | 3.56 | 0 | 0 | 0 |
| removed | 2.72 | 32 | 9 | 0 |
| 0.001 cfs only if new flow smaller than half-step flow | 2.83 | 27 | 8 | 3 |
| halve the new flow | 2.99 | 28 | 7 | 2 |
| mean of half-step and full-step flow | 3.15 | 19 | 18 | 2 |
| test against start-of-step flow QO | 3.42 | 22 | 13 | 0 |
| SWMM 5 form (mean, then 0.001 if still reversed) | 3.62 | 20 | 14 | 0 |

Other-link line (TRANSX 288): with the conduit line kept, removing it changes 1 deck of 164.
SWMM 5.2.4 dwflow.c 263-267: `q = (1.0 - omega) * qLast + omega * q; if ( q * qLast < 0.0 ) q = 0.001 * SGN(q);` inside `if ( steps > 0 )`.

Leftover: of 59 decks with more than 1 ft left (bugs fixed, conduit line removed), 4 have their worst junction at a dead end that SWMM 5 fills to its maximum depth (EXAM10, SWMM4_EXAM10, EXAM17, EXAM33; `engine/leftover_classes.json`). EXAM10 junction 10004: EXTRAN III 6.81 ft, storage beside it 6.87 ft; SWMM 5 50.00 ft, its storage 6.99 ft.

## Stage 6: storage at surcharged junctions (trial engine)

`engine/storage.patch.py`: surcharged junction continuity AMIN (Y - Y0)/DELT = SUMQS; DENOM += AMIN/DELT at TRANSX 232 and 348; residual SUMQS - AMIN (YT - Y0)/DELT; ERROR sums the residual. AMIN = 0 reproduces the bugs-fixed reports of the 7 manual examples byte for byte.

EXAM59 junction 10001, SURTOL 0.05, ft (`engine/stage6_exam59_grid.tsv`):

| DELT, s | storage | ITMAX 1 | 8 | 30 | 100 |
|---|---|---|---|---|---|
| 2.5 | none | 52.14 | 52.14 | 67.62 | 98.05 |
| 1.25 | none | 55.12 | 75.60 | 117.07 | 130.26 |
| 0.625 | none | 84.86 | 127.48 | 148.42 | 163.06 |
| 2.5 | 12.566 ft2 | 52.03 | 52.07 | 52.07 | 52.07 |
| 1.25 | 12.566 ft2 | 52.13 | 52.14 | 52.14 | 52.14 |
| 0.625 | 12.566 ft2 | 52.14 | 52.14 | 52.14 | 52.14 |
| 2.5 / 1.25 / 0.625 | 50 ft2 | 48.03 to 49.26 |  |  |  |

164 decks, bugs fixed, own ITMAX and SURTOL, 12.566 ft2 against none: 39 closer to SWMM 5 (24 by 1 ft or more), 110 same, 15 further (5 by 1 ft or more, largest 3.40 ft); mean largest difference 3.56 to 2.37 ft; 112 decks within 1 ft at every junction. Peak moves >= 1 ft between ITMAX 8 and 100: 28 decks without storage, 6 with. Seven manual examples: largest move 1.39 ft (Ex 4, toward SWMM 5). Storage with the conduit reversal line removed: overflow in surcharge_example1_1 and surcharge_example3_1.

## Stage 7: the storage term in EPA SWMM 5.2.4 (trial build)

`engine/swmm524_storage.patch` (dynwave.c setNodeDepth, surcharged branch, before the Newton step): `denom += MinSurfArea / dt; dQ -= MinSurfArea * (yLast - yOld) / dt;`. Built as for stage 3 (gcc 13.3.0 -O2, with `swmm524_realpath.patch`).

EXAM59 junction 10001, ft (`engine/stage7_exam59_swmm_grid.tsv`):

| ROUTING_STEP, s | build | MAX_TRIALS 1 | 8 | 30 | 100 |
|---|---|---|---|---|---|
| 2.5 | as released | 17.02 | 52.44 | 70.20 | 100.77 |
| 1.25 | as released | 9.72 | 72.04 | 115.68 | 142.03 |
| 0.625 | as released | 14.82 | 112.04 | 157.71 | 182.00 |
| 0.5 | as released | 15.83 | 125.24 | 168.22 | 182.00 |
| 2.5 | storage | 50.99 | 52.11 | 52.11 | 52.11 |
| 1.25 | storage | 52.06 | 52.13 | 52.13 | 52.13 |
| 0.625 | storage | 52.12 | 52.13 | 52.13 | 52.13 |
| 0.5 | storage | 52.12 | 52.13 | 52.13 | 52.13 |

Continuity at 1 trial as released: 51 to 61 %; with storage 0.52 to 0.62 %.

164 models, 8 vs 100 trials, some node's peak moves: >= 0.1 ft 63 (released) / 37 (storage); >= 1 ft 39 / 11; >= 5 ft 9 / 0. 8 vs 30 trials >= 1 ft: 30 / 10. Continuity at 8 trials: worse in 42, better in 5, same in 117; > 1 %: 49 / 53; > 5 %: 6 / 11. Worst: surcharge_bc_example -1.93 % released, 25.00 % storage; with MIN_SURFAREA 1 / 4 / 12.566 / 50 ft2: 0.65 / 6.76 / 25.00 / 48.57 % (released at 50 ft2: 7.56 %). massbal.c note: "Volume from MinSurfArea no longer included in initial & final storage". EXTRAN III storage trial continuity across 149 comparable decks: worse 21, better 25, same 103.

## Stage 8: manhole volume in SWMM 5's mass balance (trial build)

Cause of stage 7's continuity: SWMM 5.2.4 node_getVolume = fullVolume * d / fullDepth and a junction's fullVolume is 0 (except a type 1 pump inlet, link.c 1526), so water held by the stage 7 storage term was not in the stored-volume totals (massbal_getStorage sums Node.newVolume and Link.newVolume). `engine/swmm524_manhole.patch` (35 changed lines, dynwave.c and flowrout.c; includes the stage 7 term): dynwave_manholeVolume = MinSurfArea * (y - yCrown) for JUNCTION above its crown under SURCHARGE_METHOD EXTRAN; dynwave_nodeVolume = scaled base volume + manhole; fullVolume += manhole(fullDepth) at initNodes; newVolume = dynwave_nodeVolume in setNodeDepth (non-flooded) and initNodes. First attempt added to fullVolume without removing it from the scaled part: double count (surcharge_bc_example -28.14 %). Patch applied to the released source after swmm524_realpath.patch rebuilds the tested binary's source exactly. All 164 models: MIN_SURFAREA 12.566, SURCHARGE_METHOD EXTRAN.

| 164 models | released | storage (stage 7) | storage + volume |
|---|---|---|---|
| continuity > 1 % (8 trials) | 49 | 53 | 44 |
| continuity > 5 % | 6 | 11 | 5 |
| mean abs continuity, % | 2.25 | 2.92 | 2.16 |
| median abs continuity, % | 0.40 | 0.40 | 0.36 |
| peak moves >= 1 ft, 8 to 100 trials | 39 | 11 | 11 |
| peak moves >= 5 ft | 9 | 0 | 0 |

Storage + volume vs released, continuity: better 22, worse 14 (largest +0.35 points), same 128. surcharge_bc_example -1.93 to -0.63 %; STEEP_drop_example_4 0.50 to -0.08 %. Peaks: identical to storage-only in all 164.

Two programs (`engine/stage8_cross.tsv`), mean largest junction peak-depth difference over 164 decks / decks within 1 ft / over 5 ft: EXTRAN III bugs fixed vs SWMM 5 released 3.56 / 103 / 29; EXTRAN III storage vs SWMM 5 released 2.37 / 112 / 20; EXTRAN III bugs fixed vs SWMM 5 storage+volume 2.84 / 108 / 25; both with storage 1.36 / 132 / 14.

Not covered: other MIN_SURFAREA values; SLOT method, storage units, ponded nodes; free-surface junction MinSurfArea still not counted as volume (as released); water quality; 1729 corpus; OpenSWMM 6.

## Stage 9: the 1729 corpus, manhole area, water quality

Corpus SWMMBobSWMM6/1729-SWMM5-Models-2030 (commit 15e3cf86): 4,540 .inp; 4,039 DYNWAVE with SURCHARGE_METHOD EXTRAN; 3,954 of those up to 5 MB. Run (`engine/corpus_run.py`, 300 s limit per run, input read in place): all 3,018 up to 60 KB, 107 of the 936 larger (size-spread sample). Results `engine/stage9_corpus.tsv`, `stage9_corpus_summary.json`.

| | count |
|---|---|
| models run | 3,125 |
| input error in both builds (same error) | 381 |
| run as released, fail patched | 0 |
| ran in both | 2,744 |
| peak change >= 0.1 ft / >= 1 ft / >= 5 ft | 427 / 318 / 158 |
| >= 1 ft lower / higher | 292 / 26 |
| continuity better / worse / same | 121 / 79 / 2,459 |
| continuity > 1 %: released / patched | 1,114 / 1,092 |
| continuity > 5 %: released / patched | 783 / 776 |
| run time released / patched, s | 5,823 / 5,497 |

Moved >= 1 ft by kind of node (`stage9_corpus_moved.tsv`): other 227 down, 26 up; FORCE_MAIN junction 62 down; junction 100 ft deep or more 3 down. Examples: 10000FootSurchargeDepth 84,905 to 14,197 ft; si_nippean 999.99 to 50.01; TR23SAVG 173.54 to 47.15; master_extran_with_storage 82309A 29.34 to 16.37 (not traced); XPSWMM/031000 node 32 0.05 to 576.25 (offsets given as elevations under LINK_OFFSETS DEPTH; same in storage-only build). EPANET_SWMM Hazen Williams comparison (1,000-ft junctions, FORCE_MAIN 0.333 ft, FIXED outfall 970, MIN_SURFAREA 12.557): max depth at 2 h released 767 to 811 ft, patched 160 to 350 ft, both still rising; manhole 12.557 ft2 x 960 ft = 12,000 ft3 per junction.

Manhole area (`stage9_area.tsv`, MIN_SURFAREA 1 / 4 / 12.566 / 50 / 200 ft2): EXAM59 move between 8 and 100 trials released 48.33 ft at every area; patched 7.81 / 0.00 / 0.01 / 0.03 / 0.02 ft (node of largest move). EXAM67 10003 at 8 trials patched 17.78 / 17.60 / 17.17 / 16.56 / 14.93 ft. surcharge_bc_example continuity released -2.00 / -2.00 / -1.93 / 7.56 / 36.59 %, patched -1.74 / -2.09 / -0.63 / 7.38 / 10.62 %.

Water quality (`stage9_quality.tsv`): 20 changed models with pollutants; quality continuity unchanged within 0.5 point except 4: runoff47 x3 (worst 3.71 % released, 6.55 % patched) and 2015_Simple_Yet_Interesting_Network (one pollutant better, one worse).

Not covered: 829 larger corpus models (likely the real networks); no reference answers in the corpus; manhole as its own option not built.

## The workbench's ten defects in Lean

Confirmed: 1 (`trap_printed_ge_fixed`), 3 (`rect_printed_ge_8_true`), 4 (`head86_as_printed`),
6 (`stored_same_iff`), 7 (worked cases), 8 (`inline_dry_printed`), 9 (`rect_printed_exceeds_full`),
10 (`pct_perfect_run`). Not modelled: 2 (exponent 0.677), 5 (iteration limit 30; counted in X3-3).

## Checks

- `lake build`: 20 jobs, no errors. `Axioms.lean`: 166 public theorems; 143 use propext, Classical.choice, Quot.sound; 8 propext and Quot.sound; 1 propext; 14 none.
- `tools/tables.py`: `Tables.lean` holds the listing's 390 table values; both ports have the same BLOCK DATA.
- `engine/compare.py`: 51 Lean values against compiled HYDRAD and BOUND, 0 differ, largest relative difference 5e-6. Circular table against the exact circle: area within 0.0001, width within 0.00005, radius within 0.001 (rows 2-25).
- Engine: the seven manual examples reproduce the archived reports byte for byte. Instrumented reports, with their ` LEAN` lines removed, equal the plain reports for 7 of 7 examples (both builds) and 164 of 164 SWMM 4 decks. The stage 1 sweep tables are unchanged when rerun with the stage 2 counters.
- EXAM57 hand estimate (`engine/exam57_hand.py`): critical depth 2.95 ft at junction 10006; depth at junction 10001 between 6.10 and 8.93 ft.
- SWMM 5.2.4 (native): 171 of 171 models run, 0 errors; EXAM57 junction 10001 6.75 ft, the figure the workbench's WebAssembly sweep gave. SWMM 5 routing continuity error over 1 % in 49 of 164 models, over 5 % in 6.

## What this does not show

1. No formal link between Lean and Fortran.
2. Not covered: sump orifices, side-flow weirs, Armco gate, surcharged weir, tide, outfalls, INFLOW's interface-file path, INDATA card reading, coupled surcharged junctions.
3. X3-2 is shown by calling BOUND, not in a whole model.
4. X3-4: a quarter to a third of the water appearing in surcharged steps is not accounted for. The bugs-fixed build reaches a similar net by a different route (Example 1: +46,458 and -34,992 ft3), unexplained.
5. X3-5, X3-6 and X3-18 have no engine run.
6. X3-10: the engine without the rule is a trial; 10 decks move away from SWMM 5 without it (bugs-fixed build). No replacement rule is offered. SWMM4_EXAM59 (67.62 against 52.44 ft) is the same in all four engines; it is the surcharge tolerance (X3-19).
7. SWMM 5 is a different program run on the workbench's translation (`deck2inp.js`): a difference is not by itself an error in either. Only largest junction depth was compared, not flows, timing or volumes. In 103 of 164 decks the largest difference is the same in all four engines ; only the largest few were traced (stage 4).
9. X3-19: the Lean model is linear, without inertia; the overshoot is measured. Whether a fully converged step gives the right peak is not settled (neither program converges in 100 passes in EXAM59's transient). Stage 3's agreement with SWMM 5 is partly both programs stopping at similar pass counts. `engine/edge.patch.py` (stage 4) gives a figure for Example 6 that is not credible. X3-20 has no engine run.
8. The SWMM 4 decks are run as translated by the workbench's `swmm4.js`.

## How to reproduce

See README.md, "Build" and "The engine side".

## Credits

EXTRAN III: Larry A. Roesner, Robert P. Shubinski and John A. Aldrich, Camp Dresser & McKee,
Extended Transport Model (EXTRAN) User's Manual, April 1981, for the U.S. EPA. Lean 4: the
Lean FRO and contributors. Licence for this project: MIT (`LICENSE`).

## AI use

Done with Claude, Anthropic's AI model, in a Claude session on 13 December 2026, at the
direction of Robert (Bob) Dickinson. Claude read the listing, chose what to transcribe, wrote
the Lean definitions and every proof, the Fortran harnesses, the counters, the two trial
engines, the test decks, the scripts and this text, ran the engine, and built EPA SWMM 5.2.4
with one changed line and ran it on the 171 decks. The checks are mechanical: the Lean kernel,
the harness comparison, byte comparison of reports, SWMM 5 depths read from its reports by script. Whether each Lean function says what the
Fortran says rests on reading the two side by side. Bob is responsible for what is published.

## Changes

- `0.9.1 (2026-12-14)`: findings document: one-paragraph summary rewritten as a paragraph with a table of the nine stages; stale stage 3 and stage 7 statements marked as superseded; progress table and date corrected.
- `0.9.0 (2026-12-14)`: stage 9: patched SWMM 5.2.4 on 3,125 corpus models (0 new failures, 318 peaks moved a foot or more, 292 of them down; continuity better 121, worse 79); manhole area sweep; water quality; pressure-network models show MIN_SURFAREA should not be reused as the manhole.
- `0.8.0 (2026-12-14)`: stage 8: SWMM 5 junctions hold no volume, so the manhole water went uncounted; swmm524_manhole.patch counts it. Continuity better than released (over 1 %: 44 vs 49 models); pass dependence 39 to 11; the two programs with storage agree to 1.36 ft mean (3.56 without).
- `0.7.0 (2026-12-14)`: stage 7: the storage term put into SWMM 5.2.4 (trial build); EXAM59 settles at 52.11 to 52.13 ft at every step and trial limit from 8 up; pass dependence across 164 models 39 to 11; continuity worse in 42 models.
- `0.6.0 (2026-12-13)`: stage 6: neither program converges in the time step on EXAM59; trial engine with a 12.566-ft2 manhole at surcharged junctions converges in step and passes (52.03 to 52.14 ft) and cuts pass dependence from 28 decks to 6; storage theorems in `Iteration.lean` (173 theorems).
- `0.5.0 (2026-12-13)`: stage 5: X3-19 traced to the Jacobi surcharge pass (raised to High); EXAM59 and EXAM57 against ITMAX; EPA SWMM 5.2.4 shown to share it (MAX_TRIALS, ROUTING_STEP, 164 models); EXAM59 steady depths by hand; `Iteration.lean` (171 theorems).
- `0.4.0 (2026-12-13)`: stage 4: each fix by itself against SWMM 5; seven forms of the reversal rule (none beats removal; SWMM 5's dwflow.c line quoted); X3-19 (SURTOL) and X3-20 (HEAD adverse-flow share) added; EXAM10, EXAM17, EXAM33 traced to SWMM 5 dead ends, SWMM4_EXAM59 to SURTOL; HEAD case logic and rule forms in Lean (168 theorems).
- `0.3.0 (2026-12-13)`: stage 3: EPA SWMM 5.2.4 built natively (one changed line) and run on all 171 decks; four EXTRAN III engines compared with it. Corrects 0.2.0 on X3-10: EXAM68 is not evidence for the rule (22.26 ft fixed, with or without it; SWMM 5 22.42 ft). Removes the note that no SWMM 5 run was made.
- `0.2.0 (2026-12-13)`: stage 2: EXAM57 traced to the reversal rule (X3-10 raised to High); trial engine without the rule over 171 decks; two-tank decks for the weir (X3-1 lowered to Low); split of the made water (X3-4); TOL has no floor (X3-17); INFLOW and the orifice pipe in Lean (X3-18).
- `0.1.0 (2026-12-13)`: stage 1: run length, tables, HYDRAD, DEPTHX, HEAD shares, TRANSX flow update, junction continuity, surcharge, weir and pumps, report; harnesses, instrumented sweep of 171 decks, trial patch for X3-2.
