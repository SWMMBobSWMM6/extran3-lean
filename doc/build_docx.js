// build_docx.js OUT.docx - the findings document.  Numbers come from engine/summary.json.
//   node doc/build_docx.js "EXTRAN III Lean Findings.docx"      (from the project root)
const fs = require('fs'), path = require('path');
const { Document, Packer, Paragraph, TextRun, Table, TableRow, TableCell, ImageRun, HeadingLevel, AlignmentType, WidthType,
  ShadingType, BorderStyle, Footer, PageNumber, LevelFormat } = require('docx');
const S = JSON.parse(fs.readFileSync(path.join(__dirname, '../engine/summary.json'), 'utf8'));
const IM = S.itmax, TR = S.trials, TC = S.trace, ST6 = S.storage, G59 = S.grid59, SS = S.swmm_storage, SV = S.swmm_volume, CO = S.corpus;
const FX = S.fixes, RF = S.rule.fixed, ST = S.surtol, E59 = S.exam59;
const R4 = S.ref4, R7 = S.ref7, R4d = S.ref_decks, P = R4.norevfixed_vs_fixed, F = R4.fixed_vs_printed, PP = R4.norev_vs_printed;
const n = v => Number(v).toLocaleString('en-US');
const FONT = 'Calibri', MONO = 'Consolas', INK = '1F2933', BLUE = '1F5FA8';

const run = (t, o = {}) => new TextRun({ text: t, font: o.mono ? MONO : FONT, size: o.size || (o.mono ? 18 : 22), bold: o.bold, italics: o.it, color: o.color || INK });
// **bold** and `code` inside a string
function runs(text, o = {}) {
  const out = []; const re = /(\*\*[^*]+\*\*|`[^`]+`)/g; let i = 0, m;
  while ((m = re.exec(text))) { if (m.index > i) out.push(run(text.slice(i, m.index), o));
    const t = m[0]; out.push(t[0] === '*' ? run(t.slice(2, -2), { ...o, bold: true }) : run(t.slice(1, -1), { ...o, mono: true })); i = m.index + t.length; }
  if (i < text.length) out.push(run(text.slice(i), o)); return out;
}
const body = (t, o = {}) => new Paragraph({ children: runs(t, o), spacing: { after: 130, line: 288 }, alignment: o.align });
const h1 = t => new Paragraph({ heading: HeadingLevel.HEADING_1, children: [run(t, { size: 32, bold: true, color: BLUE })], spacing: { before: 320, after: 140 }, keepNext: true });
const h2 = t => new Paragraph({ heading: HeadingLevel.HEADING_2, children: [run(t, { size: 26, bold: true })], spacing: { before: 260, after: 110 }, keepNext: true });
const h3 = t => new Paragraph({ heading: HeadingLevel.HEADING_3, children: [run(t, { size: 22, bold: true, color: BLUE })], spacing: { before: 160, after: 80 }, keepNext: true });
const code = lines => lines.split('\n').map((l, i, a) => new Paragraph({ children: [run(l || ' ', { mono: true, size: 17 })], spacing: { after: i === a.length - 1 ? 140 : 0, line: 240 },
  shading: { type: ShadingType.CLEAR, fill: 'F3F5F7' }, indent: { left: 120 }, keepLines: true }));
const bullet = t => new Paragraph({ children: runs(t), numbering: { reference: 'bul', level: 0 }, spacing: { after: 70, line: 280 } });
const cap = t => new Paragraph({ children: runs(t, { it: true, size: 19, color: '52606D' }), spacing: { after: 200 } });
function fig(file, wIn, caption) {
  const buf = fs.readFileSync(path.join(__dirname, 'figs', file)); const w = buf.readUInt32BE(16), h = buf.readUInt32BE(20);
  return [new Paragraph({ children: [new ImageRun({ type: 'png', data: buf, transformation: { width: Math.round(wIn * 96), height: Math.round(wIn * 96 * h / w) } })], spacing: { before: 100, after: 60 }, keepNext: true }), cap(caption)];
}
function table(widths, rows, o = {}) {
  const border = { style: BorderStyle.SINGLE, size: 4, color: 'C5CCD3' }, borders = { top: border, bottom: border, left: border, right: border };
  return new Table({ width: { size: widths.reduce((a, b) => a + b, 0), type: WidthType.DXA }, columnWidths: widths,
    rows: rows.map((r, ri) => new TableRow({ tableHeader: ri === 0, cantSplit: true, children: r.map((c, ci) => new TableCell({ width: { size: widths[ci], type: WidthType.DXA }, borders,
      shading: ri === 0 ? { type: ShadingType.CLEAR, fill: 'E6EEF7' } : undefined, margins: { top: 50, bottom: 50, left: 90, right: 90 },
      children: [new Paragraph({ children: runs(String(c), { size: o.size || 19, bold: ri === 0 }), alignment: (o.right && o.right.includes(ci) && ri > 0) ? AlignmentType.RIGHT : AlignmentType.LEFT })] })) })) });
}
const gap = () => new Paragraph({ children: [run('')], spacing: { after: 80 } });

const C = [];
C.push(new Paragraph({ children: [run('EXTRAN III Lean Findings', { size: 48, bold: true, color: BLUE })], spacing: { after: 60 } }));
C.push(new Paragraph({ children: [run('The 1981 listing, transcribed and proved in Lean 4, and run beside the compiled program. Stages 1 to 9.', { size: 26 })], spacing: { after: 60 } }));
C.push(new Paragraph({ children: [run('Robert Dickinson  ·  13 December 2026  ·  extran3-lean v0.9.0', { size: 20, color: '52606D' })], spacing: { after: 260 } }));

C.push(h2('In one sentence'));
C.push(body(`Parts of the EXTRAN III program of 1981 were written out as exact-arithmetic functions in Lean 4, 173 theorems were proved about them, each was set beside the compiled Fortran, and the whole program was run beside EPA SWMM 5.2.4 on 171 decks: the flow update, the junction sums and the inflow are right, and the rule that stops a flow reversing, the surcharge iteration and the weir are not. The surcharge iteration's answer depends on how many passes it is allowed, and EPA SWMM 5.2.4 carries the same algorithm and the same fault. Giving each surcharged junction a manhole's worth of storage removes it, in a trial EXTRAN III engine and in a trial SWMM 5.2.4.`));
C.push(h2('In one paragraph'));
C.push(body(`EXTRAN III is the Extended Transport block of SWMM Version III (Camp Dresser & McKee, 1981), rebuilt here from the listing printed in its manual. This document does for it what the SWMM 4 Lean findings did for SWMM 4.4H: transcribe a routine into Lean over exact rationals, prove what the transcription does for every input, then call the compiled routine on the same inputs. Stage 1 covered the run length, the tables, HYDRAD, DEPTHX, the surface-area shares of HEAD, the flow update and junction sums of TRANSX, the surcharge correction and its test, the transverse weir and both pumps, and the continuity line. Stage 2 followed the largest imbalance stage 1 met, in the deck EXAM57, and found its cause: the two lines that are meant to stop a flow reversing in one step replace a flow of any size by 0.001 cfs. In EXAM57 they do so 406 times, to flows of up to 1,174 cfs, and the depth at the head of the system reaches 43.48 ft where a hand estimate gives 6 to 9 ft; without those lines it reaches 9.22 ft. Stage 2 also ran the weir finding in a whole model (the same rule hides it), measured how much of the examples' made water comes from surcharged heads moving conduit volume (49 to 73 %), found that the surcharge tolerance has no floor, and proved INFLOW and the orifice-to-pipe conversion sound. Stage 3 built EPA SWMM 5.2.4 and ran all 171 decks through it as an outside reference. SWMM 5 gives ${R4d.EXAM57.printed.swmm.toFixed(2)} ft at the head of EXAM57. With the ten known bugs fixed, taking the reversal rule out moves ${P.closer} of the 164 SWMM 4 decks toward SWMM 5 and ${P.further} away, the largest move away being ${P.worst_further.toFixed(2)} ft; the ten fixes by themselves move ${F.closer} decks toward SWMM 5 and none away. That corrects a statement of stage 2, which took EXAM68 as evidence that the rule was needed: EXAM68 is wrong as printed with the rule or without it, and right once the ten bugs are fixed. Stage 4 used SWMM 5 on what stage 3 left open. Three of the ten fixes do nearly all the work (the cap on a closed rectangle, ITMAX read from its card, the trapezoid's hydraulic radius). Seven forms of the reversal rule were tried and none does better than taking the conduit line out. The last unexplained deck, SWMM4_EXAM59, differs from its twin only in the surcharge tolerance. Stage 5 found why: the surcharge iteration moves every surcharged junction by its own imbalance alone, so when a whole run of junctions is short of outlet the heads all rise together, the imbalance hardly falls, and the step ends wherever the pass limit ends it. EXAM59's peak depth is 52.14 ft with 8 passes allowed, which is the steady depth worked by hand, and 98.05 ft with 100. SWMM 5.2.4 uses the same algorithm (SURCHARGE_METHOD EXTRAN, its default) and does the same: 52.44 ft at its default of 8 trials, 100.77 ft at 100, and over the 164 models a peak moves a foot or more in ${TR.ge1} when the trials go from 8 to 100. Stage 6 found that a shorter time step makes it worse in both programs, so no setting of passes and step gives a converged peak; with a 12.566-ft2 manhole at each surcharged junction EXAM59's peak is 52.03 to 52.14 ft at every step and pass limit tried, and the decks whose peaks move a foot or more with the pass limit fall from ${ST6.pass_nostorage.ge1} to ${ST6.pass_storage.ge1}. Stage 7 made the same five-line change in SWMM 5.2.4: EXAM59 then gives 52.11 to 52.13 ft at every routing step and trial limit from 8 up, and the SWMM 5 models whose peaks move a foot or more between 8 and 100 trials fall from ${SS.stock.ge1} to ${SS.storage.ge1}, but its continuity line gets worse in ${SS.cont_worse} models. Stage 8 found why: SWMM 5 gives a junction no volume, so the water held in the manhole was never counted. Counting it brings the continuity line back to better than the released program (over 1 % in ${SV.both.cont_gt1} models against ${SV.stock.cont_gt1}), keeps the peaks of stage 7, and with storage in both programs EXTRAN III and SWMM 5 agree to a mean of ${SV.cross.storage_vs_swmmstorage.mean.toFixed(2)} ft, against ${SV.cross.fixed_vs_stock.mean.toFixed(2)} ft without it. Stage 9 ran the patched SWMM 5 on ${n(CO.models)} models of the 1729 corpus: none that runs as released fails, ${CO.changed01} change a peak by 0.1 ft or more, nearly all of them downward, and continuity is better in ${CO.cont_better} and worse in ${CO.cont_worse}; pressure networks built with deep junctions fill far more slowly, which argues for giving the manhole its own option rather than reusing MIN_SURFAREA. HEAD's case logic is now in Lean.`));

C.push(h1('How to read this'));
C.push(body('**What is proved.** Each theorem is about a Lean transcription of a few lines of the Fortran, over exact rational numbers. It says what that transcription does for every input that meets the stated conditions. A counterexample shows one input on which it does the wrong thing. Worked values are computed by the Lean kernel from the transcribed code. The project is core Lean 4.24.0 with no Mathlib: 173 theorems and 49 worked examples in 17 files, no `sorry`, no `native_decide`. `#print axioms` on the 166 public theorems shows only the three standard axioms (propext, Classical.choice, Quot.sound).'));
C.push(body(`**What ties the Lean to the engine.** Nothing formal. The link is reading the listing line by line and running the compiled routine on the same inputs. The engine is the project's transcription of the 1981 listing (\`port/\`) built with gfortran 13.3.0 using the project's own flags; it reproduces the archived reports of the seven manual examples byte for byte. Two small Fortran harnesses call HYDRAD and BOUND directly: 51 values were compared with the Lean, none differ, and the largest relative difference is 5 in a million (single precision). A copy of TRANSX with counters added, and nothing else changed, was run on the seven manual examples and on the 164 SWMM 4 EXTRAN decks of January 2003 as translated by the workbench; its reports equal the plain engine's in all 171 once its own lines are taken out. Three small decks written for this work (two tanks joined by a weir) are in \`engine/decks\`. Single-precision rounding, SQRT, EXP and the fractional powers are measured, not proved.`));
C.push(body('**What a finding means.** A place where the code does something a modeller would not expect from the manual or from the method, shown in Lean and, where it says so, in the engine. Grades: High, Medium, Low, and Info for behaviour worth knowing that changes no result in the decks in hand. A finding marked "reading" was seen while transcribing and is not in Lean.'));
C.push(body('**What is not covered yet.** Sump orifices, side-flow weirs, the Armco gate loss, a weir running surcharged, the tide (TIDCF), free and gated outfalls, the interface-file path of INFLOW, the card reading of INDATA, and the convergence of several surcharged junctions acting on one another. The exponent slip of DEPTHX 96-97 (0.677 for 0.6667) cannot be stated over rationals. No whole-model run shows the wet-well finding changing a result.'));
C.push(body(`**The outside reference (stage 3).** EPA SWMM 5.2.4 was built from the EPA source and run on the SWMM 5 model that the workbench's writer makes of each deck: all 171 ran, none with an error. The largest depth at every numbered junction was compared with the same junction in four EXTRAN III engines. SWMM 5 is a different program run on a translation of the deck, so a difference from it is a difference, not by itself an error in either; the section "Against EPA SWMM 5.2.4" says what was compared and what was not.`));

