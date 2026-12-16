"""Apply papers/2502.01226/L3_rule.md C4 (with amendments A1-A6) to copied-back L3 files.

Usage: <python with numpy, scipy, polars> analyze_l3.py quick|full <results dir> <paper dir>
  quick: smoke run (a), CUDA runs (c) and hashes -> VERDICT.txt "QUICK: no verdict" + the checks it could run
  full : wave logs under <results dir>/node_files/experiment_output_l3/ -> per_run.csv, per_seed.csv, summary.json,
         VERDICT.txt; the quick folder's hashes.txt (newest results/*_quick) gives the arm/f identity label.
Writes nothing outside <results dir>.
"""
import csv, glob, json, math, os, re, sys
import numpy as np
from scipy import stats

MODE, RES, PAPER = sys.argv[1], sys.argv[2], sys.argv[3]
CODE = os.path.join(PAPER, "code")  # pinned authors' code (read only): spec files and plot/utils.py
SPECDIR = os.path.join(CODE, "experiment_specfiles/subspace/overlapping")
ALG = {"hp": ("hpgpts", "HP-GP-TS"), "or": ("ogpts", "Oracle GP-TS")}
TB = "Traceback (most recent call last)"
PAPER_T5 = {"HP-GP-TS": {5: (88.3, 0.9), 16: (90.8, 0.9)}, "Oracle GP-TS": {5: (86.0, 1.0), 16: (84.8, 1.0)}}
R_MARGIN = (90.8 - 88.3) / 88.3


def rd(p):
    return open(p, errors="replace").read() if os.path.exists(p) else None


def exit_of(txt):
    m = re.search(r"exit=(-?\d+) wall_s=(\d+)", txt or "")
    return (int(m.group(1)), int(m.group(2))) if m else (None, None)


HDRY = int(os.environ.get("L3_DRYRUN_HORIZON", "500"))  # 500 always, except the agent's local dry test of this script


