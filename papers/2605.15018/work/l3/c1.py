"""L3 C1: brute-force check of GPASV eq.(gpasv), PVF, Thm 2 limit, DAG->PASV reduction.
Reference implementation R is written from the paper's formulas (main.tex eq. gpasv, pasv-prelim, Thm hard-limit),
not from the authors' code. The authors' sampler is imported only for the reported code-vs-R comparison.
usage: python -I c1.py quick|full OUTDIR
"""
import sys, itertools, json, math, importlib.util, os
import numpy as np

MODE, OUT = sys.argv[1], sys.argv[2]
P = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
NS = [3, 4] if MODE == 'quick' else [3, 4, 5, 6]
NG = 5 if MODE == 'quick' else 20
BETAS_PVF = [0.0, 0.5, 2.0, 10.0]
BETAS_LIM = [10.0, 20.0, 50.0]
rng_g = np.random.default_rng(0)   # graphs
rng_l = np.random.default_rng(1)   # lambda

def lse(x):
    x = np.asarray(x, float); m = x.max()
    return m + np.log(np.exp(x - m).sum())

def perms(n): return list(itertools.permutations(range(n)))

# ---------- reference implementation R (from paper formulas) ----------
def Vpi(pi, w):
    """V_omega(pi) = sum_{i!=j} w_ij 1[j before i]"""
    pos = {p: i for i, p in enumerate(pi)}; n = len(pi); s = 0.0
    for i in range(n):
        for j in range(n):
            if i != j and pos[j] < pos[i]: s += w[i, j]
    return s

def Vk(k, S, w):
    """V_omega(k;S) = sum_{j in S} w_kj"""
    return sum(w[k, j] for j in S)

def logw_gpasv(pi, w, lam, beta):
    """log of unnormalised eq.(gpasv): prod_t Part1 * Part2"""
    lw = 0.0
    for t in range(len(pi)):
        S = pi[:t + 1]
        v = np.array([Vk(k, S, w) for k in S]); l = np.log([lam[k] for k in S])
        vt = Vk(pi[t], S, w)
        part1 = math.log(lam[pi[t]]) - beta * vt - lse(l - beta * v)
        part2 = lse(-beta * v)
        lw += part1 + part2
    return lw

def pmf_R(w, lam, beta, P_):
    lw = np.array([logw_gpasv(p, w, lam, beta) for p in P_])
    return np.exp(lw - lse(lw))

# ---------- limits, from definitions ----------
TOL = 1e-9
def thm2_unnorm(w, lam, P_):
    """Thm 2 closed form: 1[pi in argmin V] * prod_t lam_{pi_t}|M(S_t)|/sum_{M} lam, brute force argmin."""
    V = np.array([Vpi(p, w) for p in P_]); vmin = V.min(); out = np.zeros(len(P_))
    for a, p in enumerate(P_):
        if V[a] > vmin + TOL: continue
        f = 1.0
        for t in range(len(p)):
            S = p[:t + 1]; v = np.array([Vk(k, S, w) for k in S]); M = [S[i] for i in np.where(v <= v.min() + TOL)[0]]
            f *= lam[p[t]] * len(M) / sum(lam[k] for k in M)
        out[a] = f
    return out

def closure(adj):
    n = len(adj); R = adj.copy().astype(bool)
    for k in range(n):
        for i in range(n):
            for j in range(n):
                if R[i, k] and R[k, j]: R[i, j] = True
    return R

def pasv_unnorm(adj, lam, P_):
    """PASV eq.(pasv-prelim) for a DAG/poset given by 0/1 adjacency adj (i->j: i before j)."""
    R = closure(adj); out = np.zeros(len(P_))
    for a, p in enumerate(P_):
        pos = {x: i for i, x in enumerate(p)}
        if any(adj[i, j] and pos[i] > pos[j] for i in range(len(p)) for j in range(len(p))): continue
        f = 1.0
        for t in range(len(p)):
            S = p[:t + 1]; mx = [i for i in S if not any(R[i, j] for j in S)]
            f *= lam[p[t]] * len(mx) / sum(lam[k] for k in mx)
        out[a] = f
    return out

def norm(x): return x / x.sum()
def TV(p, q): return 0.5 * np.abs(p - q).sum()

