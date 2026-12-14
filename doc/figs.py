#!/usr/bin/env python3
"""figs.py - the figures of the findings document, from engine/*.out and engine/*.tsv.
Run from the project root with python3 -I doc/figs.py."""
import csv, re, json, math
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.rcParams.update({'font.size': 10, 'font.family': 'DejaVu Sans', 'axes.spines.top': False, 'axes.spines.right': False,
                     'axes.grid': True, 'grid.color': '#e3e6ea', 'grid.linewidth': 0.8, 'axes.axisbelow': True, 'figure.dpi': 200})
BLUE, RED, GREY, GREEN, AMBER = '#1f5fa8', '#c0392b', '#6b7280', '#2e7d5b', '#b7791f'
f = lambda x: float(x) if x not in ('', None) and '*' not in x else float('nan')

# 1 weir
def const(r):
    if r <= .3: return 1.
    if r <= .75: return 1 - .1 * (r - .3) / .45
    if r <= .85: return .9 - .1 * (r - .75) / .1
    if r <= .95: return .8 - .4 * (r - .85) / .1
    return .4 - .3 * (r - .95) / .05
fig, ax = plt.subplots(1, 2, figsize=(8.6, 3.3))
rs = [i / 500 for i in range(501)]
ax[0].plot(rs, [const(r) for r in rs], color=BLUE, lw=2)
ax[0].plot([1], [0.1], 'o', color=RED, ms=7); ax[0].annotate('0.1 at equal levels,\nnot 0', (1, .1), (0.52, 0.2), color=RED, arrowprops=dict(arrowstyle='-', color=RED))
ax[0].set_xlabel('(Y2 - crest) / (Y1 - crest)'); ax[0].set_ylabel('CONST, BOUND 130-142'); ax[0].set_ylim(0, 1.08); ax[0].set_title('The submergence factor', fontsize=10, loc='left')
pts = []
for line in open('engine/harness_bound.out'):
    m = re.match(r'\s*WEIR\s+Y1=\s*([\d.]+)\s+Y2=\s*([\d.]+)\s+Q=\s*(-?[\d.]+)', line)
    if m: pts.append(tuple(map(float, m.groups())))
def q(y1, y2):
    hi, lo = max(y1, y2), min(y1, y2); c = const((lo - 2) / (hi - 2)) if lo > 2 else 1.0
    return (1 if y1 >= y2 else -1) * c * 9 * (hi - 2) ** 1.5
d = [i / 200 - 1 for i in range(401)]
neg = [x for x in d if x < 0]; pos = [x for x in d if x >= 0]
ax[1].plot(pos, [q(5, 5 - x) for x in pos], color=BLUE, lw=2); ax[1].plot(neg, [q(5, 5 - x) for x in neg], color=BLUE, lw=2, label='Lean model')
ax[1].plot([p[0] - p[1] for p in pts if abs(p[0] - p[1]) <= 1], [p[2] for p in pts if abs(p[0] - p[1]) <= 1], 'o', color=RED, ms=5, label='compiled BOUND')
ax[1].axhline(0, color=GREY, lw=.8); ax[1].set_xlabel('Y1 - Y2, ft (Y1 = 5 ft, crest 2 ft)'); ax[1].set_ylabel('weir flow, cfs'); ax[1].legend(frameon=False, fontsize=8.5, loc='upper left')
ax[1].set_title('No level difference, 4.68 cfs', fontsize=10, loc='left')
fig.tight_layout(); fig.savefig('doc/figs/weir.png'); plt.close(fig)

# 2 wet well
vw = [float(m.group(1)) for m in re.finditer(r'PUMP  IT=\s*\d+\s+VWELL=\s*([\d.]+)', open('engine/harness_bound.out').read())][:5]
fig, ax = plt.subplots(figsize=(6.4, 3.1))
labels = ['start', 'half step', 'full step', 'iteration 1', 'iteration 2', 'iteration 3']; vals = [100] + vw
ax.bar(labels, vals, color=[GREY, BLUE, BLUE, RED, RED, RED], width=.62)
for i, v in enumerate(vals): ax.text(i, v + 12, f'{v:.0f}', ha='center', fontsize=9)
ax.axhline(300, color=BLUE, lw=1, ls='--'); ax.text(-0.45, 312, 'one 20-second step: 300 ft3', ha='left', color=BLUE, fontsize=8.5)
ax.set_ylabel('wet well volume, ft3'); ax.set_ylim(0, 680); ax.set_title('BOUND called for a surcharged junction above the wet well (12 cfs in, 2 cfs pumped)', fontsize=9.5, loc='left')
fig.tight_layout(); fig.savefig('doc/figs/well.png'); plt.close(fig)

