#!/usr/bin/env python3
"""summarize.py - build engine/summary.json, the numbers the findings document quotes, from
engine/sweep7.tsv, sweep4.tsv (stage 1) and sweep2_7.tsv, sweep2_4.tsv (stage 2).
Run from the project root with python3 -I."""
import csv, json, math
def g(x):
    try:
        v = float(x); return v if math.isfinite(v) else float('nan')
    except (ValueError, TypeError): return float('nan')
ok = lambda v: v == v
rd = lambda f: list(csv.DictReader(open(f), delimiter='\t'))
S = {}
for name in ('sweep7', 'sweep4'):
    R = rd(f'engine/{name}.tsv'); sur = [r for r in R if g(r['sursteps']) > 0]
    S[name] = {'decks': len(R), 'finished': sum(r['finished'] == '1' for r in R), 'with_surcharge': len(sur),
        'sursteps': int(sum(g(r['sursteps']) for r in sur)), 'blind_steps': int(sum(g(r['blind']) for r in sur)), 'limit_steps': int(sum(g(r['limit']) for r in sur)),
        'blind_decks': sum(g(r['blind']) > 0 for r in sur), 'limit_decks': sum(g(r['limit']) > 0 for r in sur),
        'floor_decks': sum(g(r['floor']) > 0 for r in R), 'clamp_decks': sum(g(r['nclamp']) > 0 for r in R),
        'overrun': sum(r['icyc'] != r['ntcyc'] for r in R), 'patch_changed': sum(r['patch_same'] == '0' for r in R),
        'pumpit': [(r['deck'], int(g(r['pumpit']))) for r in R if g(r['pumpit']) > 0],
        'weir': [(r['deck'], int(g(r['weir_sub'])), int(g(r['weir95']))) for r in R if g(r['weir_sub']) > 0]}
R = rd('engine/sweep7.tsv')
S['ex7'] = [{'ex': r['deck'].replace('ex', 'Example '), 'cont': r['cont_pct'], 'sur': round(g(r['vol_sur'])), 'free': round(g(r['vol_free'])),
             'rep': round(-g(r['cont_pct']) * g(r['sumqin']) / 100), 'resid': round(g(r['resid'])), 'clamp': round(g(r['clampft3'])), 'nclamp': int(g(r['nclamp']))} for r in R]
R4 = rd('engine/sweep4.tsv')
S['worst4'] = sorted([(g(r['worst']), r['deck'], g(r['worst_err']), g(r['worst_tol'])) for r in R4 if ok(g(r['worst']))], reverse=True)[:3]
for name, key in (('sweep2_7', 'rev7'), ('sweep2_4', 'rev4')):
    R = rd(f'engine/{name}.tsv'); fired = [r for r in R if g(r['nrev']) > 0]; ch = [r for r in R if r['changed'] == '1']
    dd = lambda r: g(r['worst_depth_norev']) - g(r['worst_depth_printed'])
    mv = [r for r in ch if ok(dd(r)) and abs(dd(r)) >= 0.1]; mv1 = [r for r in mv if abs(dd(r)) >= 1]
    fin = [g(r['revmax_cfs']) for r in fired if ok(g(r['revmax_cfs']))]
    ca = lambda x: abs(g(x)) if ok(g(x)) else float('inf')
    tot = lambda k: int(sum(g(r[k]) for r in R if ok(g(r[k]))))
    S[key] = {'decks': len(R), 'fired_decks': len(fired), 'firings': tot('nrev'), 'ge1': sum(v >= 1 for v in fin), 'ge10': sum(v >= 10 for v in fin),
        'max_cfs': max(fin) if fin else 0, 'changed': len(ch), 'moved01': len(mv), 'moved1': len(mv1),
        'lower1': sum(dd(r) < 0 for r in mv1), 'higher1': sum(dd(r) > 0 for r in mv1),
        'cont_better': sum(ca(r['cont_norev']) < ca(r['cont_printed']) - 0.005 for r in ch), 'cont_worse': sum(ca(r['cont_norev']) > ca(r['cont_printed']) + 0.005 for r in ch),
        'tolz_decks': sum(g(r['tolzero']) > 0 for r in R), 'tolz_steps': tot('tolzero'), 'tolz_limit': tot('tolzero_limit'), 'limit': tot('limit'), 'sursteps': tot('sursteps')}
    if key == 'rev7':
        S['split7'] = [{'ex': r['deck'].replace('ex', 'Example '), 'sur': round(g(r['vol_sur'])), 'survol': round(g(r['survol'])), 'resid': round(-g(r['resid']))} for r in R]
    if key == 'rev4':
        e = next(r for r in R if r['deck'] == 'EXAM57')
        S['exam57'] = {'printed': g(e['worst_depth_printed']), 'norev_printed': g(e['worst_depth_norev']), 'fired': int(g(e['nrev'])), 'max_cfs': g(e['revmax_cfs']),
                       'rev_ft3': round(g(e['rev_ft3'])), 'inflow_ft3': round(g(e['sumqin'])),
                       # the bugs-fixed pair, the hand estimate and the earlier SWMM 5 figure are entered from their own runs:
                       # bin/extran3_fixed and bin/x3nr_port_fixed on EXAM57; engine/exam57_hand.out; verify/ of the workbench (v1.4.0 sweep)
                       'fixed': 17.87, 'norev_fixed': 8.12, 'hand_lo': 6.10, 'hand_hi': 8.93, 'swmm5_earlier': 6.75}
