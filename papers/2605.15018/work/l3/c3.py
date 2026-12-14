"""L3 C3: surrogate accuracy / runtime / memory analysis on the L2 pickles (+ optional rerun check).
usage: python -I c3.py quick|full OUTDIR [RERUN_DIR]
"""
import sys, os, pickle, math, json
import numpy as np
from scipy.stats import t as tdist
MODE, OUT = sys.argv[1], sys.argv[2]
RERUN = sys.argv[3] if len(sys.argv) > 3 else None
P = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
os.makedirs(OUT, exist_ok=True)
PERM, LIN, QUAD = 'permutation', 'linear_surrogate_subset', 'quadratic_surrogate_subset'
def load(f): return pickle.load(open(f, 'rb'))['results']
def table(results):
    D = {}
    for r in results:
        D[(r['n'], r['case_label'])] = r['rep_results']
    return D
def meth(rep, m):
    for x in rep['methods']:
        if x['method'] == m: return x
    return None
def ci(x):
    x = np.asarray(x, float); k = len(x); mu = x.mean()
    if k < 2: return mu, mu, mu
    h = tdist.ppf(0.975, k - 1) * x.std(ddof=1) / math.sqrt(k); return mu, mu - h, mu + h
def cmp(a, b):
    """'lower' if a's interval is entirely below b's, 'higher' if entirely above, else 'tie'"""
    ma, la, ha = ci(a); mb, lb, hb = ci(b)
    if ma < mb and ha < lb: return 'lower'
    if ma > mb and la > hb: return 'higher'
    return 'tie'
def per(rows, mname, f): return [f(meth(rep, mname), rep) for rep in rows]
def judged(thr_tie, hold_ge, dn_ge, a, b, c):  # a: favourable count, b: unfavourable count, c: tie count
    if c > thr_tie: return 'inconclusive (ties)'
    if a >= hold_ge: return 'holds'
    if b >= dn_ge: return 'does not hold'
    return 'inconclusive'
L = []
if MODE == 'quick':
    d = table(load(f'{P}/results/quick/surrogate/surrogate.pkl'))
    L.append('C3 VERDICT: QUICK-ONLY, no verdict (smoke test on results/quick/surrogate; 1 rep, no intervals)')
    L.append(f'cases loaded: {len(d)}; methods: {[x["method"] for x in list(d.values())[0][0]["methods"]]}')
    open(f'{OUT}/VERDICT_c3.txt', 'w').write('\n'.join(L) + '\n'); print('\n'.join(L)); sys.exit(0)

d1 = table(load(f'{P}/results/full/surrogate/surrogate.pkl'))
d2 = table(load(f'{P}/results/full/surrogate_n128_quad/surrogate.pkl'))
# reference check: perm and linear identical at n=128 in both pickles
refmax = 0.0; refok = True
for key, reps2 in d2.items():
    if key not in d1: refok = False; continue
    for ra, rb in zip(d1[key], reps2):
        for m in (PERM, LIN):
            for f in ('final_are', 'unique_utility_evals'):
                refmax = max(refmax, abs(meth(ra, m)[f] - meth(rb, m)[f]))
        refmax = max(refmax, abs(ra['B'] - rb['B']))
refok = refok and refmax <= 1e-12 and len([k for k in d2 if k in d1]) == 8
# pairs
pairs = []   # (n, case, surrogate, reps_source)
for (n, case), reps in sorted(d1.items()):
    if n == 64:
        pairs += [(n, case, LIN, reps), (n, case, QUAD, reps)]
for (n, case), reps in sorted(d2.items()):   # n=128: linear from first pickle (identical), quadratic from second
    pairs += [(n, case, LIN, d1[(n, case)]), (n, case, QUAD, reps)]
res = []
for n, case, s, reps in pairs:
    pr = d1[(n, case)] if n == 64 else d1[(n, case)]
    # permutation reps from the first pickle (same as in second, checked)
    perm_are = [meth(r, PERM)['final_are'] for r in pr]; s_are = [meth(r, s)['final_are'] for r in reps]
    perm_t = [meth(r, PERM)['elapsed_seconds'] for r in pr]; s_t = [meth(r, s)['elapsed_seconds'] for r in reps]
    s_tc = [meth(r, s)['elapsed_seconds'] + r['sampling_seconds'] for r in reps]
    A = cmp(s_are, perm_are); Bu = cmp(s_t, perm_t); Bc = cmp(s_tc, perm_t)
    frac = float(np.mean([meth(r, s)['unique_utility_evals'] / r['B'] for r in reps]))
    res.append(dict(n=n, case=case, s=s, A=A, Bu=Bu, Bc=Bc, are_s=float(np.mean(s_are)), are_p=float(np.mean(perm_are)),
                    t_s=float(np.mean(s_t)), t_sc=float(np.mean(s_tc)), t_p=float(np.mean(perm_t)), frac=frac,
                    mem=float(np.mean([meth(r, s)['fit_diagnostics']['proxy_tracemalloc_peak_mb'] for r in reps])),
                    tot=float(np.mean([meth(r, s)['total_utility_evals'] for r in reps])), uniq=float(np.mean([meth(r, s)['unique_utility_evals'] for r in reps])),
                    delta=float(np.mean([meth(r, s)['fit_diagnostics']['proxy_fit_peak_delta_mb'] for r in reps]))))