# 3 water budget, seven examples, as printed
R = list(csv.DictReader(open('engine/sweep7.tsv'), delimiter='\t'))
fig, ax = plt.subplots(figsize=(8.2, 3.9))
x = range(len(R)); w = .27
sur = [f(r['vol_sur']) for r in R]; fre = [f(r['vol_free']) if r['deck'] != 'ex2' else float('nan') for r in R]; rep = [-f(r['cont_pct']) * f(r['sumqin']) / 100 for r in R]
ax.bar([i - w for i in x], sur, w, color=RED, label='appeared in steps with a surcharged junction')
ax.bar([i for i in x], fre, w, color=BLUE, label='appeared in free-surface steps')
ax.bar([i + w for i in x], rep, w, color=GREY, label="the report's continuity error turned into volume")
ax.set_xticks(list(x)); ax.set_xticklabels([f'Example {i + 1}' for i in x]); ax.set_ylabel('ft3 (inflow 1,458,000 ft3)'); ax.axhline(0, color=GREY, lw=.8)
ax.legend(frameon=False, fontsize=8.5, ncol=1, loc='upper center', bbox_to_anchor=(.5, -0.13)); ax.text(1, 6300, 'free-surface bar\nleft out: tide\n(see text)', ha='center', fontsize=7.5, color=BLUE)
fig.tight_layout(); fig.savefig('doc/figs/budget.png'); plt.close(fig)

# 4 surcharged steps by outcome
S = json.load(open('engine/summary.json'))
fig, ax = plt.subplots(figsize=(7.6, 2.9))
for i, (k, lab) in enumerate((('sweep4', '164 SWMM 4 decks'), ('sweep7', '7 manual examples'))):
    s = S[k]; tot = s['sursteps']; b = s['blind_steps']; l = s['limit_steps']; c = tot - b - l; left = 0
    for v, col in ((c, GREEN), (b, AMBER), (l, RED)):
        ax.barh(i, v / tot * 100, left=left, color=col, height=.5); 
        if v / tot > .04: ax.text(left + v / tot * 50, i, f'{v:,}', ha='center', va='center', color='white', fontsize=9)
        left += v / tot * 100
    ax.text(101, i, f'{tot:,} steps', va='center', fontsize=8.5)
ax.set_yticks([0, 1]); ax.set_yticklabels(['164 SWMM 4 decks', '7 manual examples']); ax.set_xlim(0, 118); ax.set_xlabel('% of accepted steps that had a surcharged junction')
import matplotlib.patches as mp
ax.legend(handles=[mp.Patch(color=GREEN, label='test passed, every junction within TOL'), mp.Patch(color=AMBER, label='test passed, a junction above TOL'), mp.Patch(color=RED, label='30 iterations, test not passed')], frameon=False, fontsize=8.5, loc='upper center', bbox_to_anchor=(.45, -0.42), ncol=1)
ax.grid(axis='y', visible=False); fig.tight_layout(); fig.savefig('doc/figs/steps.png'); plt.close(fig)

# 5 circular width table against the circle
src = open('engine/blkdat.f').read()
body = re.search(r'DATA TWNORM/(.*?)/', src, re.S).group(1); W = []
for l in body.split('\n'): W += [float(v) for v in re.findall(r'\d*\.\d+', l[6:])]
W = W[:26]
fig, ax = plt.subplots(figsize=(6.4, 3.1))
fs = [i / 400 for i in range(401)]
ax.plot(fs, [2 * math.sqrt(x * (1 - x)) for x in fs], color=GREY, lw=1.5, label='circle')
ax.plot([i / 25 for i in range(26)], W, 'o-', color=BLUE, ms=3.5, lw=1, label='TWNORM, class 1')
ax.plot([0, 1], [W[0], W[25]], 'o', color=RED, ms=7, label='rows 1 and 26: 0.3919')
ax.plot([1.0, 1.08], [0, 0], color=RED, lw=2.5); ax.text(1.085, .03, 'above full: 0', color=RED, fontsize=8.5, ha='right', va='bottom')
ax.set_xlabel('depth / diameter'); ax.set_ylabel('surface width / diameter'); ax.legend(frameon=False, fontsize=8.5, loc='lower center'); ax.set_xlim(-.03, 1.09)
fig.tight_layout(); fig.savefig('doc/figs/width.png'); plt.close(fig)
print('5 figures')