def parse_run(root, P, alg, s, horizon=HDRY):
    d = os.path.join(root, f"subspace-ol-16-4-3-{P}")
    b = os.path.join(d, f"{ALG[alg][0]}-{s}")
    r = dict(seed=s, P=P, alg=ALG[alg][1], log=b + ".log", out=b + ".out")
    out, ex, dev = rd(b + ".out"), rd(b + ".exit"), rd(b + ".device")
    r["exit"], r["wall_s"] = exit_of(ex)
    r["python_error"] = bool(out and TB in out)
    r["done"] = bool(out and "Done" in out.splitlines())  # A1: a line that is exactly Done
    m = re.search(r"Maximum resident set size \(kbytes\): (\d+)", out or "")
    r["peak_rss_kb"] = int(m.group(1)) if m else None
    # A5: first attempt renamed to .try1 before the one retry
    t_out, t_ex = rd(b + ".out.try1"), rd(b + ".exit.try1")
    r["retried"] = t_out is not None or t_ex is not None
    t_code = exit_of(t_ex)[0]
    t_tb = bool(t_out and TB in t_out)
    t_kill = (t_code == 137 or bool(t_out and "Killed" in t_out.splitlines())) and not t_tb
    r["stop_files"] = len(glob.glob(b + ".*.stop*"))
    # A4: device path from the .device file
    r["device_path"] = None
    if dev:
        m = re.search(r"^cuda_available=(True|False)\s*$", dev, re.M)
        if m and re.search(r"^CUDA_VISIBLE_DEVICES=", dev, re.M):
            r["device_path"] = "CUDA" if m.group(1) == "True" else "CPU"
    kill_now = (r["exit"] == 137 or bool(out and "Killed" in (out or "").splitlines())) and not r["python_error"]
    # status
    if ex is None and out is None:
        r["status"] = "missing"; return r
    if r["retried"] and (t_tb or not t_kill):
        r["status"] = "failed"; r["fail_reason"] = "first attempt: traceback or not a kill (A5)"; return r
    if r["python_error"]:
        r["status"] = "failed"; r["fail_reason"] = "traceback"; return r
    if r["retried"] and t_kill and kill_now:
        r["status"] = "failed"; r["fail_reason"] = "killed on both attempts"; return r
    if ex is None:
        r["status"] = "unfinished"; return r
    if kill_now and not r["retried"]:
        r["status"] = "unfinished"; r["note"] = "killed, retry not made"; return r
    # setup check
    lines = rd(b + ".log").splitlines() if os.path.exists(b + ".log") else []
    try:
        params = dict(kv.split("=", 1) for kv in lines[0].removeprefix("Experiment Parameters: ").split(", "))
        i = lines.index("Data:")
    except Exception:
        r["status"] = "bad"; r["bad_reason"] = "log header or Data: missing"; return r
    r["true_prior_index"] = int(params["TruePriorIndex"])
    num = lambda k: float(params.get(k, "nan"))
    hdr_ok = (int(params.get("Seed", -1)) == s and int(params.get("NumArms", -1)) == 500 and num("SigmaY") == 0.25
              and num("LB") == 0 and num("UB") == 20 and int(params.get("Horizon", -1)) == horizon
              and int(params.get("TruePriorIndexArgument", 0)) == -1 and params.get("Oracle") == str(alg == "or"))
    spec_txt = open(os.path.join(SPECDIR, f"dim16_subdim4_overlaps3_P{P}.yml")).read()
    spec_ok = ("Prior specification file:\n" + spec_txt.rstrip("\n")) in "\n".join(lines[:i])
    hdr = lines[i + 1].split(",")
    rows = [l.split(",") for l in lines[i + 2:] if l.strip()]
    ri, pi = hdr.index("regret"), hdr.index("p_t")
    reg = np.array([float(x[ri]) for x in rows]) if rows else np.array([np.nan])
    r["rows"] = len(rows)
    r["total_regret"] = float(reg.sum())
    r["min_step_regret"] = float(reg.min())
    r["accuracy"] = float(np.mean([int(x[pi]) == r["true_prior_index"] for x in rows])) if alg == "hp" and rows else None
    r["header_ok"], r["spec_ok"] = hdr_ok, spec_ok
    r["setup_ok"] = hdr_ok and spec_ok and r["rows"] == horizon and r["done"] and r["device_path"] is not None
    r["status"] = "complete" if r["setup_ok"] else "bad"
    if not r["setup_ok"]:
        r["bad_reason"] = ",".join(k for k, v in [("header", hdr_ok), ("spec", spec_ok), ("rows", r["rows"] == horizon),
                                                     ("Done", r["done"]), ("device", r["device_path"] is not None)] if not v)
    return r


def authors_mean(logs):
    sys.path.insert(0, os.path.join(CODE, "plot"))
    from utils import read_log_into_df, aggregate_regret  # noqa
    import polars as pl
    df = pl.concat([read_log_into_df(p) for p in logs], how="diagonal")
    agg = aggregate_regret(df, ["Name"])
    se = agg["regret_sem"][0][-1]  # None for a single log
    return float(agg["total_regret"][0]), (None if se is None else float(se))


def ms(x):
    x = np.asarray(x, float); n = len(x)
    sd = float(x.std(ddof=1)) if n > 1 else float("nan")
    return dict(mean=float(x.mean()), se=sd / math.sqrt(n), sd=sd, n=n)


def tint(x):
    x = np.asarray(x, float); n = len(x); m = x.mean(); se = x.std(ddof=1) / math.sqrt(n)
    h = stats.t.ppf(0.975, n - 1) * se
    return float(m - h), float(m + h)


FIELDS = ["seed", "P", "alg", "total_regret", "true_prior_index", "rows", "done", "exit", "python_error", "retried",
          "min_step_regret", "accuracy", "device_path", "header_ok", "spec_ok", "setup_ok", "status", "fail_reason",
          "bad_reason", "wall_s", "peak_rss_kb", "stop_files", "log", "out"]


