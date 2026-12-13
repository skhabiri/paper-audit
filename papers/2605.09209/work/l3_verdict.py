"""Apply the L3 rule for 2605.09209 C1 (matched outer steps), exactly as written in L3_test.md (2026-12-13).
Usage: uv run python l3_verdict.py <run_dir> <steps> <mode>
Reads <run_dir>/rho<r>_s<seed>/history_all_runs.csv (authors' output), takes test_acc at the last iteration
(steps-1) for HG-baseline and HG-MS, forms paired differences d = HG-MS - HG-baseline per seed, mean and two-sided
95% t-interval. Writes <run_dir>/L3_pairs.csv and <run_dir>/VERDICT.txt.
"""
import glob
import math
import os
import re
import sys

import pandas as pd

T975 = {1: 12.706, 2: 4.303, 3: 3.182, 4: 2.776, 5: 2.571, 6: 2.447, 7: 2.365, 8: 2.306, 9: 2.262}
PAPER = {"0.4": (81.22, 86.98), "0.6": (73.09, 80.08)}  # HG-baseline, HG-MS test acc at 60 s (tab:dhc-acc)
SEEDS = [2424, 2425, 2426, 2427, 2428]

rd, steps, mode = sys.argv[1], int(sys.argv[2]), sys.argv[3]
rows = []
for d in sorted(glob.glob(os.path.join(rd, "rho*_s*"))):
    m = re.match(r"rho(\d)p(\d)_s(\d+)$", os.path.basename(d))
    rho, seed = f"{m.group(1)}.{m.group(2)}", int(m.group(3))
    row = {"rho": rho, "seed": seed}
    f = os.path.join(d, "history_all_runs.csv")
    if os.path.exists(f):
        h = pd.read_csv(f)
        for a in ("HG-baseline", "HG-MS"):
            ha = h[h["algorithm"] == a]
            last = ha[ha["iteration"] == steps - 1]
            row[f"{a}_last_iter"] = int(ha["iteration"].max()) if len(ha) else -1
            row[a] = float(last["test_acc"].iloc[0]) if len(last) else float("nan")
    rows.append(row)
pairs = pd.DataFrame(rows)
pairs["diff"] = pairs.get("HG-MS", float("nan")) - pairs.get("HG-baseline", float("nan"))
pairs.to_csv(os.path.join(rd, "L3_pairs.csv"), index=False)


def tci(xs):
    n = len(xs)
    mu = sum(xs) / n
    if n < 2:
        return mu, float("nan"), float("nan"), float("nan")
    sd = math.sqrt(sum((x - mu) ** 2 for x in xs) / (n - 1))
    h = T975[n - 1] * sd / math.sqrt(n)
    return mu, h, mu - h, mu + h


out = [f"L3 verdict, 2605.09209 C1, matched outer steps = {steps}, mode = {mode}",
       f"source: {os.path.abspath(rd)}/L3_pairs.csv (from each rho*_s*/history_all_runs.csv)", ""]
per_rho = {}
for rho in ("0.4", "0.6"):
    p = pairs[pairs["rho"] == rho].dropna(subset=["diff"]).sort_values("seed")
    if p.empty:
        continue
    ds = p["diff"].tolist()
    b_mu, b_h, _, _ = tci(p["HG-baseline"].tolist())
    s_mu, s_h, _, _ = tci(p["HG-MS"].tolist())
    mu, h, lo, hi = tci(ds)
    complete = mode == "full" and sorted(p["seed"].tolist()) == SEEDS
    pb, ps = PAPER[rho]
    half_gap = (ps - pb) / 2
    if not complete:
        v = "inconclusive (incomplete: not 5 seeds 2424-2428 in full mode)"
    elif lo > 0:
        strong = all(x > 0 for x in ds) and mu >= half_gap
        v = "holds (" + ("strong" if strong else "weak") + f"; strong needs all 5 seeds > 0 and mean >= {half_gap:.2f})"
    else:
        v = "does not hold (95% CI includes 0 or is below 0)"
    per_rho[rho] = v
    out += [f"rho={rho}: n={len(ds)} seeds {p['seed'].tolist()}",
            f"  HG-baseline test acc @step {steps}: {b_mu:.2f} +- {b_h:.2f}   (paper 60 s: {pb})",
            f"  HG-MS       test acc @step {steps}: {s_mu:.2f} +- {s_h:.2f}   (paper 60 s: {ps})",
            f"  paired diffs: {' '.join(f'{x:.2f}' for x in ds)}",
            f"  mean diff {mu:.2f}, 95% t-CI [{lo:.2f}, {hi:.2f}]  (paper 60 s gap {ps - pb:.2f})",
            f"  rule: {v}", ""]
if set(per_rho) != {"0.4", "0.6"} or any(v.startswith("inconclusive") for v in per_rho.values()):
    overall = "INCONCLUSIVE"
elif any(v.startswith("does not hold") for v in per_rho.values()):
    overall = "DOES NOT HOLD"
else:
    overall = "HOLDS (" + ("strong" if all("(strong" in v for v in per_rho.values()) else "weak") + ")"
out.append(f"OVERALL: {overall}")
txt = "\n".join(out) + "\n"
print(txt)
open(os.path.join(rd, "VERDICT.txt"), "w").write(txt)