# ---------------- stage 2 ----------------
S = json.load(open('engine/summary.json'))
# 6 EXAM57, junction 10001
E = S['exam57']
fig, ax = plt.subplots(figsize=(6.6, 3.2))
labs = ['as printed', 'bugs fixed', 'as printed,\nno reversal rule', 'bugs fixed,\nno reversal rule']; vals = [E['printed'], E['fixed'], E['norev_printed'], E['norev_fixed']]
ax.bar(labs, vals, color=[RED, RED, BLUE, BLUE], width=.6)
for i, v in enumerate(vals): ax.text(i, v + .8, f'{v:.2f}', ha='center', fontsize=9)
h1 = ax.axhspan(E['hand_lo'], E['hand_hi'], color=GREEN, alpha=.22, lw=0, label=f"hand estimate, {E['hand_lo']:.1f} to {E['hand_hi']:.1f} ft")
h2 = ax.axhline(E['swmm5_earlier'], color=GREY, lw=1.2, ls='--', label=f"EPA SWMM 5.2.4, {E['swmm5_earlier']:.2f} ft")
ax.legend(handles=[h1, h2], frameon=False, fontsize=8.5, loc='upper right')
ax.set_ylabel('largest depth at junction 10001, ft'); ax.set_ylim(0, 49); ax.tick_params(axis='x', labelsize=8.5)
fig.tight_layout(); fig.savefig('doc/figs/exam57.png'); plt.close(fig)

# 7 two tanks
def series(fn):
    t = open(fn, errors='replace').read(); out = []
    for m in re.finditer(r'CYCLE\s+(\d+)\s+TIME.*?JUNCTIONS / DEPTHS\s+(.*?)CONDUITS / FLOWS\s+(.*?)\n\s*\n', t, re.S):
        q = dict((int(a), float(b)) for a, b in re.findall(r'(\d+)/\s*(-?[\d.]+)', m.group(3))); out.append((int(m.group(1)) * 2, q[90003]))
    return out
a = series('engine/decks/two_tanks.out'); b = series('engine/decks/two_tanks_nr.out')
fig, ax = plt.subplots(figsize=(6.6, 2.9))
ax.plot([x for x, _ in b][:40], [y for _, y in b][:40], '-o', color=BLUE, ms=3, lw=1, label='without the reversal rule: +5 and -5 cfs in turn')
ax.plot([x for x, _ in a][:40], [y for _, y in a][:40], '-', color=RED, lw=2.2, label='as printed: held at -0.001 cfs')
ax.axhline(0, color=GREY, lw=.8); ax.set_xlabel('time, s (two tanks, both 5 ft deep, crest at 2 ft)'); ax.set_ylabel('weir flow, cfs'); ax.set_ylim(-9.5, 9.5)
ax.legend(frameon=False, fontsize=8.5, loc='upper center', ncol=1, bbox_to_anchor=(.5, 1.0))
fig.tight_layout(); fig.savefig('doc/figs/tanks.png'); plt.close(fig)

# 8 where the surcharged-step water comes from
P = S['split7']
fig, ax = plt.subplots(figsize=(8.0, 3.5))
x = list(range(len(P))); sv = [p['survol'] for p in P]; rs = [p['resid'] for p in P]; rest = [p['sur'] - p['survol'] - p['resid'] for p in P]
ax.bar(x, sv, .55, color=RED, label='conduit volume moved by surcharged heads (measured)')
ax.bar(x, rs, .55, bottom=sv, color=AMBER, label='imbalance left at surcharged junctions (measured)')
pos = [max(r, 0) for r in rest]; ax.bar(x, pos, .55, bottom=[a + b for a, b in zip(sv, rs)], color='#c9ced6', label='not yet accounted for')
for i, p in enumerate(P): ax.plot([i - .33, i + .33], [p['sur'], p['sur']], color='#111827', lw=2)
ax.plot([], [], color='#111827', lw=2, label='water that appeared in surcharged steps')
ax.set_xticks(x); ax.set_xticklabels([p['ex'] for p in P], fontsize=9); ax.set_ylabel('ft3'); ax.legend(frameon=False, fontsize=8.5, loc='upper center', bbox_to_anchor=(.5, -0.12), ncol=2)
fig.tight_layout(); fig.savefig('doc/figs/split.png'); plt.close(fig)