C.push(h2('Progress'));
C.push(table([2500, 1100, 5760], [
  ['Stage', 'Status', 'Covers'],
  ['0. Engine on Linux', 'Done', 'Both builds (as printed, bugs fixed) with gfortran 13.3.0; the seven manual examples reproduce the archived reports'],
  ['1. Tables and HYDRAD', 'Done', 'All 390 table values checked against the listing; area never falls with depth; the row past the table at exactly full depth; rectangle and trapezoid'],
  ['2. DEPTHX', 'Done', 'The table search never divides by zero; defects 1 and 3 of the workbench list. The exponent (defect 2) is not modelled'],
  ['3. HEAD', 'Done', 'Surface-area shares, FASNH, and the argument passed twice (defect 4); the case logic of lines 28-52 (stage 4)'],
  ['4. TRANSX flow update', 'Done', 'Friction at the new flow; DQDH is the exact head derivative; the normal-flow limit; the reversal rule and how large a flow it discards (stage 2)'],
  ['5. Junction continuity', 'Done', 'The flow sums add up for any network; one free-surface step conserves; the negative-depth reset; outfall bookkeeping'],
  ['6. Surcharge', 'Part', 'One junction: Newton step, CORR, the blend at the crown, the floor; the ERROR test; TOL and its missing floor (stage 2). Coupled junctions are not yet done'],
  ['7. BOUND', 'Part', 'Submerged transverse weir, alone and in a whole model (stage 2); off-line pump and wet well; in-line pump (defects 7 and 8)'],
  ['8. Report', 'Done', 'The continuity line (defect 10), storage volume (defect 6), the two volume rules'],
  ['9. INDATA', 'Part', 'Internal link numbers; an orifice made into a pipe (stage 2)'],
  ['10. INFLOW', 'Done', 'The card path: each step gets the exact volume under the hydrograph (stage 2). The interface-file path is not done'],
  ['11. Whole-model follow-up', 'Done', 'EXAM57 traced to the reversal rule; trial engine without the rule over 171 decks; the split of the made water (stage 2)'],
  ['12. Outside reference', 'Done', 'EPA SWMM 5.2.4 built and run on all 171 decks; four EXTRAN III engines compared with it junction by junction (stage 3)'],
  ['13. Follow-up with the reference', 'Done', 'Each fix by itself; seven forms of the reversal rule; the surcharge tolerance; the largest leftover differences traced (stage 4)'],
  ['14. The pass limit', 'Done', 'The surcharge iteration traced pass by pass; EXTRAN III and SWMM 5.2.4 against the pass limit; a two-junction model in Lean (stage 5)'],
  ['15. Storage at surcharged junctions', 'Done', 'Time-step convergence of EXAM59 in both programs; a trial engine with manhole storage; storage in the Lean model (stage 6)'],
  ['16. Storage in SWMM 5.2.4', 'Done', 'The same storage term in dynwave.c; EXAM59 over step and trials; 164 models at 8, 30 and 100 trials (stage 7)'],
  ['17. Manhole volume in SWMM 5\'s mass balance', 'Done', 'Audit of node volumes; the manhole counted in each junction\'s volume; 164 models; the two programs compared with storage in both (stage 8)'],
  ['18. The 1729 corpus', 'Done', 'Released and patched SWMM 5.2.4 on 3,125 corpus models; manhole area; water quality (stage 9)'],
]));
C.push(gap());

C.push(h1('What the code gets right'));
C.push(body('These are theorems, not findings. They are the larger part of the work and the reason the findings can be stated narrowly.'));
C.push(bullet('**Friction is implicit.** TRANSX 149-150 is one division, Q = QNEW/(1 + k), and the result satisfies Q = QNEW - kQ. Friction can neither reverse a flow nor enlarge it, however large the coefficient (`flowUpd_implicit`, `flowUpd_abs_le`).'));
C.push(bullet('**DQDH is exact.** With areas and friction held, a foot of upstream head changes the coded flow by exactly DQDH and a foot of downstream head by minus that (`dqdh_upstream`, `dqdh_downstream`). So the surcharge correction SUMQS/SUMAL is a Newton step, and with CORR = 1 it removes the whole imbalance of the linear model in one go (`full_step_zeroes`).'));
C.push(bullet('**The flow sums add up.** Over all junctions SUMQ totals the inflow less the outfall flow, for any network, loops included (`sumq_total`). One free-surface step moves exactly DELT x (inflow - outfall flow) of water, measured as surface area times rise (`free_step_conserves`).'));
C.push(bullet('**The tables are sound.** Every area column rises strictly; the circular width column is exactly symmetric; the circular area column is symmetric to the fourth decimal in all but two pairs of rows (`anorm_strict`, `twnorm_circ_symmetric`, `anorm_circ_symmetric`). Against the exact circle the circular columns are within 0.0001 (area), 0.00005 (width) and 0.001 (radius). The tables came through OCR; a misread digit would most likely have broken one of these.'));
C.push(bullet('**Area never falls as depth rises**, in every tabulated shape, across cell boundaries (`tabArea_mono`), and stays between 0 and the full area (`tabArea_bounds`).'));
C.push(bullet('**The depth searches never divide by zero**, and DELTA lies in (0, 1] (`search_delta`).'));
C.push(bullet('**The submergence factor has no jumps** and never rises as a weir drowns (`submerge_joints`, `submerge_antitone`).'));
C.push(bullet('**One pass of the wet-well code keeps the well\'s account exact** in the dry, full and ordinary cases alike (`well_conserves`), and the well never ends a pass below empty or above its top stage (`well_bounds`).'));
C.push(bullet('**The run-length rule holds for every NTCYC**: the run is never shorter than asked, overruns by less than one pass, is exact only when MP divides NTCYC, and never stores more than 100 plot points (`stepsRun_ge`, `stepsRun_lt`, `stepsRun_eq_iff`, `passes_le_100`).'));

C.push(bullet('**Each step gets the exact volume under the hydrograph** (stage 2). The trapezoid of INFLOW 108 and 129 is exact on a straight line, a card falling inside a step is handled exactly, and over any run of steps the volumes add up with nothing lost between steps (`step_inflow_is_mean`, `step_inflow_across_card`, `run_volume_exact`).'));
C.push(bullet('**An orifice\'s pipe carries the orifice flow** (stage 2). Steady flow in a full pipe follows from the flow update itself, V^2 = g dH R^(4/3)/(ROUGH LEN) (`steady_flow`), and with the ROUGH of INDATA 398 and 739 that is Cd^2 2g dH to within two rounded constants (X3-18). The pipe is made long enough for a wave to take two time steps to cross it (`orifice_pipe_courant`).'));
C.push(bullet('**HEAD\'s case logic is sound** (stage 4). A pipe whose inverts sit at its junctions\' inverts is never given a critical section, whatever the flow, so DEPTHX is not consulted for it (`no_offset_never_critical`); a critical section needs a drop (`critDown_needs_drop`, `critUp_needs_drop`). Under positive flow the downstream junction\'s share of surface area runs from 0 to 1 without a step as its depth rises from the smaller to the larger of critical and normal depth (`down_share_no_step`), and the branch that divides by ABS(YNORM-YC) is entered only where FASNH is a fraction (`blend_range`). A dry pipe still gives each junction BMID x LEN / 2 of surface area, 313.52 ft2 for a 4-ft pipe 400 ft long, which is why a dry junction does not divide by zero at TRANSX 314 (`dry_share_pos`).'));

C.push(h1('Findings'));
C.push(table([700, 950, 4300, 3410], [
  ['No.', 'Grade', 'Finding', 'Evidence'],
  ['X3-1', 'Low', 'A submerged weir flows at a tenth of its free discharge with no head across it; in a whole model the reversal rule hides this', 'Lean; compiled BOUND; three decks'],
  ['X3-2', 'Low', 'The off-line pump\'s wet well is stepped again on every surcharge iteration', 'Lean; compiled BOUND; 171 decks'],
  ['X3-3', 'Medium', 'The surcharge test can pass with a junction far out of balance', 'Lean; 171 decks'],
  ['X3-4', 'Medium', 'The water the examples make appears in the surcharged steps; half to three quarters of it is conduit volume moved by surcharged heads', '7 examples; Lean'],
  ['X3-5', 'Low', 'Weirs and pumps are missing from SUMAL', 'Lean'],
  ['X3-6', 'Low', 'A tide-gated weir tests the invert of an unrelated junction', 'Reading'],
  ['X3-7', 'Info', 'The reset of a negative depth makes water', 'Lean; 171 decks'],
  ['X3-8', 'Info', 'A pipe that is empty, or exactly full, still has surface width', 'Lean; compiled HYDRAD'],
  ['X3-9', 'Info', 'A run of 99,999 steps runs 100,000', 'Lean'],
  ['X3-10', 'High', 'The reversal rule replaces a flow of any size by 0.001 cfs', 'Lean; 171 decks; SWMM 5.2.4'],
  ['X3-11', 'Info', 'A conduit held at normal flow still counts in SUMAL', 'Lean'],
  ['X3-12', 'Info', 'TOL is a plain mean; its starting value of 1 cfs rarely counts', 'Lean'],
  ['X3-13', 'Info', 'Four divisions that can meet a zero', 'Lean; reading'],
  ['X3-14', 'Info', 'Flow leaving a wet well up its inlet pipe is ignored; the well is not in the continuity check', 'Lean; reading'],
  ['X3-15', 'Info', 'Two rules for the water in a conduit', 'Lean'],
  ['X3-16', 'Info', 'The report totals outfall volume by a different rule from the junctions', 'Lean; 7 examples'],
  ['X3-17', 'Low', 'The surcharge tolerance has no floor', 'Lean; 171 decks'],
  ['X3-18', 'Info', 'Two rounded constants in the orifice\'s pipe', 'Lean'],
  ['X3-19', 'High', 'The surcharge iteration stops wherever its pass limit stops it; a tighter tolerance or more passes raises peak depths; SWMM 5.2.4 does the same', 'Lean; 164 decks; SWMM 5.2.4 on 164 models; hand calculation'],
  ['X3-20', 'Info', 'Under adverse flow the upstream junction\'s surface area steps', 'Lean'],
], { size: 18 }));
C.push(gap());

// ---- X3-1
C.push(h2('X3-1. A submerged weir flows with no head across it (Low)'));
C.push(...code(`  420 RATIO=(Y2-YCREST(I))/(Y1-YCREST(I))                               BOUND 128
      IF(RATIO.LE.0.95) GO TO 424                                       BOUND 133
      CONST=0.4-0.3*(RATIO-0.95)/0.05                                   BOUND 134
  430 QWEIR=CONST*COEF(I)*WLEN(I)*(Y1-YCREST(I))**1.5                   BOUND 143
  500 QP(LINK)=DIR*QWEIR                                                BOUND 154`));
