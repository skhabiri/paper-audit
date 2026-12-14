"""Summarise C3 raw results into Table-4-shaped maxima (max over epochs and seeds per N).
Usage: uv run python c3_summarize.py <results/c3/raw> <results/c3/table4_ours.csv>"""
import csv, glob, json, os, sys
from collections import defaultdict

PAPER = {  # main.tex:870-910, Table 4 (a) scan vs seq, (b) scan vs naive, (c) seq vs naive
    "scan_vs_seq": {100: [2.34e-7, 3.58e-7, 2.45e-7, 5.10e-6, 2.74e-6], 1000: [2.45e-7, 6.15e-6, 3.28e-7, 8.95e-7, 5.77e-6],
                    10000: [3.21e-7, 7.92e-5, 1.01e-6, 2.59e-6, 4.09e-6], 100000: [3.86e-7, 6.48e-4, 3.38e-6, 8.75e-6, 1.14e-5],
                    1000000: [4.39e-7, 4.50e-3, 9.91e-6, 6.68e-5, 3.83e-5]},
    "scan_vs_naive": {100: [2.45e-7, 2.67e-7, 2.05e-7, 6.07e-6, 1.58e-5], 1000: [2.61e-7, 2.65e-7, 3.30e-7, 7.38e-7, 1.21e-4],
                      10000: [4.00e-7, 3.52e-5, 1.92e-4, 3.09e-3, 1.41e-2]},
    "seq_vs_naive": {100: [2.45e-7, 3.40e-7, 2.92e-7, 6.19e-6, 1.63e-5], 1000: [3.11e-7, 6.15e-6, 2.03e-7, 1.10e-6, 1.25e-4],
                     10000: [3.90e-7, 8.96e-5, 1.92e-4, 3.09e-3, 1.41e-2]},
}
COLS = ["intensity", "loglik", "mu_grad", "alpha_grad", "gamma_grad"]


def main(raw, out):
    agg = defaultdict(lambda: defaultdict(float))
    ep0 = defaultdict(lambda: defaultdict(float))
    seeds, ties = defaultdict(set), defaultdict(list)
    for f in sorted(glob.glob(os.path.join(raw, "seed*_N*.json"))):
        r = json.load(open(f))
        seeds[r["N"]].add(r["seed"])
        ties[r["N"]].append(r["ties_float32"])
        for e in r["epochs"]:
            for cmp in PAPER:
                if cmp in e:
                    for c in COLS:
                        agg[(cmp, r["N"])][c] = max(agg[(cmp, r["N"])][c], e[cmp][c])
                        if e["epoch"] == 0:
                            ep0[(cmp, r["N"])][c] = max(ep0[(cmp, r["N"])][c], e[cmp][c])
    rows = []
    for (cmp, N) in sorted(agg, key=lambda k: (list(PAPER).index(k[0]), k[1])):
        for c_i, c in enumerate(COLS):
            p = PAPER[cmp].get(N, [None] * 5)[c_i]
            o = agg[(cmp, N)][c]
            rows.append([cmp, N, c, len(seeds[N]), p, f"{o:.3g}", f"{ep0[(cmp, N)][c]:.3g}",
                         (f"{o / p:.3g}" if p else ""), max(ties[N])])
    with open(out, "w", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(["comparison", "N", "quantity", "n_seeds", "paper", "ours_max_all_epochs",
                    "ours_max_epoch0_only", "ours_over_paper", "max_float32_ties_in_seq"])
        w.writerows(rows)
    for r in rows:
        print(*r, sep="\t")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