# 9 the reversal rule over the SWMM 4 decks
R = list(csv.DictReader(open('engine/sweep2_4.tsv'), delimiter='\t'))
def gg(v):
    try:
        v = float(v); return v if math.isfinite(v) else None
    except ValueError: return None
pts = [(gg(r['worst_depth_printed']), gg(r['worst_depth_norev']), r['deck']) for r in R if r['changed'] == '1']
pts = [p for p in pts if p[0] and p[1] and abs(p[0] - p[1]) >= 0.1]
fig, ax = plt.subplots(figsize=(5.2, 4.3))
ax.plot([.5, 200], [.5, 200], color=GREY, lw=.8)
ax.scatter([p[0] for p in pts if p[1] < p[0]], [p[1] for p in pts if p[1] < p[0]], s=22, color=BLUE, label='lower without the rule')
ax.scatter([p[0] for p in pts if p[1] > p[0]], [p[1] for p in pts if p[1] > p[0]], s=22, color=RED, label='higher without the rule')
for p in pts:
    if p[2] in ('EXAM57', 'EXAM68'): ax.annotate(p[2], (p[0], p[1]), (p[0] * 1.12, p[1] * .78 if p[2] == 'EXAM57' else p[1] * 1.12), fontsize=8)
ax.set_xscale('log'); ax.set_yscale('log'); ax.set_xlim(.5, 200); ax.set_ylim(.5, 200)
ax.set_xlabel('largest depth as printed, ft'); ax.set_ylabel('same junction, no reversal rule, ft'); ax.legend(frameon=False, fontsize=8.5, loc='upper left')
fig.tight_layout(); fig.savefig('doc/figs/revsweep.png'); plt.close(fig)
print('stage 2 figures: exam57 tanks split revsweep;', len(pts), 'decks in the scatter')


# ---------------- stage 3: against EPA SWMM 5.2.4 ----------------
S = json.load(open('engine/summary.json'))
if 'ref4' in S:
    R = list(csv.DictReader(open('engine/sweep3_4.tsv'), delimiter='\t'))
    fig, ax = plt.subplots(1, 2, figsize=(9.0, 3.9), gridspec_kw={'width_ratios': [1, 1.15]})
    ks = ['printed', 'fixed', 'norev', 'norev_fixed']; labs = ['as printed', 'bugs fixed', 'as printed,\nno rule', 'bugs fixed,\nno rule']
    v = [S['ref4']['eng'][k]['mean_worst'] for k in ks]
    ax[0].bar(labs, v, color=[RED, AMBER, RED, GREEN], width=.6)
    for i, x in enumerate(v): ax[0].text(i, x + .15, f'{x:.2f}', ha='center', fontsize=9)
    for i, k in enumerate(ks): ax[0].text(i, .25, f"{S['ref4']['eng'][k]['gt5']} decks\nover 5 ft", ha='center', fontsize=7.5, color='white')
    ax[0].set_ylabel('mean over 164 decks of the largest\npeak-depth difference from SWMM 5, ft'); ax[0].tick_params(axis='x', labelsize=8)
    pts = [(gg(r['fixed_max']), gg(r['norev_fixed_max']), r['deck']) for r in R]; pts = [p for p in pts if p[0] is not None and p[1] is not None]
    lo = .02; cl = lambda x: max(x, lo)
    ax[1].plot([lo, 500], [lo, 500], color=GREY, lw=.8)
    same = [p for p in pts if abs(p[0] - p[1]) <= .05]; bet = [p for p in pts if p[1] < p[0] - .05]; wor = [p for p in pts if p[1] > p[0] + .05]
    ax[1].scatter([cl(p[0]) for p in same], [cl(p[1]) for p in same], s=10, color='#c9ced6', label=f'unchanged ({len(same)})')
    ax[1].scatter([cl(p[0]) for p in bet], [cl(p[1]) for p in bet], s=24, color=GREEN, label=f'closer to SWMM 5 without the rule ({len(bet)})')
    ax[1].scatter([cl(p[0]) for p in wor], [cl(p[1]) for p in wor], s=24, color=RED, label=f'further ({len(wor)})')
    for p in pts:
        if p[2] == 'EXAM57': ax[1].annotate('EXAM57', (cl(p[0]), cl(p[1])), (cl(p[0]) * 1.2, cl(p[1]) * .55), fontsize=8)
    ax[1].set_xscale('log'); ax[1].set_yscale('log'); ax[1].set_xlim(lo, 500); ax[1].set_ylim(lo, 500)
    ax[1].set_xlabel('bugs fixed: largest difference from SWMM 5, ft'); ax[1].set_ylabel('bugs fixed, no reversal rule, ft'); ax[1].legend(frameon=False, fontsize=8, loc='upper left')
    fig.tight_layout(); fig.savefig('doc/figs/ref.png'); plt.close(fig)
    print('stage 3 figure: ref;', len(same), len(bet), len(wor))