def write_runs(path, runs):
    with open(path, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=FIELDS, extrasaction="ignore"); w.writeheader()
        for r in runs:
            if r["status"] != "missing":
                w.writerow({**r, "log": os.path.relpath(r["log"], RES), "out": os.path.relpath(r["out"], RES)})


def hashes(path):
    """hashes.txt -> {(dev, P, alg): (tpi, qhash, fhash)}"""
    h = {}
    for l in open(path).read().splitlines():
        m = re.match(r"(\w+) P=(\d+) alg=(\w+) TruePriorIndex=(\d+) HASH query_points=(\w+) f=(\w+)", l)
        if m:
            h[(m.group(1), int(m.group(2)), m.group(3))] = (int(m.group(4)), m.group(5), m.group(6))
    return h


def hash_label(h, dev):
    pairs = []
    for P in (5, 16):
        a, b = h.get((dev, P, "hp")), h.get((dev, P, "or"))
        pairs.append(None if (a is None or b is None) else (a == b))
    if any(p is False for p in pairs):
        return "arms/f not shared; gap unpaired", pairs
    if all(p is True for p in pairs):
        return "arm/f identity checked on seed 1001 only, *inferred* for other seeds", pairs
    return "arm/f hash check missing", pairs


# ------------------------------------------------------------------ quick
if MODE == "quick":
    q = os.path.join(RES, "quick"); sm = os.path.join(RES, "experiment_output_l3_smoke")
    out = ["QUICK: no verdict", ""]
    a = parse_run(os.path.join(sm, "a"), 16, "hp", 1001)
    out.append(f"check setup (run a, HP-GP-TS |P|=16 seed 1001, CPU path): status={a['status']} rows={a.get('rows')} "
               f"Done={a['done']} header_ok={a.get('header_ok')} spec_ok={a.get('spec_ok')} device={a['device_path']} "
               f"exit={a['exit']} wall_s={a['wall_s']} peak_rss_kb={a['peak_rss_kb']}")
    if a["status"] == "complete":
        out.append(f"check 2b (min per-step regret >= -1e-6) on run a: min={a['min_step_regret']:.6f} -> "
                   f"{'pass' if a['min_step_regret'] >= -1e-6 else 'FAIL'}")
        am, _ = authors_mean([a["log"]])
        out.append(f"check 2c (parser vs authors' plot/utils.py) on run a: ours {a['total_regret']:.6f} authors {am:.6f} "
                   f"|diff| {abs(am - a['total_regret']):.2e} -> {'pass' if abs(am - a['total_regret']) <= 1e-6 else 'FAIL'}")
        out.append(f"total regret run a (CPU): {a['total_regret']:.6f}, accuracy {a['accuracy']:.3f}")
    cu = [parse_run(d, 16, "hp", 1001) for d in sorted(glob.glob(os.path.join(sm, "c", "g*")))]
    fin = [r for r in cu if r["status"] == "complete"]
    out.append(f"CUDA path runs (c): {len(cu)} started, {len(fin)} complete; device paths "
               f"{sorted(set(str(r['device_path']) for r in cu))}")
    if fin:
        tr = sorted(set(round(r["total_regret"], 6) for r in fin))
        out.append(f"  CUDA total regret seed 1001 |P|=16 (distinct values over complete copies): {tr[:5]}")
    hp = os.path.join(q, "hashes.txt")
    if os.path.exists(hp):
        h = hashes(hp)
        for dev in ("cpu", "cuda"):
            lab, pairs = hash_label(h, dev)
            out.append(f"arm/f hash check ({dev} path, seed 1001, HP vs Oracle at |P|=5, 16: {pairs}): {lab}")
            for P in (5, 16):
                for al in ("hp", "or"):
                    if (dev, P, al) in h:
                        out.append(f"  {dev} P={P} {al}: TruePriorIndex={h[(dev,P,al)][0]} q={h[(dev,P,al)][1][:16]} f={h[(dev,P,al)][2][:16]}")
    sj = os.path.join(q, "smoke.json")
    if os.path.exists(sj):
        s = json.load(open(sj))
        out.append(f"smoke: c_node = {s['c_node_s']*1000:.2f} ms (run a exit wall {s['a_exit_wall_s']} s), peak RSS {s['peak_rss_kb']} kB, "
                   f"memory.max {s['memory_max']}, nproc {s['nproc']}")
        for K, v in s["cpu"].items():
            out.append(f"  CPU K={K}: T=100 wall {v['Tb']:.1f} s, done {v['done']}, {v['runs_per_min_T100']:.1f} runs/min, "
                       f"load factor {v['load_factor']:.2f}, est. full-T runs/s {v['full_runs_per_s']:.3f}, fits 80% mem {s['fits_80pct'][K]}")
        out.append(f"  CUDA K=32: {s['cuda']}")
        out.append(f"  pick: path {s['path']}, K {s['K']}")
    open(os.path.join(RES, "VERDICT.txt"), "w").write("\n".join(out) + "\n")
    print("\n".join(out))
    sys.exit(0)

