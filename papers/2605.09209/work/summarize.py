"""Summarize the L2 anchors of 2605.09209 (C1). Reads only the CSVs the authors' code wrote to results/<anchor>/.
Usage: uv run python summarize.py <results_dir>   -> prints a table and writes <results_dir>/L2_summary.csv
Per anchor and method:
  last_*   = summary_last_time_mean_ci.csv (value at the last 1 s grid point = 60 s), the authors' t-interval
  best_*   = summary_best_time_mean_ci.csv (best-so-far test accuracy up to 60 s, i.e. selected on test)
  steps    = finals_mean_std.csv iterations_ran (mean, min-max over runs from history_all_runs.csv)
Paired: HG-MS minus HG-baseline test accuracy per run (same seed = same split, corruption, init), at 60 s
(history_time_resampled_all_runs.csv), mean and two-sided 95% t-interval over runs.
"""
import glob
import math
import os
import sys

import pandas as pd

T975 = {1: 12.706, 2: 4.303, 3: 3.182, 4: 2.776, 5: 2.571, 6: 2.447, 7: 2.365, 8: 2.306, 9: 2.262}


def ci(xs):
    n = len(xs)
    m = sum(xs) / n
    if n < 2:
        return m, float("nan")
    sd = math.sqrt(sum((x - m) ** 2 for x in xs) / (n - 1))
    return m, T975[n - 1] * sd / math.sqrt(n)


rd = sys.argv[1]
rows = []
for d in sorted(glob.glob(os.path.join(rd, "L2_rho*_oi*"))):
    name = os.path.basename(d)
    try:
        last = pd.read_csv(os.path.join(d, "summary_last_time_mean_ci.csv")).set_index("algorithm")
        best = pd.read_csv(os.path.join(d, "summary_best_time_mean_ci.csv")).set_index("algorithm")
        fin = pd.read_csv(os.path.join(d, "finals_mean_std.csv")).set_index("algorithm")
        hist = pd.read_csv(os.path.join(d, "history_all_runs.csv"))
        res = pd.read_csv(os.path.join(d, "history_time_resampled_all_runs.csv"))
    except FileNotFoundError as e:
        print(f"{name}: incomplete ({e.filename})")
        continue
    tmax = res["elapsed_s"].max()
    at = res[res["elapsed_s"] == tmax].pivot(index="run", columns="algorithm", values="test_acc")
    diffs = (at["HG-MS"] - at["HG-baseline"]).tolist()
    dm, dh = ci(diffs)
    steps = hist.groupby(["algorithm", "run"])["iteration"].max() + 1
    for a in ("HG-baseline", "HG-MS"):
        lo, hi = last.loc[a, "test_acc_ci_low"], last.loc[a, "test_acc_ci_high"]
        blo, bhi = best.loc[a, "test_acc_ci_low"], best.loc[a, "test_acc_ci_high"]
        s = steps.loc[a]
        rows.append({
            "anchor": name, "algorithm": a, "n_runs": int(last.loc[a, "test_acc_n"]), "t_last_s": tmax,
            "last_test_mean": last.loc[a, "test_acc_mean"], "last_test_halfwidth": (hi - lo) / 2,
            "last_train_mean": last.loc[a, "train_acc_mean"],
            "best_test_mean": best.loc[a, "test_acc_mean"], "best_test_halfwidth": (bhi - blo) / 2,
            "steps_mean": fin.loc[a, "iterations_ran_mean"], "steps_min": int(s.min()), "steps_max": int(s.max()),
            "sec_per_outer": fin.loc[a, "sec_per_outer_mean"],
            "paired_diff_mean": dm, "paired_diff_halfwidth": dh,
            "paired_diffs": " ".join(f"{x:.2f}" for x in diffs),
            "per_run_test_at_tmax": " ".join(f"{x:.2f}" for x in at[a].tolist()),
        })
out = pd.DataFrame(rows)
pd.set_option("display.width", 250, "display.max_columns", 30)
print(out.round(3).to_string(index=False))
out.to_csv(os.path.join(rd, "L2_summary.csv"), index=False)
print("wrote", os.path.join(rd, "L2_summary.csv"))