# ---------------- stage 4: which fix, which rule, SURTOL ----------------
S = json.load(open('engine/summary.json'))
if 'fixes' in S:
    fig, ax = plt.subplots(1, 3, figsize=(11.0, 3.6), gridspec_kw={'width_ratios': [1.1, 1.2, 1]})
    names = [('rectcap', 'HYDRAD 45\nrectangle cap'), ('itmax', 'TRANSX 340\nITMAX'), ('trapz', 'DEPTHX 95\ntrapezoid'), ('headb', 'HEAD 86'), ('rect', 'DEPTHX 56\nrectangle'),
             ('exp', 'five others')]
    v = [S['fixes']['printed' if False else k]['mean'] for k, _ in names]
    base = S['ref4']['eng']['printed']['mean_worst']
    cols = [GREEN if x < base - .005 else RED if x > base + .005 else '#c9ced6' for x in v]
    ax[0].barh([n for _, n in names][::-1], [base - x for x in v][::-1], color=cols[::-1])
    for i, (k, _) in enumerate(names[::-1]):
        f = S['fixes'][k]; x = base - f['mean']
        lab = f"{f['closer']} closer" + (f", {f['further']} further" if f['further'] else '') if k != 'exp' else 'no depth moves'
        ax[0].text(max(x, 0) + .08, i, lab, va='center', fontsize=7.5)
    ax[0].axvline(0, color=GREY, lw=.8); ax[0].set_xlim(-.6, 6.4); ax[0].tick_params(axis='y', labelsize=7.5)
    ax[0].set_xlabel('fall in the mean largest difference\nfrom SWMM 5, ft (one fix at a time)')
    F = S['rule']['fixed']
    forms = [('kk', 'as listed'), ('rk', 'removed'), ('tk', 'only if the\nnew flow\nis smaller'), ('hk', 'halve'), ('ak', 'average'), ('ok', 'test against\nstart of step'), ('sk', "SWMM 5's\nform")]
    forms = [(k, n.replace('\n', ' ')) for k, n in forms][::-1]
    y = [F[k]['mean'] for k, _ in forms]
    ax[1].barh(range(len(forms)), y, color=['#8a94a6'] * 5 + [GREEN, AMBER], height=.65)
    for i, (k, _) in enumerate(forms):
        ax[1].text(y[i] + .05, i, f'{y[i]:.2f}' + ('*' if F[k]['overflow'] else ''), va='center', fontsize=8)
    ax[1].set_yticks(range(len(forms))); ax[1].set_yticklabels([n for _, n in forms], fontsize=7.5)
    ax[1].set_xlabel('mean largest difference from SWMM 5, ft\n(conduit rule, bugs-fixed build)'); ax[1].set_xlim(0, 4.4)
    E = S['exam59']; xs = [float(e['surtol']) for e in E]; ys = [float(e['fixed_depth']) for e in E]
    ax[2].plot(xs, ys, 'o-', color=RED, label='EXTRAN III, bugs fixed')
    ax[2].axhline(S['ref_decks']['EXAM59']['fixed']['swmm'], color=GREY, ls='--', lw=1.2, label='EPA SWMM 5.2.4')
    ax[2].set_xscale('log'); ax[2].invert_xaxis(); ax[2].set_xlabel('SURTOL (tighter to the right)'); ax[2].set_ylabel('EXAM59, largest depth at 10001, ft')
    ax[2].set_ylim(45, 75); ax[2].legend(frameon=False, fontsize=8, loc='lower right')
    fig.tight_layout(); fig.savefig('doc/figs/stage4.png'); plt.close(fig)
    print('stage 4 figure')

