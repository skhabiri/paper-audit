"""L3 C2: sign test of greedy vs random init mixing time on L2 pickles. usage: python -I c2.py quick|full OUTDIR
"""
import sys, os, pickle, collections, math, json
import numpy as np
from scipy.stats import binom
MODE, OUT = sys.argv[1], sys.argv[2]
P = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
def load(f):
    d = pickle.load(open(f, 'rb'))
    if 'results' in d: return d['results']
    s = d['small']; return s['results'] if isinstance(s, dict) else s
os.makedirs(OUT, exist_ok=True)
L = []
if MODE == 'quick':
    R = load(f'{P}/results/quick/mixing/mixing.pkl')
    L.append('C2 VERDICT: QUICK-ONLY, no verdict (analysis smoke test on results/quick/mixing, 1 record)')
    L.append(f'records loaded: {len(R)}; fields ok: ' + str(all('random' in r and 'greedy' in r for r in R)))
    open(f'{OUT}/VERDICT_c2.txt', 'w').write('\n'.join(L) + '\n'); print('\n'.join(L)); sys.exit(0)

files = [f'{P}/results/full/mixing_paper/mixing_partial.pkl', f'{P}/results/full/mixing_paper_n24/mixing.pkl']
R = [r for f in files for r in load(f)]
def T(r, m):
    v = r[m]['D']['persist']['first_t']
    return (r['horizon'], 1) if v is None else (v, 0)
cells = collections.defaultdict(list)
for r in R:
    cells[(r['n'], r['graph_family'], r['graph_p'])].append(r)
keys = sorted(cells)
# reference check vs results/c2_paper_summary.txt (L2): nrep, medians, ratio, censor counts
ref = {}
for l in open(f'{P}/results/c2_paper_summary.txt').read().splitlines()[1:]:
    t = l.replace('[', ' ').replace(']', ' ').split()
    ref[(int(t[0]), t[1], float(t[2]))] = dict(nrep=int(t[3]), mr=float(t[4]), mg=float(t[5]), ratio=float(t[6]), cr=int(t[9]), cg=int(t[10]))
refok = len(keys) == len(ref); refmsg = []
for k in keys:
    a = np.array([[T(r, 'random')[0], T(r, 'greedy')[0]] for r in cells[k]], float)
    c = np.array([[T(r, 'random')[1], T(r, 'greedy')[1]] for r in cells[k]])
    got = dict(nrep=len(a), mr=np.median(a[:, 0]), mg=np.median(a[:, 1]), ratio=round(np.median(a[:, 1]) / np.median(a[:, 0]), 3), cr=int(c[:, 0].sum()), cg=int(c[:, 1].sum()))
    e = ref.get(k)
    if e is None or any(abs(got[x] - e[x]) > 1e-9 for x in got): refok = False; refmsg.append(f'{k}: got {got} ref {e}')
rows = []
for k in keys:
    rs = cells[k]; w = l_ = ti = 0; cens_r = cens_g = 0; bygraph = collections.defaultdict(lambda: [0, 0, 0])
    for r in rs:
        (tr, cr), (tg, cg) = T(r, 'random'), T(r, 'greedy'); cens_r += cr; cens_g += cg
        gk = r['graph_seed']
        if tg < tr: w += 1; bygraph[gk][0] += 1
        elif tg > tr: l_ += 1; bygraph[gk][1] += 1
        else: ti += 1; bygraph[gk][2] += 1
    u = w + l_; p = float(binom.sf(w - 1, u, 0.5)) if u > 0 else 1.0
    cens_rec = sum(1 for r in rs if T(r, 'random')[1] or T(r, 'greedy')[1])
    rows.append(dict(key=k, n=len(rs), w=w, l=l_, tie=ti, u=u, p=p, informative=u >= 5, ngraphs=len(bygraph),
                     incons=any(v[1] > v[0] for v in bygraph.values()), cens_r=cens_r, cens_g=cens_g, cens_rec=cens_rec,
                     bygraph={str(g): v for g, v in bygraph.items()},
                     ratio=float(np.median([T(r, 'greedy')[0] for r in rs]) / np.median([T(r, 'random')[0] for r in rs]))))