# ------------------------------------------------------------------ full
root = os.path.join(RES, "node_files", "experiment_output_l3")
seeds_all = sorted({int(m.group(1)) for f in glob.glob(os.path.join(root, "*", "*.*"))
                    for m in [re.search(r"-(\d+)\.", os.path.basename(f))] if m})
smax = max(seeds_all) if seeds_all else 1000
runs = {}
for s in range(1001, smax + 1):
    for P in (5, 16):
        for a in ("hp", "or"):
            runs[(s, P, a)] = parse_run(root, P, a, s)


def seed_status(s):
    st = [runs[(s, P, a)]["status"] for P in (5, 16) for a in ("hp", "or")]
    if any(x == "failed" for x in st): return "failed"
    if all(x == "complete" for x in st): return "complete"
    if any(x == "bad" for x in st): return "bad"
    return "incomplete"


sstat = {s: seed_status(s) for s in range(1001, smax + 1)}
analysed = []
for s in range(1001, smax + 1):
    if sstat[s] in ("complete", "failed"):
        analysed.append(s)
    else:
        break
first_stop = next((s for s in range(1001, smax + 1) if sstat[s] not in ("complete", "failed")), None)
comp = [s for s in analysed if sstat[s] == "complete"]
failed = [s for s in analysed if sstat[s] == "failed"]
N_eff = len(comp)
after = [s for s in range(1001, smax + 1) if s not in analysed and sstat[s] == "complete"]
bad_any = sorted({s for s in range(1001, smax + 1) if sstat[s] == "bad"})

write_runs(os.path.join(RES, "per_run.csv"), list(runs.values()))
g = lambda s, P, a, k="total_regret": runs[(s, P, a)][k]
with open(os.path.join(RES, "per_seed.csv"), "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["seed", "status", "R_HP_5", "R_HP_16", "R_OR_5", "R_OR_16", "d_HP", "TPI_5_HP", "TPI_5_OR", "TPI_16_HP",
                "TPI_16_OR", "acc_HP_5", "acc_HP_16"])
    for s in analysed:
        if sstat[s] != "complete":
            w.writerow([s, sstat[s]] + [""] * 11); continue
        w.writerow([s, "complete", g(s, 5, "hp"), g(s, 16, "hp"), g(s, 5, "or"), g(s, 16, "or"), g(s, 16, "hp") - g(s, 5, "hp"),
                    g(s, 5, "hp", "true_prior_index"), g(s, 5, "or", "true_prior_index"), g(s, 16, "hp", "true_prior_index"),
                    g(s, 16, "or", "true_prior_index"), g(s, 5, "hp", "accuracy"), g(s, 16, "hp", "accuracy")])