# ---------------- stage 5: the pass limit ----------------
S = json.load(open('engine/summary.json'))
if 'e59p' in S:
    fig, ax = plt.subplots(1, 3, figsize=(11.0, 3.6), gridspec_kw={'width_ratios': [1.05, 1.2, 1]})
    E = S['e59p']
    for prog, step, col, lab in (('EXTRAN III', '2.5', RED, 'EXTRAN III, ITMAX (SURTOL 0.05)'), ('SWMM 5.2.4', '2.5', BLUE, 'SWMM 5.2.4, MAX_TRIALS, 2.5 s'),
                                 ('SWMM 5.2.4', '0.5', '#8a94a6', 'SWMM 5.2.4, MAX_TRIALS, 0.5 s')):
        pts = [(float(e['value']), float(e['depth_10001'])) for e in E if e['program'] == prog and e['step_s'] == step]
        ax[0].plot([p[0] for p in pts], [p[1] for p in pts], 'o-', color=col, ms=4, label=lab)
    ax[0].axhline(52.13, color=GREY, ls='--', lw=1.1, label='steady by hand, 52.13 ft')
    ax[0].set_xscale('log'); ax[0].set_xlabel('passes allowed in a time step'); ax[0].set_ylabel('EXAM59, largest depth at 10001, ft')
    ax[0].legend(frameon=False, fontsize=7, loc='upper left'); ax[0].set_ylim(0, 200)
    import csv as _csv
    tr = list(_csv.DictReader(open('engine/stage5_trace.tsv'), delimiter='\t'))
    x = list(range(len(tr)))
    ax[1].plot(x, [float(r['y10001']) for r in tr], color=RED, lw=1.6, label='depth at 10001, ft')
    ax[1].plot(x, [float(r['y10006']) for r in tr], color=AMBER, lw=1.2, label='depth at 10006, ft')
    ax[1].plot(x, [float(r['ERROR']) for r in tr], color=BLUE, lw=1.2, label='ERROR, cfs')
    ax[1].plot(x, [float(r['TOL']) for r in tr], color=BLUE, lw=1, ls=':', label='TOL, cfs')
    for k, c in enumerate(('1536', '1537', '1538')):
        i0 = next(i for i, r in enumerate(tr) if r['cycle'] == c); ax[1].axvline(i0, color='#c9ced6', lw=.8)
        ax[1].text(i0 + 1, 52, f'cycle {c}', fontsize=7.5, color=GREY)
    ax[1].set_xlabel('pass, three time steps of 31 passes'); ax[1].set_ylim(0, 56); ax[1].legend(frameon=False, fontsize=7, loc='upper center', bbox_to_anchor=(0.5, -0.2), ncol=2)
    T = list(_csv.DictReader(open('engine/stage5_swmm_trials.tsv'), delimiter='\t'))
    mv = sorted((float(r['maxmove8_100']) for r in T if r['maxmove8_100']), key=lambda m: -abs(m))
    ax[2].bar(range(len(mv)), mv, color=[RED if m >= 1 else GREEN if m <= -1 else '#c9ced6' for m in mv], width=1.0)
    ax[2].set_xlabel('164 SWMM 5 models, largest move first'); ax[2].set_ylabel('peak depth at 100 trials minus at 8, ft\n(the node that moves most)')
    ax[2].set_ylim(-12, 50); ax[2].set_xlim(-2, 80); ax[2].axhline(0, color=GREY, lw=.8)
    ax[2].text(18, 30, f"{S['trials']['ge1']} models move a foot or more\n({S['trials']['up1']} up, {S['trials']['down1']} down)", fontsize=8)
    fig.set_size_inches(11.0, 4.1); fig.tight_layout(); fig.savefig('doc/figs/stage5.png'); plt.close(fig)
    print('stage 5 figure')