npairs = len(res)
Aw = sum(x['A'] == 'lower' for x in res); Ad = sum(x['A'] == 'higher' for x in res); At = sum(x['A'] == 'tie' for x in res)
vA = judged(8, 20, 20, Aw, Ad, At)
vB = {}
for acc, key in (('uncharged', 'Bu'), ('charged', 'Bc')):
    sl = sum(x[key] == 'higher' for x in res); fa = sum(x[key] == 'lower' for x in res); ti = sum(x[key] == 'tie' for x in res)
    vB[acc] = (judged(8, 20, 20, sl, fa, ti), sl, fa, ti)
a, b = vB['uncharged'][0], vB['charged'][0]
vBo = 'holds' if a == b == 'holds' else 'does not hold' if a == b == 'does not hold' else 'inconclusive'
# B'
units = []
for n in (64, 128):
    for (nn, case) in sorted(k for k in d1 if k[0] == n):
        qreps = d1[(nn, case)] if n == 64 else d2[(nn, case)]
        lreps = d1[(nn, case)]
        qm = [meth(r, QUAD)['fit_diagnostics']['proxy_tracemalloc_peak_mb'] for r in qreps]; lm = [meth(r, LIN)['fit_diagnostics']['proxy_tracemalloc_peak_mb'] for r in lreps]
        qt = [meth(r, QUAD)['elapsed_seconds'] for r in qreps]; lt = [meth(r, LIN)['elapsed_seconds'] for r in lreps]
        units.append(dict(n=n, case=case, mem=cmp(qm, lm), qm=float(np.mean(qm)), lm=float(np.mean(lm)), qt=float(np.mean(qt)), lt=float(np.mean(lt)), tcmp=cmp(qt, lt)))
ql = sum(u['mem'] == 'higher' for u in units); ll = sum(u['mem'] == 'lower' for u in units); bt = sum(u['mem'] == 'tie' for u in units)
if bt > 4: vBp = 'inconclusive (ties)'
elif ql >= 13: vBp = 'holds'
elif ll >= 9 or ql <= 4: vBp = 'does not hold'
else: vBp = 'inconclusive'
vs = [vA, vBo, vBp]
whole = 'holds' if all(v == 'holds' for v in vs) else 'does not hold' if any(v == 'does not hold' for v in vs) else 'inconclusive'
if not refok: whole = 'inconclusive (reference check failed)'
weakA = abs(max(Aw, Ad) - 20) <= 2 if (Aw >= 20 or Ad >= 20 or True) else False
def weak(cnt, thr): return abs(cnt - thr) <= 2
L.append('C3 scope: every verdict below applies to n <= 128 ONLY. The "remarkable" overhead in Table 1 is at n=1024, which this machine cannot run.')
L.append(f'C3 VERDICT (n<=128): {whole}')
L.append(f'  A (accuracy, allotted matched budget B, {npairs} pairs): {vA}  [surrogate-wins {Aw}, direct-wins {Ad}, ties {At}]  weak={weak(Aw, 20) or weak(Ad, 20)}')
for acc in ('uncharged', 'charged'):
    v_, sl, fa, ti = vB[acc]; L.append(f'  B ({acc} time): {v_}  [slower {sl}, faster {fa}, ties {ti}]  weak={weak(sl, 20) or weak(fa, 20)}')
L.append(f'  B overall (both accountings must agree): {vBo}')
L.append(f"  B' (memory quad vs lin, {len(units)} units): {vBp}  [quad-larger {ql}, lin-larger {ll}, ties {bt}]  weak={weak(ql, 13) or weak(ll, 9)}")
L.append('Reading of "in most cases"/"could introduce": share >= 0.6 of pairs (20 of 32; 13 of 16 units for B\'), stricter than "most" (>0.5) and than the modal "could introduce"; chosen in the rule so one or two pairs near one half do not decide.')
L.append('Rule was written after L2 summaries were read (not blind). Strength capped at MODERATE.')
L.append(f'reference check (perm+linear n=128 identical in both pickles, max abs diff {refmax:.3g}): {"PASS" if refok else "FAIL"}')
L.append('Per pair: n | case | surrogate | A | B_unch | B_chg | ARE_sur ARE_perm | t_sur t_sur+samp t_perm | frac_B_spent | tot_calls uniq_calls | mem_MB')
for x in res:
    L.append(f'{x["n"]} | {x["case"]} | {x["s"].split("_")[0]} | {x["A"]} | {x["Bu"]} | {x["Bc"]} | {x["are_s"]:.4f} {x["are_p"]:.4f} | {x["t_s"]:.2f} {x["t_sc"]:.2f} {x["t_p"]:.2f} | {x["frac"]:.3f} | {x["tot"]:.0f} {x["uniq"]:.0f} | {x["mem"]:.1f}')
