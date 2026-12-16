"""Parse L2 logs and build per-run and per-cell tables.

Usage (from work/code_cea169f, with its venv): python ../analyze_l2.py <output root> <results dir> <max seed>
Only complete seeds (all 8 runs pass the checks) up to <max seed>, taken in order from seed 1 without gaps, are analysed.
Cross-check: mean total regret per cell recomputed with the authors' plot/utils.py read_log_into_df + aggregate_regret.
"""
import csv, json, math, os, re, sys
import numpy as np

ROOT, OUT, MAXS = sys.argv[1], sys.argv[2], int(sys.argv[3])
PS = [5, 8, 12, 16]
ALGS = {"hp": ("hpgpts", "HP-GP-TS"), "or": ("ogpts", "Oracle GP-TS")}
os.makedirs(OUT, exist_ok=True)


def parse(p, alg, s):
    d = os.path.join(ROOT, f"subspace-ol-16-4-3-{p}")
    base = os.path.join(d, f"{ALGS[alg][0]}-{s}")
    r = dict(seed=s, P=p, alg=ALGS[alg][1], log=base + ".log", ok=False)
    if not os.path.exists(base + ".log"):
        r["status"] = "missing"; return r
    out = open(base + ".out").read() if os.path.exists(base + ".out") else ""
    r["done"] = "\nDone\n" in "\n" + out + "\n" or out.rstrip().endswith("Done") or "\nDone" in out
    r["python_error"] = "Traceback (most recent call last)" in out
    ex = open(base + ".exit").read() if os.path.exists(base + ".exit") else ""
    m = re.search(r"exit=(\d+) wall_s=(\d+)", ex)
    r["exit"] = int(m.group(1)) if m else None
    r["wall_s"] = int(m.group(2)) if m else None
    m = re.search(r"(\d+)\s+maximum resident set size", out)
    r["peak_rss_bytes"] = int(m.group(1)) if m else None
    lines = open(base + ".log").read().splitlines()
    head = lines[0]
    params = dict(kv.split("=", 1) for kv in head.removeprefix("Experiment Parameters: ").split(", "))
    r["true_prior_index"] = int(params["TruePriorIndex"])
    i = lines.index("Data:")
    hdr = lines[i + 1].split(",")
    rows = [l.split(",") for l in lines[i + 2:] if l.strip()]
    ri, pi = hdr.index("regret"), hdr.index("p_t")
    reg = np.array([float(x[ri]) for x in rows])
    pt = np.array([int(x[pi]) for x in rows])
    r["rows"] = len(rows)
    r["total_regret"] = float(reg.sum())
    r["min_step_regret"] = float(reg.min())
    r["accuracy"] = float((pt == r["true_prior_index"]).mean()) if alg == "hp" else None
    spec = f"dim16_subdim4_overlaps3_P{p}.yml"
    want = dict(Seed=str(s), NumArms="500", SigmaY="0.25", LB="0.0", UB="20.0", Horizon="500",
                TruePriorIndexArgument="-1", Oracle=str(alg == "or"))
    r["setup_ok"] = all(params.get(k) == v for k, v in want.items())
    # spec content logged after "Prior specification file:" must equal the spec file
    spec_txt = open(os.path.join("experiment_specfiles/subspace/overlapping", spec)).read()
    log_txt = "\n".join(lines[:i])
    r["spec_ok"] = ("Prior specification file:\n" + spec_txt.rstrip("\n")) in log_txt
    r["ok"] = (r["rows"] == 500 and r["done"] and r["exit"] == 0 and not r["python_error"]
               and r["setup_ok"] and r["spec_ok"])
    r["status"] = "ok" if r["ok"] else "bad"
    return r


runs = [parse(p, a, s) for s in range(1, MAXS + 1) for p in PS for a in ALGS]
by = {(r["seed"], r["P"], r["alg"]): r for r in runs}
# analysed seeds: consecutive from 1 while all 8 runs are ok
seeds = []
for s in range(1, MAXS + 1):
    if all(by[(s, p, ALGS[a][1])]["ok"] for p in PS for a in ALGS):
        seeds.append(s)
    else:
        break
bad = [r for r in runs if r["status"] == "bad"]

fields = ["seed", "P", "alg", "total_regret", "true_prior_index", "rows", "done", "exit", "python_error",
          "min_step_regret", "accuracy", "setup_ok", "spec_ok", "wall_s", "peak_rss_bytes", "status", "log"]