S = dict(n_seed_range=[1001, smax], analysed_set=[analysed[0], analysed[-1]] if analysed else None,
         analysed_set_size=len(analysed), N_eff=N_eff, failed_seeds=failed,
         first_seed_not_complete_or_failed=first_stop, status_of_first_stop=sstat.get(first_stop),
         complete_seeds_after_range=len(after), seeds_with_bad_runs=bad_any,
         retried_runs=[(r["seed"], r["P"], r["alg"], r["status"]) for r in runs.values() if r.get("retried")],
         resumed_runs=[(r["seed"], r["P"], r["alg"]) for r in runs.values() if r.get("stop_files")])
ar = [runs[(s, P, a)] for s in comp for P in (5, 16) for a in ("hp", "or")]
paths = sorted({r["device_path"] for r in ar})
S["device_paths_in_analysed_set"] = paths

# checks of branch 2
chk = {}
chk["2a"] = (any(not r["setup_ok"] for r in ar) or len(paths) > 1)
mn = min((r["min_step_regret"] for r in ar), default=None)
S["min_step_regret"] = mn
chk["2b"] = mn is not None and mn < -1e-6
xc = {}
if comp:
    for P in (5, 16):
        for a in ("hp", "or"):
            am, ase = authors_mean([runs[(s, P, a)]["log"] for s in comp])
            ours = float(np.mean([g(s, P, a) for s in comp]))
            xc[f"{ALG[a][1]}|{P}"] = dict(ours=ours, authors=am, authors_se=ase, abs_diff=abs(am - ours))
S["authors_aggregation_check"] = xc
chk["2c"] = any(v["abs_diff"] > 1e-6 for v in xc.values())
chk["2d"] = N_eff < 300
chk["2e"] = len(analysed) > 0 and len(failed) > 0.01 * len(analysed)
S["checks_branch2"] = chk