C.push(body('The last piece of the submergence factor ends at 0.4 - 0.3 = 0.1 when the two levels are equal, not at 0 (`submerge_at_equal_levels`). With the same level on both sides the weir carries a tenth of its free discharge from its first junction to its second (`weir_flows_at_equal_levels`). Raise the second pool by any amount and the flow is the other way (`weir_sign_flips`). With water above the crest on both sides the flow is never zero (`weir_never_at_rest`): two pools joined by a weir cannot come to rest.'));
C.push(body('**Engine.** BOUND called directly: crest 2 ft, length 3 ft, coefficient 3.0, both depths 5.000 ft: Q = +4.677 cfs, which is 0.1 x 46.765. With the second depth at 5.001 ft: -4.772 cfs. At 4.999 ft: +4.770 cfs. The Lean factor and the compiled factor agree at all seven level pairs tried.'));
C.push(...fig('weir.png', 6.3, 'Figure 1. Left: the submergence factor as coded. Right: the weir flow against the level difference; line from the Lean model, points from the compiled BOUND. The flow jumps from -4.77 to +4.68 cfs across zero difference.'));
C.push(body(`**How often.** In the 164 SWMM 4 decks, two ever evaluate a submerged weir (${S.sweep4.weir.map(w => w[0] + ', ' + n(w[1]) + ' times').join('; ')}) and one evaluation in all has a level ratio above 0.95. None of the seven manual examples does.`));
C.push(body('**In a whole model (stage 2).** Two tanks of 1,000 ft2, both 5 ft deep, joined by a weir with its crest at 2 ft, no inflow and no outlet (`engine/decks/two_tanks.dat`). At the half step BOUND gives the weir +4.68 cfs. That tips the half-step levels, so at the full step BOUND gives a flow the other way, and the reversal rule of X3-10 replaces it by -0.001 cfs (`weir_pinned_by_reversal_rule`). The report shows the weir at -0.00 cfs at all 100 printed cycles and both tanks at 5.00 ft: one defect hides the other. In the trial engine without the reversal rule the weir carries +5 and -5 cfs in turn, changing sign at 99 of 99 printed cycles, with the two levels staying within 0.01 ft. Controls: with both tanks below the crest the weir flow is zero in both engines; started at 6 ft and 4 ft the tanks settle to 5.00 ft and then behave as above. Hence Low: as printed the wrong factor costs nothing here, but it is waiting for anyone who changes the rule.'));
C.push(...fig('tanks.png', 4.9, 'Figure 2. Weir flow between two level tanks, whole-model runs: the as-printed engine and the trial engine without TRANSX 258 and 288.'));

// ---- X3-2
C.push(h2('X3-2. The wet well is stepped again on every surcharge iteration (Low)'));
C.push(...code(`  711 IF(IT) 715,715,712                                                BOUND 175
  712 IF(Y(JUP).GT.0.96*(ZCROWN(JUP)-Z(JUP))) GO TO 715                 BOUND 176
      IF(Y(J1).LE.0.96*(ZCROWN(J1)-Z(J1))) GO TO 900                    BOUND 177
  715 IF(QINJ.LT.0.) QINJ=0.                                            BOUND 178
      VWELL(I)=VWELL(I)+QINJ*DELT2                                      BOUND 182`));
C.push(body('TRANSX calls BOUND at the half step and at the full step, and the full-step call sits inside the iteration loop. When the junction above the well\'s inlet pipe is surcharged, lines 178-214 run again on every iteration, and each pass adds QINJ x DELT2 to the well and pumps another DELT2 out of it. A time step is two passes. With k iterations the well is moved by k extra passes (`iteration_surplus`).'));
C.push(body('**Lean and engine, the same case.** A well holding 100 ft3, 12 cfs coming in, 2 cfs pumped, DELT2 = 10 s. After the half step and the full step: 300 ft3, which is right for 20 seconds. After three iterations: 600 ft3 at the end of the same 20 seconds. The compiled BOUND gives 200, 300, 400, 500, 600; the Lean `wellPasses` gives the same. With the junction above not surcharged the compiled BOUND stays at 300.'));
C.push(...fig('well.png', 4.9, 'Figure 3. Wet well volume after each call of the compiled BOUND within one time step. The Lean model gives the same five numbers.'));
C.push(body(`**How much it matters in the decks in hand: not at all.** Example 6 of the manual, the off-line pump example, makes ${n(S.sweep7.pumpit[0][1])} such extra passes, which add 766,663 ft3 to the well's books in a run whose whole inflow is 1,458,000 ft3. But the well is full (pinned at its top stage) at those times, so a repeat changes nothing. A trial patch that puts the well back to its value at the start of the full-step pass before each repeat (\`engine/well_iter.patch.py\`, three lines) leaves all seven examples and all 164 SWMM 4 decks byte-identical. The defect acts only when the well is between empty and full while the junction above is surcharged and iterating. Hence Low.`));

// ---- X3-3
C.push(h2('X3-3. The surcharge test can pass with a junction far out of balance (Medium)'));
C.push(...code(`      IF(YT(J)-YCROWN) 480,480,500                                      TRANSX 308
  480 IF(IT) 490,490,560                                                TRANSX 311
      IF(Y(J).LT.YCROWN) Y(J)=YCROWN-0.001                              TRANSX 332
      IF((Y(J)+Z(J)).LT.GRELEV(J)) ERROR=ERROR+SUMQS(J)                 TRANSX 335
      IF(ABS(ERROR)-TOL) 565,565,561                                    TRANSX 338
      YT(J)=Y(J)                                                        TRANSX 344`));
C.push(body('Two things combine. **First**, ERROR adds the junctions\' imbalances with their signs. It therefore equals the inflow to the surcharged area less the flow out of it, whatever the flows inside (`error_is_net`). Two surcharged junctions joined by a conduit carrying any flow q at all, one short by q and one over by q, give ERROR exactly zero (`error_blind`). The report calls it the "flow differential in surcharged area", and that is what it is; it is not a test of each junction.'));
C.push(body('**Second**, a junction whose corrected head falls below YCROWN during the iteration is set to YCROWN - 0.001 (line 332). On the next pass its YT is that value, line 308 sends it to 480, and because IT > 0 line 311 sends it straight to 560. It keeps its head and adds nothing to ERROR, whatever its imbalance (`dropped_junction_is_skipped`). In the first pass of a step the same junction would have taken the free-surface formula and stored the water (`first_pass_stores`).'));
C.push(body(`**Engine.** Example 6, cycle 566: after 22 iterations the test passes with ERROR = 0.000 cfs against TOL = 1.898 cfs, while junction 82309, held at 5.951 ft (0.96 of its crown less 0.001), is out of balance by -98.65 cfs. Over the 20-second step that is 1,973 ft3. Example 1, cycle 569: ERROR = -0.19 cfs, TOL = 2.07, junction 80608 out by -13.23 cfs.`));
C.push(table([2600, 1700, 1900, 1900, 1260], [
  ['', 'Steps with a surcharged junction', 'Passed, a junction above TOL', 'Stopped at 30 iterations, not passed', 'Decks with the first; the second'],
  ['7 manual examples', n(S.sweep7.sursteps), n(S.sweep7.blind_steps), n(S.sweep7.limit_steps), `${S.sweep7.blind_decks}; ${S.sweep7.limit_decks} of 7`],
  ['164 SWMM 4 decks', n(S.sweep4.sursteps), n(S.sweep4.blind_steps), n(S.sweep4.limit_steps), `${S.sweep4.blind_decks}; ${S.sweep4.limit_decks} of ${S.sweep4.with_surcharge}`],
], { right: [1, 2, 3], size: 18 }));
C.push(...fig('steps.png', 5.6, `Figure 4. Accepted time steps that had a surcharged junction, by how the iteration ended. In the SWMM 4 decks ${(S.sweep4.limit_steps / S.sweep4.sursteps * 100).toFixed(0)} % of such steps stop at the 30-iteration limit of TRANSX 340 with the test not passed.`));
C.push(body(`The largest imbalance on a step that passed, in the SWMM 4 decks: ${S.worst4[0][0].toFixed(0)} cfs in ${S.worst4[0][1]}, with ERROR = ${S.worst4[0][2].toFixed(2)} and TOL = ${S.worst4[0][3].toFixed(2)} cfs. EXAM57 is one of the two decks whose storage-junction drift the workbench could not explain. Stage 2 followed it up: see X3-10.`));

// ---- X3-4
C.push(h2('X3-4. The water the examples make appears in the surcharged steps (Medium)'));
C.push(body('All seven manual examples print a negative continuity error, -0.29 to -1.08 %: more water leaves than enters. To see where, the instrumented TRANSX measures, step by step, the change in the water held (conduit area from HEAD times length, plus storage and wet wells) less (inflow - outfall flow - flooding) x DELT, and adds it up separately for steps that end with a surcharged junction and steps that do not.'));
C.push(table([1500, 1200, 1900, 1700, 1700, 1360], [
  ['As printed', 'Report, %', 'Report, as ft3 made', 'Appeared in surcharged steps, ft3', 'Appeared in free steps, ft3', 'Unplaced at surcharged junctions, ft3'],
  ...S.ex7.map(r => [r.ex, r.cont, n(r.rep), n(r.sur), r.ex === 'Example 2' ? '(tide)' : n(r.free), n(-r.resid)]),
], { right: [1, 2, 3, 4, 5], size: 18 }));
C.push(gap());
C.push(...fig('budget.png', 6.1, 'Figure 5. Water appearing during the run, as-printed build, inflow 1,458,000 ft3 in every example. Example 2\'s free-surface bar is left out: its outfall is tidal, and 108,699 ft3 of tide water stands in the outfall pipe, which the report also leaves out of its count (TRANSX 464-468).'));
C.push(body('In Examples 1, 4, 6 and 7 the surcharged steps account for 87 to 105 % of the report\'s figure and the free-surface steps for almost none of it. The two columns together come to between 80 and 94 % of the report\'s figure; they need not match it exactly, because the report measures the water left by a different rule (X3-15) and the last step is not counted here.'));
C.push(body('**Where it comes from (stage 2).** Two parts were measured in the instrumented engine. The first is the conduit volume that moves because surcharged junctions change head: at each accepted step, the volume with every junction at its new head, less the volume with the surcharged junctions put back to their old heads. A surcharged junction has no storage term, so nothing pays for that volume. The mechanism is proved for a rectangle: the area in the middle of a conduit depends on the mean of its two end depths (HEAD 58), so when a surcharged end\'s head rises the pipe gains W x d x LEN / 4 (`surcharged_end_fills_pipe`). The second part is the imbalance left at surcharged junctions when a step is accepted (X3-3).'));
C.push(table([1700, 1900, 1900, 1900, 1960], [
  ['As printed', 'Appeared in surcharged steps, ft3', 'Moved by surcharged heads, ft3', 'Left at surcharged junctions, ft3', 'The two as a share of the first'],
  ...S.split7.map(r => [r.ex, n(r.sur), n(r.survol), n(r.resid), Math.round((r.survol + r.resid) / r.sur * 100) + ' %']),
], { right: [1, 2, 3, 4], size: 18 }));
C.push(gap());
C.push(...fig('split.png', 6.0, 'Figure 6. The water that appears in surcharged steps (black line) and the two measured parts of it.'));
C.push(body('In Examples 1, 4, 5, 6 and 7 surcharged heads moving conduit volume account for 49 to 73 % of the water that appears in surcharged steps, and the two parts together for 65 to 76 %. A free-surface step conserves water exactly in the measure the code itself uses (`free_step_conserves`), so the free steps should make none, and they make little.'));
C.push(body('**What is not shown.** The remaining quarter to a third. And the bugs-fixed build reaches a similar net figure by a different route (Example 1: +46,458 ft3 in surcharged steps and -34,992 ft3 in free steps, net 11,466 against the 11,757 of its report); that difference between the builds is unexplained.'));

// ---- X3-5 .. 16
C.push(h2('X3-5. Weirs and pumps are missing from SUMAL (Low)'));
C.push(body('BOUND sets the flow of weirs and pumps, and TRANSX 284-295 adds those flows to SUMQ and SUMQS, but nothing adds their change with head to SUMAL. At a surcharged junction with a weir whose flow rises w cfs per foot, the correction computed from the conduits alone leaves -w/SUMAL of the imbalance: the sign flips, and if the weir is more sensitive than the pipes the imbalance grows (`weir_residual`). With the weir\'s slope in the divisor the linear model is solved in one step (`weir_fixed`). This is the cause the SWMM 4 findings traced for an overflow weir at a surcharged junction in SWMM 4.4H; it is in the 1981 code from the start. **Not yet run in the engine**: Example 4 has a weir at junction 82309, which surcharges, and takes 141 iterations against Example 1\'s 137.'));