# ---------- reference checks ----------
checks = {}
def ref_checks():
    # r1 n=2: p(1,2) = b/(b + a e^{-beta w}) hand derivation
    a, b, wv, be = 2.0, 3.0, 1.3, 1.0
    w2 = np.array([[0, wv], [0, 0]]); P2 = perms(2); p = pmf_R(w2, [a, b], be, P2)
    hand = b / (b + a * math.exp(-be * wv)); e1 = abs(p[0] - hand)
    # r1 n=3 omega=0, lam=(1,2,3): unnormalised hand values (by hand, sum 6)
    P3 = perms(3); p3 = pmf_R(np.zeros((3, 3)), [1, 2, 3], 0.7, P3)
    hv = {(0, 1, 2): 2, (0, 2, 1): 1.5, (1, 0, 2): 1, (1, 2, 0): .6, (2, 0, 1): .5, (2, 1, 0): .4}
    e2 = max(abs(p3[i] - hv[q] / 6) for i, q in enumerate(P3))
    # r1 n=3 PVF hand case: omega_12=1, lam=1, beta=1: p = 1/(3(1+e^-1)) if 1 before 2 else e^-1/(3(1+e^-1))
    w3 = np.zeros((3, 3)); w3[0, 1] = 1.0; p3b = pmf_R(w3, [1, 1, 1], 1.0, P3)
    z = 3 * (1 + math.exp(-1)); e3 = max(abs(p3b[i] - ((1 if q.index(0) < q.index(1) else math.exp(-1)) / z)) for i, q in enumerate(P3))
    checks['r1_n2'] = e1; checks['r1_n3_lam'] = e2; checks['r1_n3_pvf'] = e3
    checks['r1_pass'] = max(e1, e2, e3) <= 1e-12
    # r2 appendix example. Edge list from paper/src/figures/tikz/reduction_to_pasv_cycle_dag.tex and appendix.tex:150-152:
    # w12=3, w23=4, w31=1, w34=6 (players 1..5 -> 0..4), lam=(1,2,3,4,5). Reduced DAG deletes 3->1.
    w = np.zeros((5, 5)); w[0, 1] = 3; w[1, 2] = 4; w[2, 0] = 1; w[2, 3] = 6
    lam = [1, 2, 3, 4, 5]; P5 = perms(5)
    g = thm2_unnorm(w, lam, P5)
    red = np.zeros((5, 5)); red[0, 1] = red[1, 2] = red[2, 3] = 1
    pa = pasv_unnorm(red, lam, P5)
    idx = {p: i for i, p in enumerate(P5)}
    pa_a, pa_b = (0, 1, 2, 3, 4), (0, 1, 2, 4, 3)
    r_a = pa[idx[pa_a]] / g[idx[pa_a]]; r_b = pa[idx[pa_b]] / g[idx[pa_b]]
    exp_b = 2 * lam[4] / (lam[2] + lam[4])
    checks['r2_ratio_12345'] = r_a; checks['r2_ratio_12354'] = r_b; checks['r2_expected_12354'] = exp_b
    checks['r2_support_equal'] = bool(np.array_equal(g > 0, pa > 0))
    checks['r2_pass'] = abs(r_a - 1) < 1e-12 and abs(r_b - exp_b) < 1e-12 and checks['r2_support_equal']
    # R at beta=50 on the example vs Thm 2 closed form (also exercised in c/d)
    checks['r2_R_beta50_TV_vs_thm2'] = TV(pmf_R(w, lam, 50.0, P5), norm(g))
ref_checks()

# ---------- authors' code (reported only) ----------
auth = None
try:
    sp = os.path.join(P, 'code', 'exp2_llm_evaluation', 'sampler.py')
    spec = importlib.util.spec_from_file_location('gpasv_sampler', sp); auth = importlib.util.module_from_spec(spec); spec.loader.exec_module(auth)
except Exception as e:
    auth = None; checks['authors_code_error'] = repr(e)

def pmf_auth(w, lam, beta, P_):
    n = len(lam)
    edges = [(i, j, w[i, j]) for i in range(n) for j in range(n) if w[i, j] != 0]
    out_adj, _ = auth.build_adjacency(n, edges)
    lamk = [-math.log(x) for x in lam]  # exp(-alpha*lam_k)=lambda_k with alpha=1 (sampler.py:164)
    lw = np.array([auth.log_unnormalized_pmf(list(p), lamk, 1.0, beta, out_adj) for p in P_])
    return np.exp(lw - lse(lw))

# ---------- graph generators ----------
def rand_pvf(n):
    w = rng_g.uniform(0, 2, (n, n)); np.fill_diagonal(w, 0); return w
def rand_dag(n, weights):
    while True:
        order = rng_g.permutation(n); w = np.zeros((n, n))
        for a in range(n):
            for b in range(a + 1, n):
                if rng_g.random() < 0.5: w[order[a], order[b]] = 1.0 if weights == 'equal' else float(rng_g.integers(1, 4))
        if (w > 0).any(): return w