dl, branch, verdict, strength = None, None, None, "—"
if comp:
    R5 = np.array([g(s, 5, "hp") for s in comp]); R16 = np.array([g(s, 16, "hp") for s in comp])
    d = R16 - R5
    D = float(d.mean()); se = float(d.std(ddof=1) / math.sqrt(len(d)))
    lo, hi = tint(d)
    rng = np.random.default_rng(0)
    idx = rng.integers(0, len(d), size=(10000, len(d)))
    bm = d[idx].mean(axis=1)
    blo, bhi = (float(x) for x in np.percentile(bm, [2.5, 97.5]))
    mR5 = float(R5.mean()); m = R_MARGIN * mR5

    def br(lo_, hi_):
        return 4 if lo_ > 0 else (5 if hi_ < m else 6)

    bt, bb = br(lo, hi), br(blo, bhi)
    S.update(Delta=D, se=se, t95=[lo, hi], boot95=[blo, bhi], r=R_MARGIN, mean_R_HP5=mR5, m=m,
             branch_t=bt, branch_boot=bb, smallest_margin_share=hi / mR5,
             sign_counts=dict(higher_at_16=int((d > 0).sum()), lower_at_16=int((d < 0).sum()), equal=int((d == 0).sum())),
             corr_HP5_HP16=float(np.corrcoef(R5, R16)[0, 1]))
    w = stats.ttest_ind(R16, R5, equal_var=False)
    v1, v2 = R16.var(ddof=1) / len(R16), R5.var(ddof=1) / len(R5)
    dfw = (v1 + v2) ** 2 / (v1 ** 2 / (len(R16) - 1) + v2 ** 2 / (len(R5) - 1))
    hw = stats.t.ppf(0.975, dfw) * math.sqrt(v1 + v2)
    S["welch95"] = [D - hw, D + hw]
    cells = {}
    for P in (5, 16):
        for a in ("hp", "or"):
            c = ms([g(s, P, a) for s in comp]); c["paper"] = PAPER_T5[ALG[a][1]][P]; cells[f"{ALG[a][1]}|{P}"] = c
    S["cells"] = cells
    dO = np.array([g(s, 16, "or") - g(s, 5, "or") for s in comp])
    S["oracle_change"] = dict(**ms(dO), t95=list(tint(dO)))
    S["oracle_change_clearly_nonzero"] = S["oracle_change"]["t95"][0] > 0 or S["oracle_change"]["t95"][1] < 0
    # pairing check and gaps
    pair = {P: [s for s in comp if g(s, P, "hp", "true_prior_index") == g(s, P, "or", "true_prior_index")] for P in (5, 16)}
    S["pairing_failures"] = {P: [s for s in comp if s not in pair[P]] for P in (5, 16)}
    qdirs = sorted(glob.glob(os.path.join(PAPER, "results", "*_quick")))
    hl = ("arm/f hash check missing", None)
    if qdirs and os.path.exists(os.path.join(qdirs[-1], "quick", "hashes.txt")):
        hl = hash_label(hashes(os.path.join(qdirs[-1], "quick", "hashes.txt")), "cpu" if paths == ["CPU"] else "cuda")
    S["gap_label"], S["hash_pairs"], S["hash_source"] = hl[0], hl[1], qdirs[-1] if qdirs else None
    gap = {}
    for P in (5, 16):
        G = [g(s, P, "hp") - g(s, P, "or") for s in pair[P]]
        gap[str(P)] = dict(**ms(G), t95=list(tint(G)))
    both = [s for s in comp if s in pair[5] and s in pair[16]]
    dG = [(g(s, 16, "hp") - g(s, 16, "or")) - (g(s, 5, "hp") - g(s, 5, "or")) for s in both]
    gap["change_16_minus_5"] = dict(**ms(dG), t95=list(tint(dG)))
    # unpaired (Welch) versions of the gaps, always reported
    for P in (5, 16):
        a1 = np.array([g(s, P, "hp") for s in comp]); b1 = np.array([g(s, P, "or") for s in comp])
        se_w = math.sqrt(a1.var(ddof=1) / len(a1) + b1.var(ddof=1) / len(b1))
        gap[f"welch_{P}"] = dict(diff=float(a1.mean() - b1.mean()), se=se_w)
    S["gap"] = gap
    S["accuracy_HP"] = {str(P): float(np.mean([g(s, P, "hp", "accuracy") for s in comp])) for P in (5, 16)}
    S["wall_s_median"] = {f"{ALG[a][1]}|{P}": float(np.median([g(s, P, a, "wall_s") for s in comp])) for P in (5, 16) for a in ("hp", "or")}
    S["peak_rss_kb_max"] = max((r["peak_rss_kb"] or 0) for r in ar)
    # rule, in order
    if chk["2a"] or chk["2b"] or chk["2c"] or chk["2d"] or chk["2e"]:
        branch = 2; verdict = "inconclusive"
    elif bt != bb:
        branch = 3; verdict = "inconclusive"
    else:
        branch = bt
        verdict = {4: "does not hold", 5: "holds", 6: "inconclusive"}[bt]
        if branch == 4:
            strength = "strong" if (N_eff >= 500 and lo > se) else "weak"
        elif branch == 5:
            strength = "strong" if (N_eff >= 500 and hi < m - se) else "weak"
else:
    branch, verdict = 2, "inconclusive"
S["branch"], S["verdict"], S["strength"] = branch, verdict, strength

# L2 (reported, not pooled)
l2 = glob.glob(os.path.join(PAPER, "results", "l2_partial_*", "summary.json"))
if l2:
    j = json.load(open(sorted(l2)[-1]))
    S["L2_reported"] = dict(source=os.path.relpath(sorted(l2)[-1], PAPER), n_seeds=j["n_seeds"],
                            cells={k: (v["mean"], v["se"]) for k, v in j["cells"].items()},
                            hp_ols_slope=j["hp_ols_slope_per_prior"])
for k in ("smoke", "step_rule"):
    pass
json.dump(S, open(os.path.join(RES, "summary.json"), "w"), indent=1, default=str)

L = [f"C4: {verdict} ({strength}; pinned code, no paper-era commit available; subspace |P|=5 vs 16 only; "
     f"lengthscale family and |P|=8,12 not tested by L3)"]