C.push(h2('X3-6. A tide-gated weir tests the invert of an unrelated junction (Low, reading)'));
C.push(...code(`      IF((YCREST(I)+Z(J)+HEADW).LE.HTIDE) GO TO 480                     BOUND 123`));
C.push(body('Nothing in the weir loop (BOUND 76-155) sets J. The weir\'s own junctions are J1 and J2. J is last set by the storage loop above (line 54) or, from the previous call, by the outfall loops below (lines 241 and 258). So for weir types 2 and 4 the test for the tide standing above the weir uses the invert of whichever junction J was left at. No deck in hand has a tide-gated weir.'));

C.push(h2('X3-7. The reset of a negative depth makes water (Info)'));
C.push(body(`\`IF(Y(J).LT.0.) Y(J)=0.\` (TRANSX 316) never lowers a depth, and when it acts the junction holds AS x |Y| more water than the flows gave it (\`clamp0_water\`). The workbench already lists this as left as printed. Measured: it acts in 2 of the 7 examples (5 times for 333 ft3 in Example 3, 7 times for 115 ft3 in Example 7, against a report figure of 5,249 and 15,163 ft3) and in ${S.sweep4.clamp_decks} of the 164 SWMM 4 decks. It is a small part of the continuity error in the examples.`));

C.push(h2('X3-8. A pipe that is empty, or exactly full, still has surface width (Info)'));
C.push(...code(`      IF(FDEPTH-1.) 140,140,160                                         HYDRAD 25
  140 I=1+IFIX(FDEPTH/0.04)                                             HYDRAD 28
      WIDTH = WIDE(N)*(TWNORM(I,NTYPE)+(TWNORM(I+1,NTYPE)-TWNORM(I,NTYPE HYDRAD 30
  160 WIDTH = 0.                                                        HYDRAD 39`));
C.push(body('Rows 1 and 2 of every width column are equal, and so are rows 25 and 26 (`twnorm_end_rows`); no width entry is zero (`twnorm_pos`). A 4-ft circular pipe has 1.5676 ft of surface width at zero depth and at exactly full depth, and none one step above full (`width_above_full`). The compiled HYDRAD returns 1.56760 at depths 0 and 4.000 ft and 0 at 4.010 ft. At exactly full depth line 25 takes the table branch, I is 26, and line 30 reads row 27, one past the end of the column; DELTA is exactly 0 there, so the stray value is multiplied by zero (`full_depth_cell`, `interp_ignores_next_row`).'));
C.push(...fig('width.png', 4.9, 'Figure 7. The circular surface-width column against the circle. The end rows hold the width at 0.04 and 0.96 of the diameter. Above full depth HYDRAD returns zero.'));

C.push(h2('X3-9. A run of 99,999 steps runs 100,000 (Info)'));
C.push(body('The run-length rule found in the workbench (v1.4.0) is now proved for every NTCYC. One consequence: NTCYC = 99,999 gives MP = 1,000 and 100 passes, 100,000 steps (`stepsRun 99999 = 100000`), one more than the five-column cycle counter can print. All seven manual examples ask for 1,440 steps and run 1,440; 16 of the 164 SWMM 4 decks run longer than their card.'));

C.push(h2('X3-10. The reversal rule replaces a flow of any size by 0.001 cfs (High)'));
C.push(...code(`C******** DO NOT ALLOW A FLOW REVERSAL IN ONE TIME STEP
      DIRQT=SIGN(1.,QT(N))                                              TRANSX 256
      DIRQ=SIGN(1.,Q(N))                                                TRANSX 257
      IF(DIRQT/DIRQ.LT.0.) Q(N)=0.001*DIRQ                              TRANSX 258`));
C.push(body('When the half-step and full-step flows of a link have opposite signs, the full-step flow becomes 0.001 cfs in its own, new, direction (`noReversal_spec`). The comment says a reversal is not allowed; what the line does is keep the new direction and throw the size away. Whatever the flow was, 0.001 cfs is left (`noReversal_any_size`), and the junction sums lose the rest (`noReversal_removes`). The same line is applied to weirs, pumps and outfalls at TRANSX 288. SIGN(1., 0.) is +1, so a half-step flow of exactly zero counts as forward. Stage 1 listed this as Info; stage 2 found what it does in a run.'));
C.push(body(`**EXAM57.** Stage 1 met its largest imbalance in this deck: a storage junction with surface inflow at the head of six 5-ft pipes, flat and adverse, steady inflow 107 cfs, DELT 10 s. As printed, the rule acts ${n(S.exam57.fired)} times, on flows of up to ${n(Math.round(S.exam57.max_cfs))} cfs. The flow-time it removes, ${n(S.exam57.rev_ft3)} ft3, is more than the run's whole inflow of ${n(S.exam57.inflow_ft3)} ft3. A conduit carrying 92.85 cfs at one step carries 0.001 cfs at the next. The largest conduit flow in the report is 426 cfs, four times the inflow, and the depth at junction 10001 reaches 43.48 ft.`));
C.push(body('A hand estimate of the steady state (critical depth at the head of the steep last pipe, Manning friction above it; `engine/exam57_hand.py`) gives 6.1 to 8.9 ft, and EPA SWMM 5.2.4, run for stage 3, gives 6.75 ft. With lines 258 and 288 taken out and nothing else changed (`engine/no_reversal.patch.py`), the depth reaches 9.22 ft as printed and 8.12 ft with the bugs fixed, and the largest flow is 154 cfs. This is the storage-junction drift of EXAM57 that the workbench could not explain. The other such deck, SWMM4_EXAM59, reaches 67.62 ft at junction 10001 where SWMM 5 gives 52.44 ft; it is the same in all four engines, so neither the rule nor the ten fixes is its cause. Stage 4 found it: the surcharge tolerance (X3-19).'));
C.push(...fig('exam57.png', 5.0, 'Figure 8. EXAM57, largest depth at the storage junction at the head of the system, in four engines.'));
C.push(body(`**The 171 decks.** In the seven manual examples the rule acts in ${S.rev7.fired_decks} (${S.rev7.firings} times, never on more than ${S.rev7.max_cfs.toFixed(2)} cfs) and no peak depth moves by 0.1 ft without it. In the 164 SWMM 4 decks it acts in ${S.rev4.fired_decks} (${n(S.rev4.firings)} times), and in ${S.rev4.ge10} of them on a flow of 10 cfs or more. Without it ${S.rev4.changed} reports change; some junction's largest depth moves by 0.1 ft or more in ${S.rev4.moved01} decks and by a foot or more in ${S.rev4.moved1}.`));
C.push(body(`**What taking the rule out does.** Of those ${S.rev4.moved1} decks the depth is lower without the rule in ${S.rev4.lower1} and higher in ${S.rev4.higher1}; the continuity error is smaller in ${S.rev4.cont_better} of the ${S.rev4.changed} changed decks and larger in ${S.rev4.cont_worse}. Those counts say that results move, not which way is right. Stage 3 supplies the direction.`));
C.push(body(`**A correction to version 0.2.0.** That version said "Taking the rule out is not a fix" and gave EXAM68 as the case against: 7.06 ft at junction 10001 with the rule, 60 ft and an 87 % continuity error without. SWMM 5 gives 22.42 ft there. As printed, EXAM68 is wrong both ways, 15 ft low with the rule and 38 ft high without it. With the ten bugs fixed it gives 22.26 ft with the rule or without it, within 0.16 ft of SWMM 5. EXAM68 was showing the listing's other defects, not a need for the rule.`));
C.push(body(`**Against SWMM 5, with the bugs fixed.** Without the rule ${P.closer} of the 164 decks come closer to SWMM 5 (${P.closer1} of them by a foot or more), ${P.same} do not move, and ${P.further} go further away (${P.further1} by a foot or more, the largest ${P.worst_further.toFixed(2)} ft in ${R4.further[0][0]}). The mean over the decks of the largest difference falls from ${R4.eng.fixed.mean_worst.toFixed(2)} to ${R4.eng.norev_fixed.mean_worst.toFixed(2)} ft. So the evidence now favours taking the rule out, on the bugs-fixed build. It is still a trial engine: ${P.further} decks move the wrong way, which says the rule damps something in them, and this work does not offer a replacement.`));
C.push(body(`**Other forms of the rule (stage 4).** SWMM 5 still carries the line, in another place. In \`dwflow.c\` it follows an under-relaxation between two iterations of the same time step:`));
C.push(...code(`    if ( steps > 0 )
    {
        q = (1.0 - omega) * qLast + omega * q;
        if ( q * qLast < 0.0 ) q = 0.001 * SGN(q);
    }                                                        dwflow.c 263-267`));
C.push(body(`With omega = 0.5 that acts only when the new flow is opposite and larger than the old one (\`relaxed_reverses_iff\`), so on fewer inputs than the 1981 line (\`swmm5_acts_less\`), and more iterations follow it. A reversal from +100 to -80 cfs leaves -0.001 cfs in EXTRAN III and +10 cfs in SWMM 5. Seven forms of the conduit line (TRANSX 258) were built on the bugs-fixed engine and scored against SWMM 5 over the 164 decks (\`engine/reversal_variants.py\`); the figures are the mean of the largest difference and the decks moved toward and away from SWMM 5.`));
C.push(table([4300, 1500, 1780, 1780], [
  ['Conduit line, TRANSX 258', 'Mean, ft', 'Decks closer', 'Decks further'],
  ['As listed: 0.001 cfs on any reversal', RF.kk.mean.toFixed(2), '0', '0'],
  ['Removed', RF.rk.mean.toFixed(2), String(RF.rk.closer), String(RF.rk.further)],
  ['0.001 cfs only if the new flow is the smaller', RF.tk.mean.toFixed(2) + ' *', String(RF.tk.closer), String(RF.tk.further)],
  ['Halve the new flow on a reversal', RF.hk.mean.toFixed(2) + ' *', String(RF.hk.closer), String(RF.hk.further)],
  ['Mean of the two flows on a reversal', RF.ak.mean.toFixed(2) + ' *', String(RF.ak.closer), String(RF.ak.further)],
  ['Test against the flow at the start of the step', RF.ok.mean.toFixed(2), String(RF.ok.closer), String(RF.ok.further)],
  ['SWMM 5\'s two lines in place of the listing\'s', RF.sk.mean.toFixed(2), String(RF.sk.closer), String(RF.sk.further)],
], { size: 19 }));
C.push(body(`* ${RF.tk.overflow}, ${RF.hk.overflow} and ${RF.ak.overflow} decks print depths that overflow with these forms and are left out of their rows. None of the six does better than taking the line out. SWMM 5's own form does worst: without the iterations that follow it in SWMM 5 it is only a weaker discard. The same line for weirs, orifices, pumps and outfalls (TRANSX 288) hardly matters: with the conduit line kept, removing it changes one deck in 164. The ${RF.rk.further} decks that move away without the conduit line are steep-pipe decks (${S.rule.further_rk[0][0]} by ${S.rule.further_rk[0][1].toFixed(2)} ft, ${S.rule.further_rk[1][0]} by ${S.rule.further_rk[1][1].toFixed(2)} ft), where the peak without the rule is a higher depth at a junction on the steep reach.`));
C.push(...fig('revsweep.png', 4.1, 'Figure 9. The 47 SWMM 4 decks in which some junction\'s largest depth moves by 0.1 ft or more when the reversal rule is taken out. Each point is the junction that moves most.'));

C.push(h2('X3-11. A conduit held at normal flow still counts in SUMAL (Info)'));
C.push(body('When TRANSX 159-160 replace a flow by QNORM, which is built from the upstream end alone, the flow no longer changes with the downstream head (`limited_flow_ignores_downstream_head`), yet label 101 adds the same DQDH to both junctions\' SUMAL. The divisor is then too large and the correction too small: on the safe side.'));

C.push(h2('X3-12. TOL is a plain mean (Info)'));
C.push(body('TRANSX 224 keeps a running mean; the result is the plain mean of the surcharged junctions\' QAVE (`tol_is_mean`). The starting value TOL = 1. is multiplied by NSUR - 1 = 0 at the first junction and never counts. It is the tolerance only when no junction was surcharged at the half step and one is at the full step.'));