def has_cycle(w):
    R = closure(w > 0); return bool(any(R[i, i] for i in range(len(w))))
def rand_cyc(n):
    while True:
        a = (rng_g.random((n, n)) < 0.5); np.fill_diagonal(a, False)
        w = a * rng_g.integers(1, 4, (n, n)).astype(float)
        if has_cycle(w): return w
def lam_case(n, kind):
    return [1.0] * n if kind == 'ones' else list(np.exp(rng_l.uniform(math.log(.2), math.log(5), n)))

rows = []   # all instance-level results
def rec(**k): rows.append(k)

for n in NS:
    P_ = perms(n)
    for gi in range(NG):
        # (a) PVF
        w = rand_pvf(n)
        for lk in ['ones', 'loguniform']:
            lam = lam_case(n, lk)
            for be in BETAS_PVF:
                pR = pmf_R(w, lam, be, P_)
                if lk == 'ones':
                    g = np.array([-be * Vpi(p, w) for p in P_]); gold = np.exp(g - lse(g))
                    rec(case='pvf', n=n, g=gi, lam=lk, beta=be, maxabs=float(np.abs(pR - gold).max()), nan=bool(not np.isfinite(pR).all()))
                if auth is not None:
                    try: da = float(np.abs(pmf_auth(w, lam, be, P_) - pR).max())
                    except Exception as e: da = float('nan')
                    rec(case='auth_vs_R', n=n, g=gi, lam=lk, beta=be, maxabs=da, nan=False)
        # (b)/(c) DAG, (d) cyclic
        for case, gen in [('dag_equal', lambda: rand_dag(n, 'equal')), ('dag_unequal', lambda: rand_dag(n, 'unequal')), ('cyclic', lambda: rand_cyc(n))]:
            w = gen()
            for lk in ['ones', 'loguniform']:
                lam = lam_case(n, lk); thm = norm(thm2_unnorm(w, lam, P_))
                pasv = norm(pasv_unnorm((w > 0).astype(float), lam, P_)) if case != 'cyclic' else None
                tvp, tvt, nan = [], [], False
                for be in BETAS_LIM:
                    pR = pmf_R(w, lam, be, P_); nan |= not np.isfinite(pR).all()
                    tvt.append(TV(pR, thm))
                    if pasv is not None: tvp.append(TV(pR, pasv))
                r = dict(case=case, n=n, g=gi, lam=lk, tv_thm2=tvt, tv_pasv=tvp, nan=bool(nan), nsupp=int((thm > 1e-12).sum()))
                if case == 'cyclic':
                    # (e) reported only: forced-order poset of the min-violation set; compare if its linear extensions == support
                    Vs = np.array([Vpi(p, w) for p in P_]); sup = [p for p, v in zip(P_, Vs) if v <= Vs.min() + TOL]
                    forced = np.zeros((n, n))
                    for i in range(n):
                        for j in range(n):
                            if i != j and all(p.index(i) < p.index(j) for p in sup): forced[i, j] = 1
                    ext = {p for p in P_ if all(not forced[i, j] or p.index(i) < p.index(j) for i in range(n) for j in range(n))}
                    r['e_supports_agree'] = (ext == set(sup))
                    if r['e_supports_agree']: r['e_tv_thm2_vs_pasv'] = float(TV(thm, norm(pasv_unnorm(forced, lam, P_))))
                rec(**r)

# ---------- rule ----------
fails = []; notes = []
inconclusive = []
if not checks['r1_pass']: inconclusive.append('r1 failed')
if not checks['r2_pass']: inconclusive.append('r2 failed')
if any(r['nan'] for r in rows): inconclusive.append('NaN/inf in R')
pvf = [r for r in rows if r['case'] == 'pvf']
a_max = max(r['maxabs'] for r in pvf)
if a_max > 1e-10: fails.append(f'(a) max|p_R - exp(-bV)/Z| = {a_max:.3g} > 1e-10')
for c in ['dag_equal', 'dag_unequal']:
    for r in [x for x in rows if x['case'] == c]:
        t = r['tv_pasv']
        if t[2] > 1e-6: fails.append(f'(b) {c} n={r["n"]} g={r["g"]} lam={r["lam"]}: TV(R b=50, PASV)={t[2]:.3g}')
        if not (t[1] < t[0] + 1e-12 and t[2] < t[1] + 1e-12): fails.append(f'(b) {c} n={r["n"]} g={r["g"]} lam={r["lam"]}: TV not decreasing {t}')