L.append("B' units: n | case | quad_mem_MB lin_mem_MB | mem cmp | quad_time lin_time | time cmp (reported)")
for u in units: L.append(f'{u["n"]} | {u["case"]} | {u["qm"]:.1f} {u["lm"]:.1f} | {u["mem"]} | {u["qt"]:.2f} {u["lt"]:.2f} | {u["tcmp"]}')
L.append('Reported 4: proxy_fit_peak_delta_mb mean by surrogate: ' + ', '.join(f'{s.split("_")[0]}={np.mean([x["delta"] for x in res if x["s"]==s]):.2f}' for s in (LIN, QUAD)))
L.append('Reported 2 (matched wall-clock): pairs where permutation time < surrogate time (direct MC had less time): ' + str(sum(x['t_p'] < x['t_s'] for x in res)) + f'/{npairs}; pairs where permutation time > surrogate time (direct MC had more time than the surrogate): ' + str(sum(x['t_p'] > x['t_s'] for x in res)) + f'/{npairs}')
L.append('Reported 3: mean fraction of B spent: ' + ', '.join(f'{s.split("_")[0]}={np.mean([x["frac"] for x in res if x["s"]==s]):.3f}' for s in (LIN, QUAD)))
L.append('Reported 6: Table 1 values at n=1024 not run (memory).')

# Reported 1: spent-budget accuracy from the rerun with 400 checkpoints
if RERUN and os.path.exists(f'{RERUN}/surrogate.pkl'):
    rr = table(load(f'{RERUN}/surrogate.pkl')); mx = 0.0; ok = True
    for key in d1:
        if key not in rr: ok = False; continue
        src = d1[key] if (key[0] == 64) else d1[key]
        for ra, rb in zip(src, rr[key]):
            ms = (PERM, LIN, QUAD) if key[0] == 64 else (PERM, LIN)
            mm = [m for m in ms if meth(ra, m) and meth(rb, m)]
            for m in mm:
                for f in ('final_are', 'unique_utility_evals'): mx = max(mx, abs(meth(ra, m)[f] - meth(rb, m)[f]))
            mx = max(mx, abs(ra['B'] - rb['B']))
    for key, reps in d2.items():
        for ra, rb in zip(reps, rr.get(key, [])):
            for m in (QUAD,):
                if meth(ra, m) and meth(rb, m):
                    for f in ('final_are', 'unique_utility_evals'): mx = max(mx, abs(meth(ra, m)[f] - meth(rb, m)[f]))
    L.append(f'Reported 1 (spent-budget accuracy): rerun reproduction check max abs diff of B, unique_utility_evals, final_are vs L2 pickles = {mx:.3g} -> ' + ('reproduced' if ok and mx <= 1e-12 else 'NOT REPRODUCIBLE; item 1 not reported'))
    if ok and mx <= 1e-12:
        sw = sd = st_ = na = 0; lines = []
        for n, case, s, reps in pairs:
            rrr = rr[(n, case)]; pe = []; se = []
            for r in rrr:
                p = meth(r, PERM); sm = meth(r, s)
                act = np.array(p['unique_checkpoint_actual_curve']); ok_ = np.where(act <= sm['unique_utility_evals'])[0]
                if len(ok_) == 0: continue
                pe.append(p['are_by_unique_curve'][ok_[-1]]); se.append(sm['final_are'])
            if len(pe) < len(rrr): na += 1; continue
            c = cmp(se, pe); sw += c == 'lower'; sd += c == 'higher'; st_ += c == 'tie'
            lines.append(f'{n} | {case} | {s.split("_")[0]} | direct MC at spent budget ARE {np.mean(pe):.4f} vs surrogate {np.mean(se):.4f} | {c}')
        L.append(f'  spent-budget comparison: surrogate-wins {sw}, direct-wins {sd}, ties {st_}, pairs without a checkpoint at or below spend {na} (of {npairs})')
        L += ['  ' + x for x in lines]
else:
    L.append('Reported 1 (spent-budget accuracy): rerun not available in this mode/run (see run log); nothing reported.')
open(f'{OUT}/VERDICT_c3.txt', 'w').write('\n'.join(L) + '\n'); print('\n'.join(L))