C.push(h2('X3-13. Four divisions that can meet a zero (Info)'));
C.push(bullet('**HEAD 53**, `FASNH=(YNH-Y2)/ABS(YNORM-YC)`: zero over zero when YC = YNORM exactly. Otherwise FASNH lies between 0 and 1 (`fasnh_range`).'));
C.push(bullet('**TRANSX 330**, `CORR*SUMQS(J)/DENOM`: DENOM is SUMAL above 1.25 YCROWN, and SUMAL is zero at a surcharged junction joined only to weirs and pumps (X3-5).'));
C.push(bullet('**TRANSX 223**, `QAVE=SURTOL*QAVE/K`: K is the number of links at the junction; zero for a junction with none.'));
C.push(bullet('**OUTPUT 62**, `.../SUMQIN`: a run with no inflow. The workbench has seen this print asterisks.'));

C.push(h2('X3-14. The wet well and backflow (Info)'));
C.push(body('BOUND 178 turns a flow leaving the well up its inlet pipe into no flow, so the well\'s volume does not fall although the pipe carries water away (`well_ignores_backflow`). By reading: the volume left in the system (TRANSX 456-474) counts storage units and conduits and not VWELL, in both builds. All seven examples end with an empty well, so nothing is lost there.'));

C.push(h2('X3-15. Two rules for the water in a conduit (Info)'));
C.push(body('The flow equation uses AREA = 0.25 (ANL + 2 AMID + ANH) (HEAD 129); the volume left at the end uses 0.5 (ANH + ANL) (TRANSX 473). They differ by LEN (ANL + ANH - 2 AMID)/4 (`vol_rules_differ`), which is zero for a rectangle (`vol_rules_agree_rect`) and not otherwise: a trapezoid 1 ft deep at one end and 3 ft at the other, 100 ft long, holds 900 ft3 by one rule and 850 by the other. The surface area HEAD gives the two junctions adds up to the 1-2-1 rule (`as_shares_sum`), so the junction equations and the report measure the same water differently.'));

C.push(h2('X3-16. Outfall volume is totalled by a different rule (Info)'));
C.push(body('The junction equations use the mean of the old and new flow; the report\'s outflow total uses the new flow alone (TRANSX 364). The two totals differ by half a step of (first flow - last flow), whatever happens in between, and the difference does not grow with the run (`outfall_bookkeeping`). Measured in the instrumented engine for Example 1: -8.7516 ft3 by summing step by step, -8.7516 ft3 by the formula.'));

C.push(h2('X3-17. The surcharge tolerance has no floor (Low)'));
C.push(...code(`      QAVE=SURTOL*QAVE/K                                                TRANSX 223
      TOL=(TOL*(NSUR-1)+QAVE)/NSUR                                      TRANSX 224
      IF(ABS(ERROR)-TOL) 565,565,561                                    TRANSX 338`));
C.push(body(`TOL is SURTOL times the mean flow in the surcharged junctions' own conduits, taken from the flows of the step before (\`tol_is_mean\`). Where those conduits carry no flow the tolerance is zero (\`tol_zero_of_zero_flows\`), and against a zero tolerance the test passes only if ERROR is exactly zero (\`zero_tol_needs_exact_zero\`), so the iteration runs to its limit however small the error. In the 164 SWMM 4 decks TOL is below 0.01 cfs on ${n(S.rev4.tolz_steps)} of the ${n(S.rev4.sursteps)} steps that have a surcharged junction, in ${S.rev4.tolz_decks} decks, and ${n(S.rev4.tolz_limit)} of the ${n(S.rev4.limit)} steps that stop at the 30-iteration limit are among them: ${(S.rev4.tolz_limit / S.rev4.limit * 100).toFixed(0)} %. So the red part of Figure 4 is almost all of this kind: not a failure to converge but a tolerance too small to meet. None of the seven manual examples has such a step. The reversal rule feeds it: a flow that X3-10 has set to 0.001 cfs is the next step's basis for TOL (EXAM57: 17 such steps, 14 of them at the limit).`));

C.push(h2('X3-18. Two rounded constants in the orifice\'s pipe (Info)'));
C.push(...code(`      ROUGH(N)=1.49*RFULL(N)**.67/(CORIF(I)*SQRT(LEN(N)*64.4))          INDATA 398
 1820 ROUGH(N)=32.2*ROUGH(N)**2/2.208                                   INDATA 739`));
C.push(body('INDATA turns an orifice into a pipe whose friction is to give the orifice equation. With that ROUGH the steady velocity satisfies V^2 = Cd^2 x 2g x dH x (2.208 / 1.49^2) x (R^1.33333 / R^1.34) (`orifice_pipe_velocity`). The orifice equation has neither of the last two factors. The first is 0.99455: line 398 uses 1.49 where line 739 divides by 2.208, the square of 1.486. The second comes from the exponent .67 against the 1.33333 of TRANSX 148. Together they put the pipe\'s flow within about 0.5 % of the orifice\'s for orifice diameters from 0.4 to 8 ft. By reading: the pipe is at least 200 ft long with the orifice\'s area, so it holds water and has inertia that an orifice does not; it is left out of the junctions\' surface area (HEAD 63).'));

C.push(h2('X3-19. The surcharge iteration stops wherever its pass limit stops it (High)'));
C.push(...code(`  500 DENOM=SUMAL(J)                                                    TRANSX 324
      CORR=1.00                                                         TRANSX 327
      IF(NCHAN(J,2).EQ.0) CORR=0.60                                     TRANSX 329
      Y(J)=YT(J)+CORR*SUMQS(J)/DENOM                                    TRANSX 330
      IF((Y(J)+Z(J)).LT.GRELEV(J)) ERROR=ERROR+SUMQS(J)                 TRANSX 335
      IF(ABS(ERROR)-TOL) 565,565,561                                    TRANSX 338
  561 IT=IT+1                                                           TRANSX 339
      IF(IT-30)562,562,564                                              TRANSX 340
  562 DO 563 J=1,NJ                                                     TRANSX 342
      YT(J)=Y(J)                                                        TRANSX 344`));
C.push(body(`**What happens.** Each pass recomputes the conduits that touch a surcharged junction and then moves each surcharged junction by its own imbalance alone, SUMQS over its own SUMAL (a Jacobi step). Stage 4 found that EXAM59's peak depth rises from 52.14 to 67.62 ft when SURTOL is tightened from 0.5 to 0.05. A copy of TRANSX that prints every pass (\`engine/trace.patch.py\`, which changes no result) shows the jump at cycles 1536-1538, as the six 6-ft pipes go full. On the first of those steps ERROR is ${TC.c1536_p0[0].toFixed(2)} cfs, against a TOL of ${TC.tol.toFixed(2)} cfs. Each pass lifts every surcharged junction about 0.5 ft. All of them rise together, so the head differences inside the surcharged run, and the flows that depend on them, barely change, and after 30 passes ERROR is still ${TC.c1536_p30[0].toFixed(2)} cfs. The step is accepted at the limit with the depth at 10001 gone from ${TC.c1536_p0[1].toFixed(2)} to ${TC.c1536_p30[1].toFixed(2)} ft; two steps later it is ${TC.c1538_p30[1].toFixed(2)} ft (\`engine/stage5_trace.tsv\`). Only the outlet of the surcharged run, a 2.95-ft pipe, can take the extra water, and it responds to a rise in head with inertia, so the heads overshoot.`));
C.push(body(`**The pass limit decides the answer.** The bugs-fixed build reads ITMAX from card 3; with SURTOL at 0.05 and ITMAX varied (\`engine/exam59_passes.py\`), and EPA SWMM 5.2.4 run with MAX_TRIALS varied:`));
C.push(table([2400, 1100, 1100, 1100, 1100, 1100, 1100, 1100, 1100], [
  ['Passes allowed', '1', '2', '4', '8', '15', '30', '60', '100'],
  ['EXTRAN III, ft', ...S.e59p.filter(e => e.program === 'EXTRAN III').map(e => (+e.depth_10001).toFixed(2))],
  ['SWMM 5.2.4, 2.5 s, ft', ...S.e59p.filter(e => e.program !== 'EXTRAN III' && e.step_s === '2.5').map(e => (+e.depth_10001).toFixed(2))],
  ['SWMM 5.2.4, 0.5 s, ft', ...S.e59p.filter(e => e.program !== 'EXTRAN III' && e.step_s === '0.5').map(e => (+e.depth_10001).toFixed(2))],
], { size: 18 }));
C.push(body('The steady depth at the 108-cfs plateau, worked by hand with every pipe full and Manning friction (`engine/exam59_steady.py`), is 52.13 ft at 10001, and both programs\' plateau depths match the hand figure at every junction to within 0.02 ft (EXTRAN III) and 0.31 ft (SWMM 5). Each pipe of 2.95 ft loses 14.34 ft in 500 ft and each 6-ft pipe 0.325 ft. Any peak above 52.13 is the transient of the pipes going full. With one pass SWMM 5 does not converge (60.9 % continuity error); from 2 to 8 passes both programs give the plateau as the peak; from 15 passes up the peak climbs with the limit and does not settle. With a 0.5-s step SWMM 5 reaches the ground at 182 ft. A shorter step is meant to be more accurate; here it lets more passes act on the same transient.'));
C.push(body(`**In Lean** (\`Iteration.lean\`), with the smallest model that shows it: two surcharged junctions in a chain, inflow I into the first, conductance a between them and b to the outlet. ERROR depends on the outlet flow alone (\`err_is_inflow_minus_outlet\`). Raising both heads together leaves the first junction's imbalance unchanged and lowers the second's only by b times the rise (\`uniform_rise\`). One pass keeps at least the fraction a/(a+b) of ERROR (\`err_keeps_fraction\`), so when the outlet conductance is small beside the conductance inside the run, ERROR hardly falls and the heads keep moving. With I = 10 cfs, a = 99 and b = 1 the steady head at the second junction is 10 ft; after 8 passes it has risen 0.27 ft, after 30 passes 1.05 ft, after 100 passes 3.12 ft, and ERROR is still 9.73, 8.95 and 6.88 cfs. The model has no inertia, so it shows why the step depends on the pass limit but not the overshoot; the overshoot is measured.`));
C.push(body(`**Across the decks.** Each of the 164 SWMM 4 decks was run on the bugs-fixed build with ITMAX forced to 8, 30 and 100 (\`engine/stage5_itmax.tsv\`; six decks carry another value on their cards). Against 30 passes, 8 passes moves ${IM.i8.closer} decks closer to SWMM 5 (${IM.i8.closer1} by a foot or more) and ${IM.i8.further} further (none by a foot), and the mean largest difference falls from ${IM.mean30.toFixed(2)} to ${IM.i8.mean.toFixed(2)} ft. At 100 passes ${IM.i100.further} decks go further (${IM.i100.further1} by a foot or more) and the mean rises to ${IM.i100.mean.toFixed(2)} ft. EXAM57, the deck of X3-10, has ITMAX 10 on its card: with the bugs fixed it peaks at 15.39 ft with 8 passes, 17.87 ft with 10, 43.48 ft with 30 (the value the as-printed build, which fixes the limit at 30, gives) and 117.77 ft with 100; SWMM 5 gives 6.75 ft. So EXAM57 has two causes, the reversal rule and the pass limit.`));
C.push(body(`**SWMM 5.2.4 has it too.** Its surcharge method is the same algorithm (\`dynwave.c\`, setNodeDepth):`));
C.push(...code(`        corr = 1.0;
        if ( Node[i].degree < 0 ) corr = 0.6;
        denom = Xnode[i].sumdqdh;
        ...
        else dy = corr * dQ / denom;
        yNew = yLast + dy;                                   dynwave.c 719-735`));