# ---------------- stage 6: manhole storage ----------------
S = json.load(open('engine/summary.json'))
if 'grid59' in S:
    import csv as _csv
    fig, ax = plt.subplots(1, 2, figsize=(10.0, 3.8), gridspec_kw={'width_ratios': [1.15, 1]})
    G = S['grid59']
    sty = {'2.5': '-', '1.25': '--', '.625': ':'}
    for eng, col, lab in (('a0', RED, 'no storage (the listing)'), ('a12.566', GREEN, 'manhole of 12.566 ft2')):
        for dt in ('2.5', '1.25', '.625'):
            pts = [(int(e['itmax']), float(e['depth_10001'])) for e in G if e['engine'] == eng and e['delt'] == dt]
            ax[0].plot([p[0] for p in pts], [p[1] for p in pts], 'o' + sty[dt], color=col, ms=4, lw=1.4,
                       label=f'{lab}, DELT {dt.lstrip(".") and dt} s' if True else None)
    ax[0].axhline(52.13, color=GREY, lw=1, ls='-.', label='steady by hand, 52.13 ft')
    ax[0].set_xscale('log'); ax[0].set_xlabel('ITMAX, passes allowed in a step'); ax[0].set_ylabel('EXAM59, largest depth at 10001, ft')
    ax[0].legend(frameon=False, fontsize=6.5, loc='upper left', ncol=1); ax[0].set_ylim(40, 175)
    R = list(_csv.DictReader(open('engine/stage6_storage.tsv'), delimiter='\t'))
    a = [float(r['passmove_nostorage']) for r in R]; b = [float(r['passmove_storage']) for r in R]
    lo = 0.01; cl = lambda x: max(x, lo)
    ax[1].plot([lo, 300], [lo, 300], color=GREY, lw=.8)
    ax[1].scatter([cl(x) for x in a], [cl(y) for y in b], s=14, color=[GREEN if y < x - .05 else RED if y > x + .05 else '#c9ced6' for x, y in zip(a, b)])
    ax[1].set_xscale('log'); ax[1].set_yscale('log'); ax[1].set_xlim(lo, 300); ax[1].set_ylim(lo, 300)
    ax[1].set_xlabel('no storage: largest move in a peak, ITMAX 8 to 100, ft'); ax[1].set_ylabel('with a 12.566-ft2 manhole, ft')
    P = S['storage']
    ax[1].text(0.012, 60, f"moves a foot or more:\n{P['pass_nostorage']['ge1']} decks without storage\n{P['pass_storage']['ge1']} with it", fontsize=8)
    fig.tight_layout(); fig.savefig('doc/figs/stage6.png'); plt.close(fig)
    print('stage 6 figure')

# ---------------- stage 7: the storage trial in SWMM 5.2.4 ----------------
S = json.load(open('engine/summary.json'))
if 'swmm_grid59' in S:
    fig, ax = plt.subplots(1, 2, figsize=(10.0, 3.6), sharey=True)
    sty = {'2.5': '-', '1.25': '--', '0.625': '-.', '0.5': ':'}
    for k, (eng, col, ttl) in enumerate((('stock', RED, 'EPA SWMM 5.2.4 as released'), ('storage', GREEN, 'with a 12.566-ft2 manhole when surcharged'))):
        for st in ('2.5', '1.25', '0.625', '0.5'):
            pts = [(int(e['trials']), e['depth']) for e in S['swmm_grid59'] if e['engine'] == eng and e['step'] == st]
            ax[k].plot([p[0] for p in pts], [p[1] for p in pts], 'o' + sty[st], color=col, ms=4, lw=1.4, label=f'ROUTING_STEP {st} s')
        ax[k].axhline(52.13, color=GREY, lw=1, ls='-.'); ax[k].text(1.1, 56, 'steady by hand, 52.13 ft', fontsize=7.5, color=GREY)
        ax[k].set_xscale('log'); ax[k].set_xlabel('MAX_TRIALS'); ax[k].set_title(ttl, fontsize=9); ax[k].legend(frameon=False, fontsize=7, loc='upper left')
    ax[0].set_ylabel('EXAM59, largest depth at 10001, ft'); ax[0].set_ylim(0, 190)
    fig.tight_layout(); fig.savefig('doc/figs/stage7.png'); plt.close(fig)
    print('stage 7 figure')