if comp:
    L.append(f"Delta-hat = {S['Delta']:+.3f}  s.e. = {S['se']:.3f}  95% t [{S['t95'][0]:+.3f}, {S['t95'][1]:+.3f}]  "
             f"95% bootstrap [{S['boot95'][0]:+.3f}, {S['boot95'][1]:+.3f}]  m = {S['m']:.3f} (r = {R_MARGIN:.4f} x mean R_HP(5) = {S['mean_R_HP5']:.3f})  "
             f"N_eff = {N_eff}  branch = {branch}")
    if branch == 4 and S["t95"][1] < S["m"]:
        L.append(f"the increase is smaller than Table 5's own rise (margin m = {S['m']:.3f}): upper end {S['t95'][1]:+.3f}")
L.append(f"branch-2 checks: {chk}  (t-branch {S.get('branch_t')}, bootstrap-branch {S.get('branch_boot')})")
L.append(f"analysed set {S['analysed_set']} ({len(analysed)} seeds; failed {failed}); first seed not complete/failed: "
         f"{first_stop} ({sstat.get(first_stop)}); complete seeds after the range (reported, not judged): {len(after)}; "
         f"seeds with bad runs: {bad_any}")
L.append(f"device paths in analysed set: {paths}; min per-step regret {mn}")
if comp:
    L.append("")
    L.append("Reported, not judged:")
    for k, c in S["cells"].items():
        L.append(f"  {k:18s} {c['mean']:7.3f} ± {c['se']:.3f} (sd {c['sd']:.2f}, n {c['n']})   Table 5: {c['paper'][0]} ± {c['paper'][1]}")
    L.append(f"  Welch 95% for Delta: [{S['welch95'][0]:+.3f}, {S['welch95'][1]:+.3f}]; corr(R_HP5, R_HP16) = {S['corr_HP5_HP16']:.3f}")
    L.append(f"  sign counts of d_s: {S['sign_counts']}")
    L.append(f"  smallest margin for branch 5 = upper end / mean R_HP(5) = {S['smallest_margin_share']*100:.2f}% (r = {R_MARGIN*100:.2f}%, draft 5%)")
    oc = S["oracle_change"]
    L.append(f"  oracle paired change 16-5: {oc['mean']:+.3f} ± {oc['se']:.3f}, 95% [{oc['t95'][0]:+.3f}, {oc['t95'][1]:+.3f}]"
             + ("  -> clearly non-zero: problem difficulty was not constant across |P| in this run" if S["oracle_change_clearly_nonzero"] else ""))
    L.append(f"  gap HP-Oracle ({S['gap_label']}; pairing failures {S['pairing_failures']}):")
    for k in ("5", "16", "change_16_minus_5"):
        v = S["gap"][k]
        L.append(f"    {k:18s} {v['mean']:+.3f} ± {v['se']:.3f} 95% [{v['t95'][0]:+.3f}, {v['t95'][1]:+.3f}] (n {v['n']})")
    L.append(f"    Welch gaps: 5: {S['gap']['welch_5']}, 16: {S['gap']['welch_16']}")
    L.append(f"  HP-GP-TS prior-selection accuracy: |P|=5 {S['accuracy_HP']['5']:.4f}, |P|=16 {S['accuracy_HP']['16']:.4f}")
    L.append(f"  authors' aggregation check: " + "; ".join(f"{k}: |diff| {v['abs_diff']:.1e}" for k, v in xc.items()))
    if "L2_reported" in S:
        L.append(f"  L2 (Mac arm64, {S['L2_reported']['n_seeds']} seeds, not pooled): {S['L2_reported']['cells']}; "
                 f"OLS slope {S['L2_reported']['hp_ols_slope']}")
    L.append(f"  median wall s per run: {S['wall_s_median']}; max peak RSS kB {S['peak_rss_kb_max']}")
open(os.path.join(RES, "VERDICT.txt"), "w").write("\n".join(L) + "\n")
print("\n".join(L))