C.push(body(`Every one of the 164 SWMM 5 models was run at MAX_TRIALS 8 (the default), 30 and 100 with nothing else changed (\`engine/trials_sweep.py\`, \`engine/stage5_swmm_trials.tsv\`). From 8 to 100 trials some node's peak depth moves 0.1 ft or more in ${TR.ge01} models, a foot or more in ${TR.ge1} (${TR.up1} up, ${TR.down1} down) and 5 ft or more in ${TR.ge5}; from 8 to 30 trials a foot or more in ${TR.ge1_30}. A SWMM 5 user who raises MAX_TRIALS to tighten a surcharged run can get a higher peak, not a more accurate one.`));
C.push(body('**What this does not show.** The fault is shown in EXAM59 pass by pass and measured over the decks; the Lean model is linear and has no inertia. Whether a fully converged step would give the right peak was not settled: neither program converges in 100 passes during this transient. The stage 3 comparison scored EXTRAN III against SWMM 5 at 8 trials; part of the agreement found there is two programs stopping their iterations at similar places. The SURTOL table of stage 4 is kept below; it is the same fault seen through the tolerance.'));
C.push(table([1800, 2500, 2500, 2560], [
  ['SURTOL', 'Depth at 10001, ft', 'Continuity error, %', 'Surcharge iterations in the run'],
  ...E59.map(e => [e.surtol, e.fixed_depth, e.fixed_cont, n(+e.iterations)]),
], { size: 19 }));
C.push(...fig('stage5.png', 6.5, 'Figure 12. Left: EXAM59 against the passes allowed in a step, in both programs. Middle: every pass of cycles 1536-1538 (SURTOL 0.05, ITMAX 30). Right: 164 SWMM 5 models, the change in peak depth from 8 to 100 trials.'));
C.push(body(`**The time step does not cure it (stage 6).** A shorter step should approach the true answer. In EXAM59 it moves away from it in both programs (\`engine/exam59_grid.py\`, \`engine/stage6_exam59_grid.tsv\`; NTCYC scaled to keep three hours). EXTRAN III, bugs fixed, SURTOL 0.05, largest depth at 10001 in ft:`));
C.push(table([2400, 1740, 1740, 1740, 1740], [
  ['DELT \\ ITMAX', '1', '8', '30', '100'],
  ...['2.5', '1.25', '.625'].map(dt => [(dt === '.625' ? '0.625' : dt) + ' s, no storage', ...G59.filter(e => e.engine === 'a0' && e.delt === dt).map(e => (+e.depth_10001).toFixed(2))]),
  ...['2.5', '1.25', '.625'].map(dt => [(dt === '.625' ? '0.625' : dt) + ' s, 12.566-ft2 manhole', ...G59.filter(e => e.engine === 'a12.566' && e.delt === dt).map(e => (+e.depth_10001).toFixed(2))]),
], { size: 18 }));
C.push(body(`Without storage the peak grows as the step shrinks, even at one pass, and SWMM 5 does the same (125.24 ft at 0.5 s and its default 8 trials). There is no setting of passes and step at which the answer settles. The reason is in Lean (\`Iteration.lean\`): with no storage, a step whose iteration has converged has put the heads at the steady answer for the step's inflow, whatever they were when the step began (\`no_storage_converged_is_steady\`). The scheme lets a surcharged run fill in a single step, so the passes and the number of steps per second decide how much of that filling happens, and the outlet pipe's inertia turns it into an overshoot.`));
C.push(body(`**A trial with storage.** \`engine/storage.patch.py\` gives each surcharged junction a surface area AMIN, so its continuity reads AMIN (Y - Y0)/DELT = SUMQS: the Newton step of TRANSX 348 gains AMIN/DELT in its denominator and the storage term in its residual, and ERROR sums that residual (the half step at TRANSX 232 gains the same denominator). With AMIN = 0 it reproduces the bugs-fixed engine's reports for all seven manual examples byte for byte. With AMIN = 12.566 ft2, the 4-ft manhole that EXAM59's own SWMM 4 deck gives (AMEN) and that SWMM 5 takes as MIN_SURFAREA, the peak is 52.03 to 52.14 ft at all twelve settings above, against 52.13 ft by hand. In Lean, a converged step can then raise the heads by no more than the step's inflow over AMIN/DELT (\`storage_bounds_step\`); in the two-junction demo the step raises the second junction 0.88 ft where without storage it is carried to 10 ft.`));
C.push(body(`**Across the decks.** With the 12.566-ft2 manhole on the bugs-fixed build and each deck's own ITMAX and SURTOL (\`engine/stage6_storage.tsv\`): ${ST6.vs_fixed.closer} decks come closer to SWMM 5 (${ST6.vs_fixed.closer1} by a foot or more) and ${ST6.vs_fixed.further} go further (${ST6.vs_fixed.further1} by a foot or more, the largest ${ST6.vs_fixed.worst_further.toFixed(2)} ft); the mean largest difference falls from ${R4.eng.fixed.mean_worst.toFixed(2)} to ${ST6.vs_fixed.mean.toFixed(2)} ft and ${ST6.le1} decks are within a foot of SWMM 5 at every junction. Run at ITMAX 8 and at 100, a peak moves a foot or more in ${ST6.pass_storage.ge1} decks with storage against ${ST6.pass_nostorage.ge1} without. The seven manual examples move by at most 1.39 ft (Example 4, toward SWMM 5). Storage and the conduit reversal line removed together overflow in two decks (${ST6.nr_overflow.join(' and ')}), so the rule stays in this trial.`));
C.push(...fig('stage6.png', 6.3, 'Figure 13. Left: EXAM59 against the pass limit at three time steps, without storage and with a 12.566-ft2 manhole. Right: for each of the 164 decks, the largest move in a peak depth between ITMAX 8 and 100, without storage (across) and with it (up).'));
C.push(body('**What this does not show.** AMIN is one value, taken from the deck; 50 ft2 gives 48 to 49 ft in EXAM59, below the steady depth, because the plateau ends before the larger manholes fill. The storage volume is not added to the report\'s continuity line. Agreement with SWMM 5 is with SWMM 5 at 8 trials, which has the fault being removed. This is a trial engine, not a change to the listing.'));
C.push(body(`**The same change in SWMM 5.2.4 (stage 7).** SWMM 5's surcharged-node update (\`dynwave.c\`, setNodeDepth) leaves MinSurfArea out once a node surcharges; it uses it only while the node has a free surface. \`engine/swmm524_storage.patch\` adds it, as for EXTRAN III:`));
C.push(...code(`        denom += MinSurfArea / dt;
        dQ -= MinSurfArea * (yLast - yOld) / dt;

        // --- compute new estimate of node depth
        if ( denom == 0.0 ) dy = 0.0;
        else dy = corr * dQ / denom;                         dynwave.c 735-740, patched`));
C.push(body(`EXAM59 at junction 10001 (\`engine/swmm_grid.py\`, \`engine/stage7_exam59_swmm_grid.tsv\`): as released, 52.44 ft at 2.5 s and 8 trials but 100.77 ft at 100 trials and 125.24 ft at 0.5 s and 8 trials, reaching the ground (182 ft) at 100. Patched, 52.11 to 52.13 ft at all four steps from 8 trials up, and 50.99 to 52.12 ft at one trial, where the released program does not converge at all (51 to 61 % continuity error).`));
C.push(...fig('stage7.png', 6.3, 'Figure 14. EXAM59 in EPA SWMM 5.2.4 against MAX_TRIALS at four routing steps: as released (left) and with a 12.566-ft2 manhole at surcharged nodes (right).'));
C.push(body(`Over the 164 SWMM 5 models (\`engine/stage7_swmm_storage_trials.tsv\`), the models where some node's peak moves a foot or more between 8 and 100 trials fall from ${SS.stock.ge1} to ${SS.storage.ge1}, and those moving 5 ft or more from ${SS.stock.ge5} to ${SS.storage.ge5}. The cost is in the continuity line: at 8 trials it is worse in ${SS.cont_worse} models, better in ${SS.cont_better} and unchanged in ${SS.cont_same}; models over 5 % rise from ${SS.stock.cont_gt5} to ${SS.storage.cont_gt5}. The worst is surcharge_bc_example, a small model that starts surcharged against a high outfall: -1.93 % as released, 25.00 % patched, and the figure grows with the manhole area (0.65 % at 1 ft2, 6.76 % at 4 ft2, 48.57 % at 50 ft2). SWMM 5.2 does not count MinSurfArea volume in its stored-volume totals (\`massbal.c\`: "Volume from MinSurfArea no longer included in initial & final storage"), which accounts for part of this; the rest was not traced. The EXTRAN III trial does not have this cost: its continuity is worse in 21 decks and better in 25.`));
C.push(body('So the change settles the peak depth in both programs, and in SWMM 5 it needs the manhole volume added to the mass balance before it could be offered as a fix. It is a trial build, not a proposed release.'));
C.push(body(`**Counting the manhole water (stage 8).** An audit build (\`dynwave.c\` with counters, not kept) found the cause. SWMM 5 gives a junction no volume of its own: \`node_getVolume\` scales the node's full volume, and a junction's full volume is zero (except at the inlet of a type 1 pump). The stored-volume totals are the sum of node and link volumes, so the water that the stage 7 change holds in a surcharged manhole was in the depths but nowhere in the totals. \`engine/swmm524_manhole.patch\` (which includes the stage 7 change) adds MinSurfArea x (depth - crown depth) to a junction's volume above its crown, adds the same at full depth to its full volume so that flooding is still measured from a full node, and sets the starting volumes the same way:`));
C.push(...code(`double dynwave_manholeVolume(int i, double y)
{
    double yCrown;
    if ( SurchargeMethod != EXTRAN || Node[i].type != JUNCTION ) return 0.0;
    yCrown = Node[i].crownElev - Node[i].invertElev;
    if ( yCrown <= 0.0 || y <= yCrown ) return 0.0;
    return MinSurfArea * (y - yCrown);
}`));
C.push(body(`A first try added the manhole to the full volume without taking it back out of the scaled part, so it was counted twice (surcharge_bc_example at -28.14 %); the patch as kept separates the two. Applied to the released source after the realpath patch, it rebuilds the tested program exactly.`));
C.push(table([3700, 1880, 1880, 1880], [
  ['164 SWMM 5 models', 'As released', 'Storage (stage 7)', 'Storage and volume'],
  ['Continuity error over 1 % (8 trials)', String(SV.stock.cont_gt1), String(SV.storage.cont_gt1), String(SV.both.cont_gt1)],
  ['Continuity error over 5 %', String(SV.stock.cont_gt5), String(SV.storage.cont_gt5), String(SV.both.cont_gt5)],
  ['Mean size of the continuity error, %', SV.stock.cont_mean.toFixed(2), SV.storage.cont_mean.toFixed(2), SV.both.cont_mean.toFixed(2)],
  ['Peak moves 1 ft or more, 8 to 100 trials', String(SV.stock.ge1), String(SV.storage.ge1), String(SV.both.ge1)],
  ['Peak moves 5 ft or more, 8 to 100 trials', String(SV.stock.ge5), String(SV.storage.ge5), String(SV.both.ge5)],
], { size: 19 }));
C.push(body(`Against the released program the continuity line is better in ${SV.cont_better} models, worse in ${SV.cont_worse} (by ${SV.worst_worse.toFixed(2)} percentage points at most) and unchanged in ${SV.cont_same}. surcharge_bc_example goes from -1.93 % to -0.63 %, STEEP_drop_example_4 from 0.50 % to -0.08 %. Counting the volume moves no peak depth: all 164 are the same as with the storage change alone.`));
C.push(body(`**The two programs, each with storage.** With the manhole in both, the mean over the 164 decks of the largest peak-depth difference between EXTRAN III and SWMM 5 falls from ${SV.cross.fixed_vs_stock.mean.toFixed(2)} ft (bugs fixed against SWMM 5 as released) to ${SV.cross.storage_vs_swmmstorage.mean.toFixed(2)} ft, the decks within a foot at every junction rise from ${SV.cross.fixed_vs_stock.le1} to ${SV.cross.storage_vs_swmmstorage.le1}, and those more than 5 ft apart fall from ${SV.cross.fixed_vs_stock.gt5} to ${SV.cross.storage_vs_swmmstorage.gt5} (\`engine/stage8_cross.tsv\`). Storage in one program only does less (${SV.cross.storage_vs_stock.mean.toFixed(2)} and ${SV.cross.fixed_vs_swmmstorage.mean.toFixed(2)} ft). Two programs that share an algorithm and a fault agree better once the fault is removed from both; that is evidence the change is the right one, not proof.`));
C.push(...fig('stage8.png', 6.3, 'Figure 15. Left: 164 SWMM 5 models, as released, with the storage change, and with storage and the manhole volume counted. Right: how far EXTRAN III and SWMM 5 differ, with and without storage in each.'));
C.push(body('**What this does not show.** One manhole size, MIN_SURFAREA as each model gives it (12.566 ft2 in all of these). Only junctions with the EXTRAN surcharge method are changed; the SLOT method, storage units and ponded nodes are not. The free-surface junction still uses MinSurfArea in its depth step without counting it as volume, as SWMM 5.2.4 does now. Water quality uses node volumes and was not checked. Not run on OpenSWMM 6; the corpus follows in stage 9. Offered to nobody yet.'));
C.push(body(`**The 1729 corpus (stage 9).** Bob's corpus (SWMMBobSWMM6/1729-SWMM5-Models-2030) holds 4,540 input files; 4,039 use dynamic wave with the EXTRAN surcharge method, which is all the patch touches. Each was run as written in SWMM 5.2.4 as released and with \`swmm524_manhole.patch\` (\`engine/corpus_run.py\`), reading the input where it lies so that the files it names are found. All 3,018 models of 60 KB or less were run, and 107 of the 936 larger ones (models up to 5 MB, spread over the sizes; 85 larger ones were not attempted). Results in \`engine/stage9_corpus.tsv\`:`));
C.push(table([5600, 3760], [
  ['Models run', n(CO.models)],
  ['Stopped with an input error in both builds', `${CO.both_error} (the same error in both; none runs as released and fails patched)`],
  ['Ran in both', n(CO.ran)],
  ['Some node\'s peak depth changes by 0.1 ft or more', String(CO.changed01)],
  ['by a foot or more', `${CO.changed1} (${CO.changed1 - CO.changed1_up} lower, ${CO.changed1_up} higher)`],
  ['by 5 ft or more', String(CO.changed5)],
  ['Continuity error better / worse / same (0.1 point)', `${CO.cont_better} / ${CO.cont_worse} / ${n(CO.cont_same)}`],
  ['Continuity error over 1 %: released, patched', `${CO.cont_gt1_stock}, ${CO.cont_gt1_patched}`],
  ['Run time, both builds, seconds', `${n(CO.seconds_stock)}, ${n(CO.seconds_patched)}`],
], { size: 19 }));
C.push(...fig('stage9.png', 4.6, 'Figure 16. 2,744 corpus models: the peak depth at the node that changes most, released (across) against patched (up).'));
C.push(body(`**What moved.** Most of the large drops are released peaks that were already implausible: \`10000FootSurchargeDepth\` 84,905 ft to 14,197 ft, \`si_nippean\` 999.99 to 50.01 ft, \`TR23SAVG\` 173.54 to 47.15 ft, and the EXTRAN example family built on Example 6 (junction 82309A, 29.34 to 16.37 ft), which looks like the overshoot of EXAM59 but was not traced. Of the ${CO.changed1} models moved by a foot or more, ${CO.kinds['force main|down'] || 0} move at a junction on a FORCE_MAIN line, all downward (\`engine/stage9_corpus_moved.tsv\`). The ${CO.changed1_up} that rise include malformed conversions: \`XPSWMM/031000\` gives offsets as elevations under LINK_OFFSETS DEPTH, so its pipes sit 570 ft above their junctions, and node 32 goes from 0.05 to 576.25 ft as water reaches that threshold; the storage-only build of stage 7 does the same, so it is the storage term and not the volume count.`));
C.push(body(`**Where the manhole is the wrong thing to add.** The EPANET comparison models (\`EPANET_SWMM Hazen Williams comparison\` and its copies) are pressure networks: 1,000-ft junctions, 4-inch force mains, a reservoir at 970 ft and demands taken as negative inflows. Neither build reaches the steady heads in its two hours; at the end the released program is near 770 ft and still rising, the patched one near 160 to 350 ft, because 12.557 ft2 of manhole over a 960-ft rise is 12,000 ft3 at each junction for the small mains to fill. In such a model MIN_SURFAREA is a numerical device, not a manhole, and the patch turns it into real storage. A release would need the manhole as its own option (a surcharge area per junction, or a separate keyword defaulting to off), not a new meaning for MIN_SURFAREA.`));
C.push(body(`**Manhole area** (\`engine/area_sweep.py\`, \`engine/stage9_area.tsv\`; five models, MIN_SURFAREA 1, 4, 12.566, 50 and 200 ft2, 8 and 100 trials). Released, EXAM59 moves 48.33 ft between 8 and 100 trials at every area, because the area is not used once a node surcharges. Patched, it moves 7.81 ft at 1 ft2 and none from 4 ft2 up. Larger areas lower surcharged peaks, as storage should (EXAM67 at junction 10003: 17.17 ft at 12.566 ft2, 14.93 ft at 200). The continuity error grows with the area in both builds in surcharge_bc_example (7.56 % released and 7.38 % patched at 50 ft2), because a free-surface junction uses MinSurfArea in its depth step without counting it as volume, in the released program as well.`));
C.push(body(`**Water quality.** Of the corpus models whose peaks change, ${CO.quality.models} carry pollutants (\`engine/stage9_quality.tsv\`). Their quality continuity errors are unchanged to within 0.5 point except in ${CO.quality.worse}: three copies of runoff47 (worst pollutant 3.71 % released, 6.55 % patched) and 2015_Simple_Yet_Interesting_Network, where one pollutant improves and one worsens. Quality routing mixes in node volumes, which the patch enlarges; it was not adjusted.`));
C.push(body('**What this does not show.** 829 larger corpus models were not run, and these are likely the real networks. A peak that changes is not shown to be right: the corpus has no reference answers, and only EXAM59 has a hand calculation. The EPANET models show a case where the change is physically wrong as a default.'));