def clean(o):
    if isinstance(o, float): return o if math.isfinite(o) else None
    if isinstance(o, dict): return {k: clean(v) for k, v in o.items()}
    if isinstance(o, (list, tuple)): return [clean(v) for v in o]
    return o
json.dump(clean(S), open('engine/summary.json', 'w'), indent=1, allow_nan=False)
print('summary.json written;', 'EXAM57', S['exam57'])

# ---- stage 3: EPA SWMM 5.2.4 as the reference (engine/sweep3_*.tsv) ----
import os
if os.path.exists('engine/sweep3_4.tsv'):
    S = json.load(open('engine/summary.json'))
    KS = ('printed', 'fixed', 'norev', 'norev_fixed')
    for name, key in (('sweep3_7', 'ref7'), ('sweep3_4', 'ref4')):
        R = rd(f'engine/{name}.tsv')
        C = [r for r in R if int(r['compared']) > 0 and all(ok(g(r[k + '_max'])) for k in KS)]
        def pair(a, b, col, tol):
            c = s_ = f = c1 = f1 = 0; worst_f = 0.0
            for r in C:
                x, y = g(r[a + col]), g(r[b + col])
                if y < x - tol: c += 1; c1 += (x - y >= 1)
                elif y > x + tol: f += 1; f1 += (y - x >= 1); worst_f = max(worst_f, y - x)
                else: s_ += 1
            return {'closer': c, 'same': s_, 'further': f, 'closer1': c1, 'further1': f1, 'worst_further': round(worst_f, 2)}
        S[key] = {'decks': len(R), 'swmm_ran': sum(int(r['swmm_nodes']) > 0 for r in R), 'swmm_errors': sum(1 for r in R if r['swmm_error']), 'comparable': len(C),
            'nodes': sum(int(r['compared']) for r in C),
            'eng': {k: {'median_of_medians': round(sorted(g(r[k + '_median']) for r in C)[len(C) // 2], 3), 'mean_worst': round(sum(g(r[k + '_max']) for r in C) / len(C), 2),
                        'le1': sum(g(r[k + '_max']) <= 1 for r in C), 'gt5': sum(g(r[k + '_max']) > 5 for r in C)} for k in KS},
            'norev_vs_printed': pair('printed', 'norev', '_max', 0.05), 'norevfixed_vs_fixed': pair('fixed', 'norev_fixed', '_max', 0.05),
            'fixed_vs_printed': pair('printed', 'fixed', '_max', 0.05), 'norevfixed_vs_printed': pair('printed', 'norev_fixed', '_max', 0.05)}
        if key == 'ref4':
            pick = lambda d: next(r for r in R if r['deck'] == d)
            S['ref_decks'] = {d: {k: {'max': g(pick(d)[k + '_max']), 'node': pick(d)[k + '_worst_node'], 'extran': g(pick(d)[k + '_worst_extran']), 'swmm': g(pick(d)[k + '_worst_swmm'])} for k in KS}
                              for d in ('EXAM57', 'EXAM59', 'SWMM4_EXAM59', 'EXAM68', 'EXAM64')}
            # SWMM 5's own routing continuity, and the same comparison on the decks where it closes within 1 %
            sc = [abs(g(r['swmm_cont'])) for r in R if ok(g(r['swmm_cont']))]
            S['ref4']['swmm_cont'] = {'gt1': sum(x > 1 for x in sc), 'gt5': sum(x > 5 for x in sc), 'max': round(max(sc), 1)}
            allC = C; C = [r for r in allC if ok(g(r['swmm_cont'])) and abs(g(r['swmm_cont'])) <= 1]
            S['ref4']['clean'] = {'decks': len(C), 'norevfixed_vs_fixed': pair('fixed', 'norev_fixed', '_max', 0.05), 'fixed_vs_printed': pair('printed', 'fixed', '_max', 0.05),
                                  'mean_worst': {k: round(sum(g(r[k + '_max']) for r in C) / len(C), 2) for k in KS}}
            C = allC
            S['ref4']['same_all4'] = sum(1 for r in C if max(g(r[k + '_max']) for k in KS) - min(g(r[k + '_max']) for k in KS) <= 0.05)
            S['ref4']['big_left'] = [[r['deck'], g(r['norev_fixed_max']), r['norev_fixed_worst_node'], g(r['norev_fixed_worst_extran']), g(r['norev_fixed_worst_swmm'])]
                                     for r in sorted(C, key=lambda r: -g(r['norev_fixed_max']))[:6]]
            S['ref4']['further'] = [[r['deck'], round(g(r['norev_fixed_max']) - g(r['fixed_max']), 2)] for r in sorted(C, key=lambda r: g(r['fixed_max']) - g(r['norev_fixed_max'])) if g(r['norev_fixed_max']) > g(r['fixed_max']) + 0.05]
    json.dump(clean(S), open('engine/summary.json', 'w'), indent=1, allow_nan=False)
    print('stage 3:', {k: S['ref4'][k] for k in ('comparable', 'nodes', 'norev_vs_printed', 'norevfixed_vs_fixed', 'fixed_vs_printed')}); print(S['ref4']['eng']); print(S['ref7']['eng'])

# ---- stage 4: which fix, which form of the rule, SURTOL (engine/stage4_*.tsv) ----
if os.path.exists('engine/stage4_fixes.tsv'):
    S = json.load(open('engine/summary.json'))
    def cmp(R, a, b, tol=0.05):
        c = s_ = f = c1 = f1 = 0; wf = 0.0; ma = mb = 0.0; n = 0; top = []; inf = 0; g5 = 0
        for r in R:
            x, y = g(r[a + '_max']), g(r[b + '_max'])
            if not ok(x) or not ok(y): inf += 1; continue
            n += 1; ma += x; mb += y; g5 += y > 5
            if y < x - tol: c += 1; c1 += (x - y >= 1); top.append([r['deck'], round(x - y, 2)])
            elif y > x + tol: f += 1; f1 += (y - x >= 1); wf = max(wf, y - x); top.append([r['deck'], round(x - y, 2)])
            else: s_ += 1
        top.sort(key=lambda t: -abs(t[1]))
        return {'closer': c, 'same': s_, 'further': f, 'closer1': c1, 'further1': f1, 'worst_further': round(wf, 2),
                'mean': round(mb / n, 2) if n else None, 'gt5': g5, 'overflow': inf, 'top': top[:3]}
    R = rd('engine/stage4_fixes.tsv')
    S['fixes'] = {v: cmp(R, 'printed', v) for v in 'trapz exp rect headb vleft itmax pump pumpdry rectcap vinit corrected'.split()}
    R = rd('engine/stage4_rule.tsv')
    S['rule'] = {b: {v: cmp(R, f'{b}_kk', f'{b}_{v}') for v in 'kr ka ks rk rr ra rs ak ar aa as sk sr sa ss'.split()} for b in ('fixed', 'port')}
    for v in ('ok', 'hk', 'tk'): S['rule']['fixed'][v] = cmp(R, 'fixed_kk', f'fixed_{v}')
    S['rule']['fixed']['kk'] = cmp(R, 'fixed_kk', 'fixed_kk')
    S['rule']['further_rk'] = [[r['deck'], round(g(r['fixed_rk_max']) - g(r['fixed_kk_max']), 2)] for r in sorted(R, key=lambda r: g(r['fixed_kk_max']) - g(r['fixed_rk_max'])) if g(r['fixed_rk_max']) > g(r['fixed_kk_max']) + 0.05]
    R = rd('engine/stage4_surtol.tsv')
    S['surtol'] = {'t05': cmp(R, 't50', 't05'), 't005': cmp(R, 't50', 't005'), 'mean50': round(sum(g(r['t50_max']) for r in R) / len(R), 2)}
    S['exam59'] = [dict(r) for r in rd('engine/exam59_surtol.tsv')]
    S['leftover'] = {k: len(v) for k, v in json.load(open('engine/leftover_classes.json')).items()}
    json.dump(clean(S), open('engine/summary.json', 'w'), indent=1, allow_nan=False)
    print('stage 4:', {k: (v['closer'], v['same'], v['further'], v['mean']) for k, v in S['fixes'].items()})
    print({k: (v['closer'], v['further'], v['mean'], v['overflow']) for k, v in S['rule']['fixed'].items()})
    print(S['surtol']['t05'], S['surtol']['mean50'], S['leftover'])

# ---- stage 5: the pass limit (engine/stage5_*.tsv) ----
if os.path.exists('engine/stage5_itmax.tsv'):
    S = json.load(open('engine/summary.json'))
    R = rd('engine/stage5_itmax.tsv')
    S['itmax'] = {'i8': cmp(R, 'i30', 'i8'), 'i100': cmp(R, 'i30', 'i100'), 'mean30': round(sum(g(r['i30_max']) for r in R) / len(R), 2),
                  'not30': sum(1 for r in R if abs(g(r['i30_max']) - g(next(x for x in rd('engine/sweep3_4.tsv') if x['deck'] == r['deck'])['fixed_max'])) > 1e-6)}
    T = rd('engine/stage5_swmm_trials.tsv'); mv = [g(r['maxmove8_100']) for r in T if ok(g(r['maxmove8_100']))]
    S['trials'] = {'models': len(mv), 'ge01': sum(abs(m) >= .1 for m in mv), 'ge1': sum(abs(m) >= 1 for m in mv), 'up1': sum(m >= 1 for m in mv), 'down1': sum(m <= -1 for m in mv),
                   'ge5': sum(abs(m) >= 5 for m in mv), 'ge1_30': sum(g(r['maxmove8_30']) >= 1 for r in T if ok(g(r['maxmove8_30']))),
                   'top': [[r['model'], r['node'], g(r['depth8']), g(r['depth30']), g(r['depth100'])] for r in sorted(T, key=lambda r: -abs(g(r['maxmove8_100']) or 0))[:6]]}
    S['e59p'] = [dict(r) for r in rd('engine/stage5_exam59.tsv')]
    tr = rd('engine/stage5_trace.tsv')
    S['trace'] = {'c1536_p0': [g(tr[0]['ERROR']), g(tr[0]['y10001'])], 'c1536_p30': [g(tr[30]['ERROR']), g(tr[30]['y10001'])], 'tol': g(tr[0]['TOL']),
                  'c1538_p30': [g(tr[-1]['ERROR']), g(tr[-1]['y10001'])]}
    json.dump(clean(S), open('engine/summary.json', 'w'), indent=1, allow_nan=False)
    print('stage 5:', S['itmax']['i8'], S['itmax']['i100'], S['itmax']['mean30'], S['itmax']['not30']); print(S['trials']); print(S['trace'])

# ---- stage 6: manhole storage at surcharged junctions (engine/stage6_*.tsv) ----
if os.path.exists('engine/stage6_storage.tsv'):
    S = json.load(open('engine/summary.json'))
    R = rd('engine/stage6_storage.tsv')
    S['storage'] = {'vs_fixed': cmp(R, 'fixed', 'st_card'), 'nr_vs_fixed': cmp(R, 'fixed', 'st_nr'),
                    'nr_overflow': [r['deck'] for r in R if not ok(g(r['st_nr_max']))],
                    'nr_mean_finite': round(sum(g(r['st_nr_max']) for r in R if ok(g(r['st_nr_max']))) / sum(1 for r in R if ok(g(r['st_nr_max']))), 2),
                    'le1': sum(g(r['st_card_max']) <= 1 for r in R), 'gt5': sum(g(r['st_card_max']) > 5 for r in R)}
    for k in ('nostorage', 'storage'):
        v = [g(r['passmove_' + k]) for r in R]
        S['storage']['pass_' + k] = {'ge01': sum(x >= .1 for x in v), 'ge1': sum(x >= 1 for x in v), 'ge5': sum(x >= 5 for x in v)}
    S['grid59'] = [dict(r) for r in rd('engine/stage6_exam59_grid.tsv')]
    json.dump(clean(S), open('engine/summary.json', 'w'), indent=1, allow_nan=False)
    print('stage 6:', {k: v for k, v in S['storage'].items() if k not in ('vs_fixed', 'nr_vs_fixed')}); print(S['storage']['vs_fixed']); print(S['storage']['nr_vs_fixed'])

# ---- stage 7: the storage trial in EPA SWMM 5.2.4 (engine/stage7_*.tsv) ----
if os.path.exists('engine/stage7_swmm_storage_trials.tsv'):
    S = json.load(open('engine/summary.json'))
    def tstats(p):
        T = rd(p); mv = [g(r['maxmove8_100']) for r in T if ok(g(r['maxmove8_100']))]
        c8 = [abs(g(r['cont8'])) for r in T if ok(g(r['cont8']))]
        return {'models': len(mv), 'ge01': sum(abs(m) >= .1 for m in mv), 'ge1': sum(abs(m) >= 1 for m in mv), 'ge5': sum(abs(m) >= 5 for m in mv),
                'ge1_30': sum(g(r['maxmove8_30']) >= 1 for r in T if ok(g(r['maxmove8_30']))), 'cont_gt1': sum(x > 1 for x in c8), 'cont_gt5': sum(x > 5 for x in c8)}
    A = {r['model']: r for r in rd('engine/stage5_swmm_trials.tsv')}; B = {r['model']: r for r in rd('engine/stage7_swmm_storage_trials.tsv')}
    dd = [abs(g(B[m]['cont8'])) - abs(g(A[m]['cont8'])) for m in A if ok(g(A[m]['cont8'])) and ok(g(B[m]['cont8']))]
    S['swmm_storage'] = {'stock': tstats('engine/stage5_swmm_trials.tsv'), 'storage': tstats('engine/stage7_swmm_storage_trials.tsv'),
                         'cont_worse': sum(d > .1 for d in dd), 'cont_better': sum(d < -.1 for d in dd), 'cont_same': sum(abs(d) <= .1 for d in dd)}
    G = rd('engine/stage7_exam59_swmm_grid.tsv')
    S['swmm_grid59'] = [{'engine': r['engine'], 'step': r['step_s'], 'trials': r['trials'], 'depth': g(r['depth']), 'cont': g(r['continuity_pct'])} for r in G if r['node'] == '10001']
    json.dump(clean(S), open('engine/summary.json', 'w'), indent=1, allow_nan=False)
    print('stage 7:', S['swmm_storage'])

# ---- stage 8: manhole volume in SWMM 5's mass balance (engine/stage8_*.tsv) ----
if os.path.exists('engine/stage8_swmm_volume_trials.tsv'):
    S = json.load(open('engine/summary.json'))
    def tst(p):
        T = rd(p); mv = [g(r['maxmove8_100']) for r in T if ok(g(r['maxmove8_100']))]
        c8 = sorted(abs(g(r['cont8'])) for r in T if ok(g(r['cont8'])))
        return {'ge1': sum(abs(m) >= 1 for m in mv), 'ge5': sum(abs(m) >= 5 for m in mv), 'cont_gt1': sum(x > 1 for x in c8), 'cont_gt5': sum(x > 5 for x in c8),
                'cont_mean': round(sum(c8) / len(c8), 2), 'cont_median': round(c8[len(c8) // 2], 2)}
    A = {r['model']: r for r in rd('engine/stage5_swmm_trials.tsv')}; B = {r['model']: r for r in rd('engine/stage8_swmm_volume_trials.tsv')}
    dd = [abs(g(B[m]['cont8'])) - abs(g(A[m]['cont8'])) for m in A if ok(g(A[m]['cont8'])) and ok(g(B[m]['cont8']))]
    X = rd('engine/stage8_cross.tsv')
    def cs(k):
        v = [g(r[k]) for r in X if ok(g(r[k]))]
        return {'mean': round(sum(v) / len(v), 2), 'le1': sum(x <= 1 for x in v), 'gt5': sum(x > 5 for x in v)}
    S['swmm_volume'] = {'stock': tst('engine/stage5_swmm_trials.tsv'), 'storage': tst('engine/stage7_swmm_storage_trials.tsv'), 'both': tst('engine/stage8_swmm_volume_trials.tsv'),
                        'cont_worse': sum(d > .1 for d in dd), 'cont_better': sum(d < -.1 for d in dd), 'cont_same': sum(abs(d) <= .1 for d in dd), 'worst_worse': round(max(dd), 2),
                        'cross': {k: cs(k) for k in ('fixed_vs_stock', 'storage_vs_stock', 'storage_vs_swmmstorage', 'fixed_vs_swmmstorage')}}
    json.dump(clean(S), open('engine/summary.json', 'w'), indent=1, allow_nan=False)
    print('stage 8:', S['swmm_volume'])

# ---- stage 9: the 1729 corpus, manhole area, quality (engine/stage9_*) ----
if os.path.exists('engine/stage9_corpus_summary.json'):
    S = json.load(open('engine/summary.json'))
    C = json.load(open('engine/stage9_corpus_summary.json'))
    M = rd('engine/stage9_corpus_moved.tsv')
    import collections as _c
    kinds = _c.Counter((r['kind'], 'up' if g(r['change']) > 0 else 'down') for r in M)
    C['kinds'] = {f'{k[0]}|{k[1]}': v for k, v in kinds.items()}
    A = rd('engine/stage9_area.tsv')
    C['area'] = [{'model': r['model'], 'build': r['build'], 'area': r['area_ft2'], 'move': g(r['move']), 'cont8': g(r['cont8'])} for r in A]
    Q = rd('engine/stage9_quality.tsv')
    C['quality'] = {'models': len(Q), 'worse': sum(1 for r in Q if r['stock_quality_cont'] and r['patched_quality_cont'] and
                    max(abs(float(x)) for x in r['patched_quality_cont'].split()) > max(abs(float(x)) for x in r['stock_quality_cont'].split()) + 0.5)}
    S['corpus'] = C
    json.dump(clean(S), open('engine/summary.json', 'w'), indent=1, allow_nan=False)
    print('stage 9:', C['kinds'], C['quality'])