for x in rows: x['pass'] = x['informative'] and x['p'] < 0.05 and not x['incons']
inf = [x for x in rows if x['informative']]
# Holm over informative cells (reported)
order = sorted(inf, key=lambda x: x['p']); m_ = len(order); run = 0
for i, x in enumerate(order): run = max(run, min(1, (m_ - i) * x['p'])); x['holm'] = run
fam = lambda x, f: x['key'][1] == f
m_dag = sum(fam(x, 'random_dag') for x in inf); m_cyc = sum(fam(x, 'random_digraph') for x in inf); m = len(inf)
k_dag = sum(x['pass'] and fam(x, 'random_dag') for x in rows); k_cyc = sum(x['pass'] and fam(x, 'random_digraph') for x in rows); k = k_dag + k_cyc
if not refok: v = 'INCONCLUSIVE (reference check failed)'
elif m < 6 or m_dag == 0 or m_cyc == 0: v = 'INCONCLUSIVE (too few informative cells)'
elif k / m <= 0.5 or k_dag == 0 or k_cyc == 0: v = 'DOES NOT HOLD'
elif k / m >= 0.75 and k_dag >= m_dag / 2 and k_cyc >= m_cyc / 2: v = 'HOLDS'
else: v = 'INCONCLUSIVE (between thresholds)'
passing = [x for x in rows if x['pass']]
weak = []
if any(0.01 <= x['p'] < 0.05 for x in passing): weak.append('a passing cell has 0.01<=p<0.05')
if passing and sum(x['ngraphs'] == 1 for x in passing) > len(passing) / 2: weak.append('more than half of passing cells are single-graph')
tot = sum(x['n'] for x in passing)
if tot and (sum(x['cens_r'] for x in passing) / tot > .25 or sum(x['cens_g'] for x in passing) / tot > .25): weak.append('>25% of records in passing cells censored for a method')
L.append('C2 VERDICT: ' + v)
L.append('Scope: conditional on the graphs drawn (1-3 per cell); says whether greedy is faster on THESE graphs across lambda/omega/init draws, not how often on new graph draws.')
L.append('Rule was written after L2 summaries were read (not blind). Strength capped at MODERATE; ' + ('WEAK because: ' + '; '.join(weak) if weak else 'no weak-strength trigger fired') + '.')
L.append(f'reference check vs results/c2_paper_summary.txt: {"PASS" if refok else "FAIL " + "; ".join(refmsg)}')
L.append(f'informative cells m={m} (dag {m_dag}, cyclic {m_cyc}); passing k={k} (dag {k_dag}, cyclic {k_cyc}); k/m={k / m if m else float("nan"):.3f}')
L.append('n family p | recs ngraphs | greedy-win random-win tie untied | p | holm | informative pass | cens_rec cens_r cens_g | median ratio | per-graph [gw,rw,tie]')
for x in rows:
    L.append(f'{x["key"][0]} {x["key"][1]} {x["key"][2]} | {x["n"]} {x["ngraphs"]} | {x["w"]} {x["l"]} {x["tie"]} {x["u"]} | {x["p"]:.4f} | {x.get("holm", float("nan")):.4f} | {x["informative"]} {x["pass"]}'
             + (' (p<0.05, inconsistent across graphs)' if x['informative'] and x['p'] < .05 and x['incons'] else '') + (' single-graph' if x['ngraphs'] == 1 else '')
             + f' | {x["cens_rec"]} {x["cens_r"]} {x["cens_g"]} | {x["ratio"]:.3f} | ' + ' '.join(str(v) for v in x['bygraph'].values()))
L.append('Fig. 1 caption names no setting ("a representative setting"), so no single Fig.-1 cell can be identified; not judged.')
# leave-censored-out (reported)
lo = []
for k_ in keys:
    rs = [r for r in cells[k_] if not (T(r, 'random')[1] or T(r, 'greedy')[1])]
    w = sum(T(r, 'greedy')[0] < T(r, 'random')[0] for r in rs); l_ = sum(T(r, 'greedy')[0] > T(r, 'random')[0] for r in rs); u = w + l_
    lo.append(f'{k_}: uncensored recs {len(rs)} gw {w} rw {l_} p={(binom.sf(w - 1, u, .5) if u else 1.0):.4f}')
L.append('leave-censored-out (reported):'); L += ['  ' + s for s in lo]
# code-default run (reported)
try:
    D = load(f'{P}/results/full/mixing_default/mixing.pkl')
    L.append('code-default run (10000 chains, 1x1, n=8; no test): ' + '; '.join(f'{r["graph_family"]} p={r["graph_p"]} T_rand={T(r,"random")[0]} T_greedy={T(r,"greedy")[0]}' for r in D))
except Exception as e: L.append(f'code-default pickle not read: {e!r}')
open(f'{OUT}/VERDICT_c2.txt', 'w').write('\n'.join(L) + '\n'); print('\n'.join(L))