C.push(h2('X3-20. Under adverse flow the upstream junction\'s surface area steps (Info)'));
C.push(...code(`   35 IF(ZP(N,1)-Z(NL)) 160,160,40                                      HEAD 44
   40 CALL DEPTHX(N,NKLASS(N),QP,YC,YNORM,TIME,ICYC)                    HEAD 45
      IF(YC-YNL) 160,160,200                                            HEAD 46`));
C.push(body('For positive flow into a drop the downstream junction\'s share of the pipe\'s surface area is blended between none and all by FASNH (HEAD 51-53). For adverse flow out of a drop there is no blend: with YNL at critical depth the upstream junction has its whole share, and with YNL any amount below it has none (`adverse_drop`, `up_share_steps`). Normal depth is not consulted on that side, which is right for a flow running against the slope. Not run in the engine; the SWMM 4 decks with adverse reaches would be the place to look.'));

C.push(h1('Against EPA SWMM 5.2.4'));
C.push(body(`Stage 2 could say that a result moved when a line was changed, but not which result was nearer the truth. Stage 3 adds an outside reference: EPA SWMM 5.2.4, the current EPA engine, solving the same equations by a different method. It is not the truth either. It shares no code with the 1981 listing, but its surcharge method (SURCHARGE_METHOD EXTRAN, the default) is the same algorithm, and stage 5 found that the two share a fault there (X3-19).`));
C.push(body(`**What was run.** The source is tag v5.2.4 of USEPA/Stormwater-Management-Model, built with gcc 13.3.0 at -O2 (the build note below gives the one change it needed). Each deck was written as a SWMM 5 model by the workbench's own writer (\`engine/deck2inp.js\`, which calls the workbench's \`deck2inp.js\`). SWMM 5 ran all ${R7.decks + R4.decks} models and reported an error in none. The same decks were run in four EXTRAN III engines: as printed, with the ten known bugs fixed, and each of those with TRANSX 258 and 288 taken out. For every numbered junction the largest depth of the run was compared: ${R7.nodes} junctions in the seven manual examples and ${n(R4.nodes)} in the 164 SWMM 4 decks. A deck is scored by the junction that differs most.`));
C.push(table([3000, 1590, 1590, 1590, 1590], [
  ['164 SWMM 4 decks, peak depth against SWMM 5', 'As printed', 'Bugs fixed', 'As printed, no rule', 'Bugs fixed, no rule'],
  ['Mean of the largest difference, ft', R4.eng.printed.mean_worst.toFixed(2), R4.eng.fixed.mean_worst.toFixed(2), R4.eng.norev.mean_worst.toFixed(2), R4.eng.norev_fixed.mean_worst.toFixed(2)],
  ['Decks within 1 ft at every junction', String(R4.eng.printed.le1), String(R4.eng.fixed.le1), String(R4.eng.norev.le1), String(R4.eng.norev_fixed.le1)],
  ['Decks with a junction over 5 ft out', String(R4.eng.printed.gt5), String(R4.eng.fixed.gt5), String(R4.eng.norev.gt5), String(R4.eng.norev_fixed.gt5)],
  ['Median deck, median junction, ft', R4.eng.printed.median_of_medians.toFixed(3), R4.eng.fixed.median_of_medians.toFixed(3), R4.eng.norev.median_of_medians.toFixed(3), R4.eng.norev_fixed.median_of_medians.toFixed(3)],
], { size: 19 }));
C.push(gap());
C.push(...fig('ref.png', 6.3, `Figure 10. Left: the four engines against SWMM 5.2.4 over the 164 SWMM 4 decks. Right: each deck on the bugs-fixed build, with the reversal rule (across) and without it (up); a point below the line is closer to SWMM 5 without the rule.`));
C.push(body(`**The ten fixes.** They move ${F.closer} decks toward SWMM 5 (${F.closer1} by a foot or more), leave ${F.same} where they were and move none away. EXAM64 is the plainest: 420 ft at junction 10001 as printed, 46.92 ft fixed, 47.44 ft in SWMM 5. In the seven manual examples the fixes bring ${R7.fixed_vs_printed.closer} closer and leave ${R7.fixed_vs_printed.same}; the median junction of the median example goes from ${R7.eng.printed.median_of_medians.toFixed(3)} to ${R7.eng.fixed.median_of_medians.toFixed(3)} ft. The workbench had made the same comparison with SWMM 5.2.4 compiled to WebAssembly; this is the first time it has been made with a native build, and the two agree on EXAM57 (6.75 ft).`));
C.push(body(`**The reversal rule.** On the build as printed, taking it out moves ${PP.closer} decks toward SWMM 5 and ${PP.further} away, one of them (EXAM68) by 22 ft. On the bugs-fixed build it moves ${P.closer} toward and ${P.further} away, and the largest move away is ${P.worst_further.toFixed(2)} ft. The seven manual examples do not move at all. EXAM57 goes from 43.48 ft as printed to within ${R4d.EXAM57.norev_fixed.max.toFixed(2)} ft of SWMM 5 at its worst junction with both changes made.`));
C.push(body(`**A check on the reference.** SWMM 5's own routing continuity error is over 1 % in ${R4.swmm_cont.gt1} of the 164 models and over 5 % in ${R4.swmm_cont.gt5}, so in those it is a weaker reference. On the ${R4.clean.decks} models where it closes within 1 % the picture is the same: the fixes move ${R4.clean.fixed_vs_printed.closer} toward SWMM 5 and none away; taking the rule out of the bugs-fixed build moves ${R4.clean.norevfixed_vs_fixed.closer} toward and ${R4.clean.norevfixed_vs_fixed.further} away.`));
C.push(body(`**What is left.** In ${R4.same_all4} of the 164 decks the largest difference is the same in all four engines. Stage 4 traced the largest. EXAM10, EXAM17 and EXAM33 belong to SWMM 5: the junction is a dead end on a stub pipe beside a storage junction, EXTRAN III gives it the storage's level (EXAM10: 6.81 ft beside 6.87 ft; EXAM17: 11.48 beside 11.48 ft) and SWMM 5 fills it to its ground (50.00 and 32.81 ft) while its own storage node stands at 6.99 and 11.11 ft. Of the ${S.leftover.dead_end_full + S.leftover.other} decks with more than a foot left, ${S.leftover.dead_end_full} are of this kind. EXAM6 is not a fair comparison at junction 82310: it is the wet well of an off-line pump, which EXTRAN III carries as a volume and the translation as a storage node. SWMM4_EXAM59 is the surcharge tolerance (X3-19).`));
C.push(body(`**Which fix does the work (stage 4).** Each of the ten fixes was put into the as-printed engine by itself (\`engine/fix_variants.py\`, which applies the workbench's own patches one at a time) and scored. The cap on a closed rectangle (HYDRAD 45) moves ${FX.rectcap.closer} decks and takes the mean from ${R4.eng.printed.mean_worst.toFixed(2)} to ${FX.rectcap.mean.toFixed(2)} ft; reading ITMAX from its card (TRANSX 340) moves ${FX.itmax.closer}, EXAM64 by 154 ft; the trapezoid's hydraulic radius (DEPTHX 95) moves ${FX.trapz.closer}, none by more than 1.54 ft; HEAD 86 moves ${FX.headb.closer}. The rectangle's hydraulic radius (DEPTHX 56) by itself moves EXAM68 20 ft the wrong way and is right only together with the cap. The other five (the exponent, both pump lines, the storage index and the continuity line) move no peak depth in the 164 decks: two of them only change the report, and no deck here exercises the pump lines.`));
C.push(...fig('stage4.png', 6.5, 'Figure 11. Left: each fix by itself, as the fall in the mean largest difference from SWMM 5. Middle: seven forms of the conduit reversal line (starred forms leave out decks that overflow). Right: EXAM59 against the surcharge tolerance.'));
C.push(body('**What this does not show.** Only the largest depth at each junction was compared: not flows, not timing, not volumes. The SWMM 5 models are the workbench\'s translation and carry its choices (a junction\'s ground level becomes its maximum depth, a storage junction becomes a storage node). SWMM 5 treats surcharge and flooding by its own rules, so a difference at a surcharged or dead-end junction is expected. Agreement with SWMM 5 is evidence, not proof, and nothing in this section is a Lean theorem.'));
C.push(h2('Build note: one line of SWMM 5.2.4'));
C.push(body('Built with gcc 13.3.0 on Ubuntu 24.04 and given a relative file name, SWMM 5.2.4 as released stops with "buffer overflow detected" before it reads the model. The line, as it is in `src/solver/swmm5.c` (getAbsolutePath):'));
C.push(...code(`        #ifdef WINDOWS
            GetFullPathName((LPCSTR)fname, (DWORD)size, (LPSTR)absPath, NULL);
        #else
            realpath(fname, absPath);
        #endif`));