with open(os.path.join(OUT, "per_run.csv"), "w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=fields, extrasaction="ignore"); w.writeheader()
    for r in runs:
        if r["status"] != "missing": w.writerow(r)


def ms(x):
    x = np.asarray(x, float); n = len(x)
    return dict(mean=float(x.mean()), se=float(x.std(ddof=1) / math.sqrt(n)), sd=float(x.std(ddof=1)), n=n)

paper = {"HP-GP-TS": {5: (88.3, 0.9), 8: (88.8, 0.9), 12: (89.5, 0.9), 16: (90.8, 0.9)},
         "Oracle GP-TS": {5: (86.0, 1.0), 8: (84.1, 0.9), 12: (84.6, 1.0), 16: (84.8, 1.0)}}
summ = dict(analysed_seeds=[seeds[0], seeds[-1]] if seeds else None, n_seeds=len(seeds), cells={}, gap={},
            pairing_mismatch=[], bad_runs=[(r["seed"], r["P"], r["alg"]) for r in bad],
            min_step_regret=min((r["min_step_regret"] for r in runs if r.get("ok")), default=None))
for p in PS:
    for a in ALGS:
        name = ALGS[a][1]
        R = [by[(s, p, name)]["total_regret"] for s in seeds]
        c = ms(R); c["paper_mean"], c["paper_se"] = paper[name][p]
        c["z_vs_paper"] = (c["mean"] - c["paper_mean"]) / math.hypot(c["se"], c["paper_se"])
        if a == "hp":
            c["accuracy_mean"] = float(np.mean([by[(s, p, name)]["accuracy"] for s in seeds]))
        summ["cells"][f"{name}|{p}"] = c
    pair_ok = [s for s in seeds if by[(s, p, "HP-GP-TS")]["true_prior_index"] == by[(s, p, "Oracle GP-TS")]["true_prior_index"]]
    summ["pairing_mismatch"] += [(s, p) for s in seeds if s not in pair_ok]
    G = [by[(s, p, "HP-GP-TS")]["total_regret"] - by[(s, p, "Oracle GP-TS")]["total_regret"] for s in pair_ok]
    summ["gap"][str(p)] = ms(G)
# HP 16 - 5 paired, slope on |P| (reported, not judged)
d = [by[(s, 16, "HP-GP-TS")]["total_regret"] - by[(s, 5, "HP-GP-TS")]["total_regret"] for s in seeds]
summ["hp_16_minus_5_paired"] = ms(d)
d = [by[(s, 16, "Oracle GP-TS")]["total_regret"] - by[(s, 5, "Oracle GP-TS")]["total_regret"] for s in seeds]
summ["oracle_16_minus_5_paired"] = ms(d)
X = np.array([[1, p] for s in seeds for p in PS], float)
y = np.array([by[(s, p, "HP-GP-TS")]["total_regret"] for s in seeds for p in PS])
beta, *_ = np.linalg.lstsq(X, y, rcond=None)
res = y - X @ beta
XtXi = np.linalg.inv(X.T @ X)
meat = np.zeros((2, 2))
for k in range(len(seeds)):
    sl = slice(4 * k, 4 * k + 4); g = X[sl].T @ res[sl]; meat += np.outer(g, g)
V = XtXi @ meat @ XtXi
summ["hp_ols_slope_per_prior"] = dict(slope=float(beta[1]), se_cluster_seed=float(math.sqrt(V[1, 1])))
# within-seed correlation of HP at 5 and 16
a5 = [by[(s, 5, "HP-GP-TS")]["total_regret"] for s in seeds]; a16 = [by[(s, 16, "HP-GP-TS")]["total_regret"] for s in seeds]
summ["hp_corr_5_16"] = float(np.corrcoef(a5, a16)[0, 1]) if len(seeds) > 2 else None

# cross-check with the authors' aggregation on exactly the analysed logs
sys.path.insert(0, "plot")
from utils import read_log_into_df, aggregate_regret  # noqa
import polars as pl
xc = {}
for p in PS:
    for a in ALGS:
        name = ALGS[a][1]
        df = pl.concat([read_log_into_df(by[(s, p, name)]["log"]) for s in seeds], how="diagonal")
        agg = aggregate_regret(df, ["Name"])
        v, se = float(agg["total_regret"][0]), float(agg["regret_sem"][0][-1])
        xc[f"{name}|{p}"] = dict(authors_mean=v, authors_se=se,
                                 abs_diff_mean=abs(v - summ["cells"][f"{name}|{p}"]["mean"]))
summ["authors_aggregation_check"] = xc
json.dump(summ, open(os.path.join(OUT, "summary.json"), "w"), indent=1)

# per-seed table (raw quantities L3_rule.md names), wide
with open(os.path.join(OUT, "per_seed.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["seed"] + [f"R_{'HP' if a=='hp' else 'OR'}_{p}" for p in PS for a in ALGS]
               + [f"TPI_{p}" for p in PS] + [f"acc_HP_{p}" for p in PS])
    for s in seeds:
        w.writerow([s] + [by[(s, p, ALGS[a][1])]["total_regret"] for p in PS for a in ALGS]
                   + [by[(s, p, "HP-GP-TS")]["true_prior_index"] for p in PS]
                   + [by[(s, p, "HP-GP-TS")]["accuracy"] for p in PS])

print(f"analysed seeds: {len(seeds)}; bad runs: {len(bad)}; missing: {sum(r['status']=='missing' for r in runs)}")
for k, c in summ["cells"].items():
    print(f"{k:18s} ours {c['mean']:7.2f} ± {c['se']:.2f} (sd {c['sd']:.1f})  paper {c['paper_mean']} ± {c['paper_se']}  z={c['z_vs_paper']:+.2f}"
          + (f"  acc={c['accuracy_mean']:.3f}" if 'accuracy_mean' in c else "")
          + f"  authors-agg diff={xc[k]['abs_diff_mean']:.2e}")
for p, g in summ["gap"].items():
    print(f"gap HP-OR |P|={p}: {g['mean']:.2f} ± {g['se']:.2f} (sd {g['sd']:.1f}, n {g['n']})")
print("HP 16-5 paired:", summ["hp_16_minus_5_paired"], "corr", summ["hp_corr_5_16"])
print("OR 16-5 paired:", summ["oracle_16_minus_5_paired"])
print("HP slope:", summ["hp_ols_slope_per_prior"])
print("min step regret:", summ["min_step_regret"], "pairing mismatches:", summ["pairing_mismatch"])