for c in ['dag_equal', 'dag_unequal', 'cyclic']:
    for r in [x for x in rows if x['case'] == c]:
        if r['tv_thm2'][2] > 1e-6: fails.append(f'(c/d) {c} n={r["n"]} g={r["g"]} lam={r["lam"]}: TV(R b=50, Thm2)={r["tv_thm2"][2]:.3g}')
full_run = all(sum(1 for r in rows if r['case'] == c and r['n'] == n) == NG * 2 for c in ['dag_equal', 'dag_unequal', 'cyclic'] for n in NS) and \
    all(sum(1 for r in pvf if r['n'] == n) == NG * len(BETAS_PVF) for n in NS)
if MODE == 'quick': verdict = 'QUICK-ONLY, no verdict (quick covers n in {3,4}, 5 graphs per cell). Rule outcome on this subset: ' 
else: verdict = ''
if inconclusive: v = 'INCONCLUSIVE (' + '; '.join(inconclusive) + ')'
elif fails: v = 'DOES NOT HOLD'
elif full_run: v = 'HOLDS'
else: v = 'INCONCLUSIVE (not all instances run)'
verdict += v

def stats(case, key, idx=None):
    xs = [(r[key][idx] if idx is not None else r[key]) for r in rows if r['case'] == case]
    return (max(xs), float(np.mean(xs))) if xs else (float('nan'), float('nan'))

L = []
L.append('C1 VERDICT: ' + verdict)
L.append('Strength: numeric check at n<=6 of formulas and limits; a pass is STRONG for the formulas and limits tested and says NOTHING about Thm 1 (uniqueness under GSCF+GWP+PVF), n>6 or convergence rate.')
L.append('Rule written after L2 summaries were read applies to C2/C3 only; C1 is independent of L2 data.')
L.append(f'mode={MODE} n={NS} graphs/cell={NG}')
L.append('reference checks: ' + json.dumps(checks, default=float))
L.append(f'(a) PVF max abs diff over {len(pvf)} instance-beta pairs: {a_max:.3e}')
authd = [r for r in rows if r['case'] == 'auth_vs_R']
if authd:
    L.append(f'authors log_unnormalized_pmf vs R: max abs diff of normalised pmf = {np.nanmax([r["maxabs"] for r in authd]):.3e} over {len(authd)} instance-beta pairs (reported; >1e-10 would be a code/paper mismatch); nan count {sum(math.isnan(r["maxabs"]) for r in authd)}')
for c in ['dag_equal', 'dag_unequal', 'cyclic']:
    for n in NS:
        sub = [r for r in rows if r['case'] == c and r['n'] == n]
        s = f'{c} n={n} inst={len(sub)}: ' + ' '.join(f'TV_thm2(b={b})max={max(r["tv_thm2"][i] for r in sub):.2e}' for i, b in enumerate(BETAS_LIM))
        if c != 'cyclic': s += ' | ' + ' '.join(f'TV_pasv(b={b})max={max(r["tv_pasv"][i] for r in sub):.2e}' for i, b in enumerate(BETAS_LIM))
        s += f' | mean support size={np.mean([r["nsupp"] for r in sub]):.1f}'
        L.append(s)
e = [r for r in rows if r['case'] == 'cyclic' and 'e_supports_agree' in r]
ea = [r for r in e if r['e_supports_agree']]
L.append(f'(e) cyclic instances with forced-order poset supports agreeing: {len(ea)}/{len(e)}; of those, Thm2 limit == PASV on poset (TV<1e-9): {sum(r["e_tv_thm2_vs_pasv"] < 1e-9 for r in ea)}; max TV {max([r["e_tv_thm2_vs_pasv"] for r in ea] or [float("nan")]):.3g}')
L.append('(e) operationalisation: reduced DAG := pairs ordered the same way in every min-violation permutation; compared only if its linear extensions equal the min-violation set.')
if fails:
    L.append(f'failures ({len(fails)}), first 15:'); L += ['  ' + f for f in fails[:15]]
    # which failing categories
    L.append('failing categories: ' + ', '.join(sorted({f.split(' ')[0] + ' ' + (f.split(' ')[1] if f.startswith('(b)') or f.startswith('(c') else '') for f in fails})))
os.makedirs(OUT, exist_ok=True)
open(os.path.join(OUT, 'c1_rows.json'), 'w').write(json.dumps(rows, default=float))
open(os.path.join(OUT, 'VERDICT_c1.txt'), 'w').write('\n'.join(L) + '\n')
print('\n'.join(L))