# ---------------- stage 8: manhole volume counted ----------------
S = json.load(open('engine/summary.json'))
if 'swmm_volume' in S:
    V = S['swmm_volume']
    fig, ax = plt.subplots(1, 2, figsize=(10.0, 3.6))
    labs = ['as released', 'storage only\n(stage 7)', 'storage and\nmanhole volume']
    keys = ['stock', 'storage', 'both']
    x = range(3)
    ax[0].bar([i - .2 for i in x], [V[k]['cont_gt1'] for k in keys], width=.38, color=[RED, AMBER, GREEN], label='continuity error over 1 %')
    ax[0].bar([i + .2 for i in x], [V[k]['ge1'] for k in keys], width=.38, color=[RED, AMBER, GREEN], alpha=.45, hatch='//', label='peak moves 1 ft or more, 8 to 100 trials')
    for i, k in enumerate(keys):
        ax[0].text(i - .2, V[k]['cont_gt1'] + 1, str(V[k]['cont_gt1']), ha='center', fontsize=8)
        ax[0].text(i + .2, V[k]['ge1'] + 1, str(V[k]['ge1']), ha='center', fontsize=8)
    ax[0].set_xticks(list(x)); ax[0].set_xticklabels(labs, fontsize=8); ax[0].set_ylabel('SWMM 5.2.4 models of 164')
    ax[0].legend(frameon=False, fontsize=7.5, loc='upper right'); ax[0].set_ylim(0, 70)
    C = V['cross']
    pk = [('fixed_vs_stock', 'EXTRAN III bugs fixed\nvs SWMM 5 as released'), ('storage_vs_stock', 'EXTRAN III storage\nvs SWMM 5 as released'),
          ('fixed_vs_swmmstorage', 'EXTRAN III bugs fixed\nvs SWMM 5 storage'), ('storage_vs_swmmstorage', 'both with storage')]
    y = [C[k]['mean'] for k, _ in pk]
    ax[1].barh(range(4), y, color=['#8a94a6', '#8a94a6', '#8a94a6', GREEN], height=.6)
    for i, (k, _) in enumerate(pk): ax[1].text(y[i] + .05, i, f"{y[i]:.2f} ft; {C[k]['le1']} within 1 ft", va='center', fontsize=8)
    ax[1].set_yticks(range(4)); ax[1].set_yticklabels([n for _, n in pk], fontsize=7.5); ax[1].set_xlim(0, 5.6)
    ax[1].set_xlabel('mean over 164 decks of the largest peak-depth\ndifference between the two programs, ft')
    fig.tight_layout(); fig.savefig('doc/figs/stage8.png'); plt.close(fig)
    print('stage 8 figure')

# ---------------- stage 9: the 1729 corpus ----------------
S = json.load(open('engine/summary.json'))
if 'corpus' in S:
    import csv as _csv
    R = [r for r in _csv.DictReader(open('engine/stage9_corpus.tsv'), delimiter='\t') if r['stock_status'] == 'ok' and r['patched_status'] == 'ok' and r['maxchange']]
    fig, ax = plt.subplots(1, 1, figsize=(6.0, 4.2))
    lo = 0.01; cl = lambda x: max(x, lo)
    xs = [float(r['stock_depth']) for r in R]; ys = [float(r['patched_depth']) for r in R]; ch = [float(r['maxchange']) for r in R]
    col = ['#c9ced6' if abs(c) < .1 else BLUE if c < 0 else RED for c in ch]
    ax.scatter([cl(x) for x in xs], [cl(y) for y in ys], s=9, c=col)
    ax.plot([lo, 1e5], [lo, 1e5], color=GREY, lw=.8)
    ax.set_xscale('log'); ax.set_yscale('log'); ax.set_xlim(lo, 1e5); ax.set_ylim(lo, 1e5)
    ax.set_xlabel('SWMM 5.2.4 as released: peak depth, ft\n(at the node that changes most in each model)'); ax.set_ylabel('with swmm524_manhole.patch, ft')
    C = S['corpus']
    ax.text(0.015, 3e3, f"{C['ran']} corpus models run in both\n{C['changed01']} change by 0.1 ft or more\n{C['changed1'] - C['changed1_up']} lower by a foot or more (blue)\n{C['changed1_up']} higher by a foot or more (red)", fontsize=8)
    fig.tight_layout(); fig.savefig('doc/figs/stage9.png'); plt.close(fig)
    print('stage 9 figure')
