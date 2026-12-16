"""Data check round 1: reachability of L3_rule.md C4 branches 3-6 and the strength rule.
Blind: outcome values (R_HP at |P|=5 and 16 from L2's per_seed.csv) are pooled and randomly permuted (seed 0),
then resampled to the rule's allowed N; a grid of constant shifts is added to d_s to probe every branch.
Prints only which branches are reachable, never a verdict on unshifted data.
Usage: uv run python reach.py <per_seed.csv>
"""
import csv, sys
import numpy as np
from scipy import stats

rows = list(csv.DictReader(open(sys.argv[1])))
vals = np.array([float(r[k]) for r in rows for k in ("R_HP_5", "R_HP_16")])
print("units in L2 file:", len(rows), "seeds; outcome values pooled:", vals.size)
rng = np.random.default_rng(0)
perm = rng.permutation(vals)
r = 2.5 / 88.3


def decide(a5, a16):
    d = a16 - a5
    n = d.size
    D, se = d.mean(), d.std(ddof=1) / np.sqrt(n)
    h = stats.t.ppf(0.975, n - 1) * se
    m = r * a5.mean()
    b = np.random.default_rng(0)
    idx = b.integers(0, n, size=(10000, n))
    bs = d[idx].mean(1)
    bl, bu = np.quantile(bs, [0.025, 0.975])

    def branch(lo, hi):
        if lo > 0: return 4
        if hi < m: return 5
        return 6
    bt, bb = branch(D - h, D + h), branch(bl, bu)
    if bt != bb: return 3, None
    if bt == 4: strong = n >= 500 and (D - h) > se
    elif bt == 5: strong = n >= 500 and (D + h) < m - se
    else: strong = None
    return bt, strong


for N in (300, 500, 1000):
    i = rng.integers(0, perm.size, size=(N, 2))
    a5, a16 = perm[i[:, 0]], perm[i[:, 1]]
    seen = set()
    for s in np.linspace(-15, 15, 601):
        seen.add(decide(a5, a16 + s))
    print(f"N={N}: branches reachable:", sorted({b for b, _ in seen}),
          "| strong reachable for 4:", any(b == 4 and st for b, st in seen),
          "for 5:", any(b == 5 and st for b, st in seen),
          "| weak reachable for 4:", any(b == 4 and st is False for b, st in seen),
          "for 5:", any(b == 5 and st is False for b, st in seen))
