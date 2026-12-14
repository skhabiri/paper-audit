"""Max over seeds and epochs of the c3_diagnose.py quantities. Usage: c3_diag_summarize.py <diag_dir> <out.csv>"""
import csv, glob, json, sys
from collections import defaultdict
agg, ties = defaultdict(float), defaultdict(int)
for f in glob.glob(f"{sys.argv[1]}/*.json"):
    r = json.load(open(f)); N = r["N"]; ties[N] = max(ties[N], r["n_tied_events"])
    for e in r["epochs"]:
        items = [("intensity_untied/" + k, v) for k, v in e["intensity_untied"].items()]
        items += [("loglik_seq_vs_scan", e["loglik_seq_vs_scan"]), ("loglik_seqfixed_vs_scan", e["loglik_seq_fixed_vs_scan"])]
        for kind in ("grad_normwise", "grad_perindex"):
            items += [(f"{kind}/{c}/{n}", v) for c, d in e[kind].items() for n, v in d.items()]
        for k, v in items:
            agg[(N, k)] = max(agg[(N, k)], v)
with open(sys.argv[2], "w", newline="") as fh:
    w = csv.writer(fh); w.writerow(["N", "quantity", "max_over_5_seeds_10_epochs", "max_tied_events_in_a_seq"])
    for (N, k) in sorted(agg): w.writerow([N, k, f"{agg[(N, k)]:.3g}", ties[N]])