C.push(body('POSIX `realpath` may write up to PATH_MAX (4,096) characters; `absPath` is the caller\'s file-name buffer of 260. The C library on this system checks the size of the buffer it is given and stops the program, whatever the length of the actual path. The change used here (`engine/swmm524_realpath.patch`) resolves the name into a PATH_MAX buffer and copies what fits:'));
C.push(...code(`            {   // realpath needs a PATH_MAX buffer; absPath holds only \`size\` characters
                char fullPath[PATH_MAX];
                if (realpath(fname, fullPath)) sstrncpy(absPath, fullPath, size - 1);
            }`));
C.push(body('It changes no computed value. Nothing else in the SWMM 5 source was touched, and no compiler check was switched off.'));

C.push(h1('The workbench\'s ten defects, in Lean'));
C.push(table([600, 1300, 3600, 3860], [
  ['No.', 'Where', 'Defect', 'Lean'],
  ['1', 'DEPTHX 95', 'Trapezoid normal depth divides by the bottom width only', '`trap_printed_ge_fixed`: the printed radius is never less than the true one; for vertical sides it is the depth itself'],
  ['2', 'DEPTHX 96-97', 'Exponent 0.677 for 0.6667', 'Not modelled (a fractional power)'],
  ['3', 'DEPTHX 56', 'A rectangle\'s radius is its wetted perimeter', '`rect_printed_ge_8_true`: at least eight times the true radius'],
  ['4', 'HEAD 86', 'The same variable passed for two results', '`head86_as_printed`: RMID gets the radius, BMID is not touched'],
  ['5', 'TRANSX 340', 'Iteration limit fixed at 30', 'Not a theorem; X3-3 counts how often the limit is reached'],
  ['6', 'TRANSX 459', 'Storage volume looked up by junction', '`stored_same_iff` and a worked case: 30,000 ft3 not counted'],
  ['7', 'BOUND 234', 'Third pump rate tests the outlet depth', 'Worked cases: 10 cfs printed where 20 is meant, and 20 where 5'],
  ['8', 'BOUND 229', 'A dry in-line pump passes all its inflow', '`inline_dry_printed`, `inline_dry_fixed`'],
  ['9', 'HYDRAD 45', 'A closed rectangle never runs full', '`rect_printed_exceeds_full`; compiled HYDRAD: 20 ft2 printed, 12 fixed, at 5 ft in a 4 by 3 ft section'],
  ['10', 'OUTPUT 62', 'The balance forgets the water already there', '`pct_perfect_run`: a perfect run prints -(starting volume / inflow) x 100'],
], { size: 18 }));
C.push(gap());

C.push(h1('How to reproduce'));
C.push(...code(`lake build                                  # Lean 4.24.0, no Mathlib
lake env lean Axioms.lean                   # axioms of the 166 public theorems
lake env lean Check.lean > engine/lean_values.txt
python3 -I tools/tables.py PORT/blkdat.f Extran3/Tables.lean
# PORT = port/ of extran3-1981.zip.  FL = -std=legacy -ffixed-line-length-72
#        -fno-automatic -finit-local-zero -O0 -w
gfortran FL engine/harness_bound.f PORT/{bound,depthx,hydrad,blkdat}.f
gfortran FL engine/harness_hydrad.f PORT/{hydrad,blkdat}.f
python3 -I engine/compare.py PORT/blkdat.f           # 51 values, 0 differ
python3 -I tools/instrument.py PORT DIR              # TRANSX with counters
python3 -I engine/well_iter.patch.py PORT DIR        # trial patch for X3-2
node engine/translate4.js APP/src APP/src/samples4 DECKS
sh engine/sweep.sh DECKS BIN OUT > engine/sweep4.tsv
python3 -I engine/no_reversal.patch.py PORT DIR      # trial engine for X3-10
python3 -I engine/sweep2.py DECKS BIN OUT > engine/sweep2_4.tsv
python3 -I engine/exam57_hand.py                     # hand estimate for EXAM57
BIN/extran3 engine/decks/two_tanks.dat two_tanks.out
# stage 3: EPA SWMM 5.2.4 (tag v5.2.4 of USEPA/Stormwater-Management-Model)
patch -p0 < engine/swmm524_realpath.patch            # in SWMM's src/ directory
gcc -O2 -w -Isolver -Isolver/include -o BIN/swmm5 solver/*.c run/*.c -lm
node engine/deck2inp.js APP/src DECKS INPS           # SWMM 5 model of each deck
python3 -I engine/sweep3.py DECKS INPS BIN OUT > engine/sweep3_4.tsv
# stage 4
python3 -I engine/fix_variants.py TOOLS OUT                    # one engine per fix; TOOLS = tools/ of the zip
python3 -I engine/reversal_variants.py PORT_FIXED OUT          # 16 forms of the reversal rule
python3 -I engine/score.py OUT/rk/ext DECKS SWMM_RPTS TMP x    # one engine against SWMM 5
python3 -I engine/edge.patch.py DIR                            # counter for X3-19, on an instrumented copy
# stage 5
python3 -I engine/trace.patch.py PORT_FIXED OUT 1536 1538     # prints every pass of three cycles
python3 -I engine/exam59_passes.py BIN/extran3_fixed BIN/swmm5 DECKS/EXAM59.dat INPS/EXAM59.inp TMP
python3 -I engine/exam59_steady.py                             # steady depths by hand
python3 -I engine/trials_sweep.py BIN/swmm5 INPS TMP > engine/stage5_swmm_trials.tsv
# stage 6
python3 -I engine/storage.patch.py PORT_FIXED OUT 12.566      # trial: manhole storage at surcharged junctions
python3 -I engine/exam59_grid.py OUT/ext DECKS/EXAM59.dat TMP a12.566   # DELT x ITMAX
# stage 7 (SWMM 5.2.4, after swmm524_realpath.patch)
patch -p1 < engine/swmm524_storage.patch                       # trial: MinSurfArea at surcharged nodes
python3 -I engine/swmm_grid.py BIN/swmm5s INPS/EXAM59.inp TMP storage
python3 -I engine/trials_sweep.py BIN/swmm5s INPS TMP > engine/stage7_swmm_storage_trials.tsv
# stage 8 (instead of swmm524_storage.patch)
patch -p1 < engine/swmm524_manhole.patch                       # storage and manhole volume
python3 -I engine/trials_sweep.py BIN/swmm5v INPS TMP > engine/stage8_swmm_volume_trials.tsv
# stage 9 (corpus: SWMMBobSWMM6/1729-SWMM5-Models-2030, run from its folder)
python3 -I engine/corpus_run.py BIN/swmm5 BIN/swmm5v LIST TMP 0 2 >> w0.tsv   # and worker 1
python3 -I engine/corpus_summary.py w0.tsv w1.tsv > engine/stage9_corpus_summary.json
python3 -I engine/corpus_classify.py w0.tsv w1.tsv > engine/stage9_corpus_moved.tsv
python3 -I engine/area_sweep.py BIN/swmm5 BIN/swmm5v TMP INPS/EXAM59.inp ...
python3 -I engine/summarize.py                       # engine/summary.json`));

C.push(h1('Credits'));
C.push(body('EXTRAN III: Larry A. Roesner, Robert P. Shubinski and John A. Aldrich, Camp Dresser & McKee, Extended Transport Model (EXTRAN) User\'s Manual, April 1981, for the U.S. EPA. The method of pairing Lean transcriptions with engine runs follows the earlier SWMM 4, SWMM 5, SWMM 5+, SWMM 6 and SWMM 1 Lean projects of this series. Lean 4 is by the Lean FRO and its contributors.'));

C.push(h1('Use of AI'));
C.push(body('This work was done with Claude, Anthropic\'s AI model, in a Claude session on 13 December 2026, at the direction of Robert (Bob) Dickinson, who asked for a Lean proof of the EXTRAN III code in the manner of the SWMM 4 one. Claude read the listing, chose what to transcribe, wrote the Lean definitions and every proof, wrote the Fortran harnesses, the counters added to TRANSX, the two trial engines, the three test decks and the scripts, ran the engine, built EPA SWMM 5.2.4 with the one changed line shown above and ran it on the 171 decks, built and ran the single-fix engines, the forms of the reversal rule and the tolerance runs of stage 4, traced the surcharge iteration and ran both programs against the pass limit in stage 5, built the storage trial engine of stage 6 and the same change in SWMM 5.2.4 in stage 7, found and corrected its mass balance in stage 8, ran both SWMM builds over the corpus in stage 9, drew the figures and wrote this text.'));
C.push(body('The checks are mechanical: the Lean kernel accepts the 173 theorems with no `sorry`; the compiled routines agree with the Lean on 51 values; the instrumented engine prints the same reports as the plain one apart from its own added lines; SWMM 5.2.4 ran all 171 models without an error and its depths were read from its own reports by script. What rests on judgment is whether each Lean function says what the Fortran lines say, and whether each theorem states what was meant; that is a matter of reading the two side by side, and the listing lines are quoted beside each transcription for that purpose. Findings marked "reading" have no proof behind them. Bob is responsible for what is published.'));

const doc = new Document({
  creator: 'Robert Dickinson', title: 'EXTRAN III Lean Findings', description: 'Lean 4 proofs about the 1981 EXTRAN III listing, with engine runs',
  styles: { default: { document: { run: { font: FONT, size: 22 } } } },
  numbering: { config: [{ reference: 'bul', levels: [{ level: 0, format: LevelFormat.BULLET, text: '•', alignment: AlignmentType.LEFT, style: { paragraph: { indent: { left: 400, hanging: 220 } } } }] }] },
  sections: [{ properties: { page: { size: { width: 12240, height: 15840 }, margin: { top: 1300, bottom: 1300, left: 1440, right: 1440 } } },
    footers: { default: new Footer({ children: [new Paragraph({ alignment: AlignmentType.CENTER, children: [run('EXTRAN III Lean Findings · v0.9.0 · page ', { size: 17, color: '7B8794' }), new TextRun({ children: [PageNumber.CURRENT], font: FONT, size: 17, color: '7B8794' })] })] }) },
    children: C }],
});
Packer.toBuffer(doc).then(b => { const out = process.argv[2] || 'EXTRAN III Lean Findings.docx'; fs.writeFileSync(out, b); console.log('wrote', out, b.length, 'bytes'); });
