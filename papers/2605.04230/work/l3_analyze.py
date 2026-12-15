"""L3 C1-holdout analysis for 2605.04230 (stdlib only). Applies L3_rule.md exactly as written.

usage: python3 -I l3_analyze.py <mode quick|full> <result dir> <paper dir>

<result dir> holds runs/<arm>_s<k>/ (perimage_heldout.csv, perimage_test.csv, hashes_train45k.csv) and logs/<tag>_<arm>_s<k>_*.log.
<paper dir> is papers/2605.04230 (for data/dl/cifar-100-binary.tar.gz, code/, work/code_holdout/, work/code_holdout.diff).
Writes <result dir>/VERDICT.txt and <result dir>/analysis.json.
"""
import csv, difflib, glob, hashlib, json, math, os, re, statistics as st, subprocess, sys, tarfile
from collections import Counter

MODE, RD, P = sys.argv[1], sys.argv[2].rstrip("/"), sys.argv[3].rstrip("/")
TAR_SHA = "58a81ae192c23a4be8b1804d68e518ed807d710a4eb253b1f2a199162a40d8ec"
EPOCHS = 200 if MODE == "full" else 3
TOTAL_STEPS = int(45000 / 128 * EPOCHS) + 1            # utils.py:738 -> 70,313 at 200 epochs, 1,055 at 3
PAPER_GAIN, PAPER_SE = 0.99, 0.24
T_CRIT = {5: 2.132, 4: 2.353}                             # rule: t_{0.95,n-1}
out = {"mode": MODE, "result_dir": RD, "checks": {}, "runs": {}}
problems = []                                             # anything that makes Part A1 apply

# ---------------- logs ----------------
SET_COMMON = {"batch_size": "128", "learning_rate": "0.05", "momentum": "0.9", "main_optimizer": "polyak",
              "weight_decay": "0.001", "total_epochs": str(EPOCHS), "sam_mode": "null", "batch_overlap_fraction": "0.0",
              "test_eval_freq": "2000" if MODE == "full" else "500", "add_train_eval": "false", "record_histograms": "false"}
SET_ARM = {"llqr": {"use_preconditioner": "true", "block_structure": "e-kfac", "divergence": "ngd", "ema_decay": "0.95",
                    "precond_steps": "25", "precond_lr": "0.005", "update_preconditioner_every": "500",
                    "warm_start_precond": "false", "damping": "0.0"},
           "sgdm": {"use_preconditioner": "false", "block_structure": "diagonal"}}
SET_NESTED = {("architecture", "name"): "resnet-18", ("dataset", "name"): "cifar-100", ("dataset", "augment_dataset"): "true",
              ("lr_scheduler", "name"): "cosine_annealing", ("lr_scheduler", "t_max"): str(EPOCHS)}


def parse_log(path):
    t = open(path, errors="replace").read()
    top, nested, sect = {}, {}, None
    for line in t.splitlines():
        m = re.match(r"^([a-z_]+):(?: (.*))?$", line)
        if m:
            sect = m.group(1) if m.group(2) is None else None
            if m.group(2) is not None and m.group(1) not in top:
                top[m.group(1)] = m.group(2)
            continue
        m = re.match(r"^  ([a-z_]+): (.*)$", line)
        if m and sect and (sect, m.group(1)) not in nested:
            nested[(sect, m.group(1))] = m.group(2)
        elif not line.startswith("  "):
            sect = None
    r = {"log": os.path.basename(path)}
    r["curve"] = [(int(s), float(a)) for s, a in re.findall(r"^Step (\d+) \| Test Accuracy: ([\d.]+)%", t, re.M)]
    r["complete"] = "Training complete!" in t
    tt = re.search(r"Training complete! Total Time Elapsed: ([\d.]+) seconds", t)
    r["train_time_s"] = tt and float(tt.group(1))
    m = re.search(r"L3_HOLDOUT sizes: train_ds_size=(\d+) heldout_ds_size=(\d+) test_eval_target_count=(\d+) "
                  r"steps_per_epoch=([\d.]+) total_steps=(\d+)", t)
    r["sizes"] = m and {"train": int(m.group(1)), "heldout": int(m.group(2)), "eval_target": int(m.group(3)),
                        "steps_per_epoch": float(m.group(4)), "total_steps": int(m.group(5))}
    r["final"] = {}
    for m in re.finditer(r"L3_HOLDOUT final (\w+): split=(\S+) ds_size=(\d+) eval_rows=(\d+) hash_rows=(\d+) "
                         r"accuracy=([\d.]+) loss=([\d.naninf]+) flag_mean=([\d.]+) label_mismatches=(\d+)", t):
        r["final"][m.group(1)] = {"split": m.group(2), "ds_size": int(m.group(3)), "eval_rows": int(m.group(4)),
                                  "hash_rows": int(m.group(5)), "acc": float(m.group(6)), "loss": m.group(7),
                                  "flag_mean_printed": float(m.group(8)), "label_mismatches": int(m.group(9))}
    m = re.search(r"L3_HOLDOUT hashes train\[:45000\]: rows=(\d+)", t); r["train45k_rows_printed"] = m and int(m.group(1))
    r["refits"] = len(re.findall(r"Preconditioner was updated in", t))
    r["nan_lines"] = len(re.findall(r"Train Loss: nan", t))
    ec = re.findall(r"^EXIT_CODE=(\d+)", t, re.M); r["exit_code"] = int(ec[-1]) if ec else None
    rss = re.search(r"Maximum resident set size \(kbytes\): (\d+)", t); r["peak_rss_gb"] = rss and int(rss.group(1)) / 1e6
    gpu = re.search(r"^CMD: CUDA_VISIBLE_DEVICES=(\d+) XLA_PYTHON_CLIENT_MEM_FRACTION=(\S+)", t, re.M)
    r["gpu"], r["memfrac"] = (gpu.group(1), gpu.group(2)) if gpu else (None, None)
    r["top"], r["nested"] = top, nested
    return r


def config_diffs(r, arm, seed):
    d = []
    want = dict(SET_COMMON, **SET_ARM[arm], init_key=str(seed))
    for k, v in want.items():
        if r["top"].get(k) != v:
            d.append(f"{k}: printed {r['top'].get(k)!r}, expected {v!r}")
    for k, v in SET_NESTED.items():
        if r["nested"].get(k) != v:
            d.append(f"{'.'.join(k)}: printed {r['nested'].get(k)!r}, expected {v!r}")
    return d


runs = {}
for arm in ("llqr", "sgdm"):
    for s in range(5):
        logs = sorted(glob.glob(f"{RD}/logs/*_{arm}_s{s}_*.log"))
        if not logs:
            continue
        done = [l for l in logs if "Training complete! Total Time" in open(l, errors="replace").read()]
        r = parse_log((done or logs)[-1]); r["all_logs"] = [os.path.basename(l) for l in logs]
        r["config_diffs"] = config_diffs(r, arm, s)
        r["rundir"] = f"{RD}/runs/{arm}_s{s}"
        runs[(arm, s)] = r

# ---------------- per-image files, R-c ----------------
def read_csv(p):
    with open(p, newline="") as f:
        return list(csv.DictReader(f))


for (arm, s), r in runs.items():
    r["files"] = {}
    for name, n in (("heldout", 5000), ("test", 10000)):
        p = f"{r['rundir']}/perimage_{name}.csv"
        if os.path.exists(p):
            rows = read_csv(p)
            r["files"][name] = rows
            r.setdefault("rc", {})[name] = {"rows": len(rows), "rows_ok": len(rows) == n,
                                           "flag_mean": 100.0 * sum(int(x["correct"]) for x in rows) / max(len(rows), 1)}
    p = f"{r['rundir']}/hashes_train45k.csv"
    r["files"]["train45k"] = read_csv(p) if os.path.exists(p) else None

# A run is complete when its log has `Training complete!` and both after-loop accuracies.
for (arm, s), r in runs.items():
    r["is_complete"] = bool(r["complete"] and "heldout" in r["final"] and "test" in r["final"])
pairs = [s for s in range(5) if all(runs.get((a, s), {}).get("is_complete") for a in ("llqr", "sgdm"))]
n = len(pairs)
out["pairs"] = pairs

# R-a
ra = []
for (arm, s), r in runs.items():
    z = r["sizes"]
    if not z or (z["train"], z["heldout"], z["total_steps"]) != (45000, 5000, TOTAL_STEPS):
        ra.append(f"{arm}_s{s}: sizes line {z}")
    for name, nn in (("heldout", 5000), ("test", 10000)):
        f = r["final"].get(name)
        if not f or f["ds_size"] != nn:
            ra.append(f"{arm}_s{s}: after-loop {name} ds_size {f and f['ds_size']}")
out["checks"]["R-a"] = {"pass": not ra, "failures": ra, "expected": [45000, 5000, 10000, TOTAL_STEPS]}

# R-c
rc = []
for (arm, s), r in runs.items():
    for name, nn in (("heldout", 5000), ("test", 10000)):
        c = r.get("rc", {}).get(name)
        f = r["final"].get(name)
        if not c or not c["rows_ok"]:
            rc.append(f"{arm}_s{s}: {name} rows {c and c['rows']} (need {nn})"); continue
        if not f or abs(c["flag_mean"] - f["acc"]) > 0.01:
            rc.append(f"{arm}_s{s}: {name} flag mean {c['flag_mean']:.4f} vs printed {f and f['acc']}")
    t45 = r["files"].get("train45k")
    if t45 is None or len(t45) != 45000:
        rc.append(f"{arm}_s{s}: train45k hash rows {t45 and len(t45)} (need 45000)")
out["checks"]["R-c"] = {"pass": not rc, "failures": rc}

# ---------------- R-b: independent reader of the binary tarball ----------------
tar_path = f"{P}/data/dl/cifar-100-binary.tar.gz"
rb = []
tar_sha = hashlib.sha256(open(tar_path, "rb").read()).hexdigest() if os.path.exists(tar_path) else None
if tar_sha != TAR_SHA:
    rb.append(f"tarball sha256 {tar_sha} != {TAR_SHA}")
bins = {}
if tar_sha == TAR_SHA:
    with tarfile.open(tar_path) as tf:
        for m in tf.getmembers():
            base = os.path.basename(m.name)
            if base in ("train.bin", "test.bin"):
                data = tf.extractfile(m).read()
                recs = []
                for i in range(0, len(data), 3074):
                    fine = data[i + 1]
                    chw = data[i + 2:i + 3074]
                    hwc = bytearray(3072)
                    hwc[0::3], hwc[1::3], hwc[2::3] = chw[0:1024], chw[1024:2048], chw[2048:3072]
                    recs.append((hashlib.sha256(bytes(hwc)).hexdigest(), fine))
                bins[base] = recs
train_ms = Counter(bins.get("train.bin", [])); test_ms = Counter(bins.get("test.bin", []))
out["binary_records"] = {k: len(v) for k, v in bins.items()}
for (arm, s), r in runs.items():
    tag = f"{arm}_s{s}"
    for name in ("heldout", "test"):
        rows = r["files"].get(name) or []
        mis = sum(1 for x in rows if x["label"] != x["hash_label"])
        if mis or not rows:
            rb.append(f"{tag}: {name} alignment mismatches {mis} (rows {len(rows)})")
    ho, t45, te = r["files"].get("heldout") or [], r["files"].get("train45k") or [], r["files"].get("test") or []
    if Counter((x["hash"], int(x["hash_label"])) for x in ho) + Counter((x["hash"], int(x["label"])) for x in t45) != train_ms or not train_ms:
        rb.append(f"{tag}: train side multiset differs from train.bin")
    if Counter((x["hash"], int(x["hash_label"])) for x in te) != test_ms or not test_ms:
        rb.append(f"{tag}: test side multiset differs from test.bin")
out["checks"]["R-b"] = {"pass": not rb, "failures": rb}
# reported, not judged
dup = lambda c: sum(1 for v in Counter(h for h, _ in c).values() if v > 1)
any_run = next(iter(runs.values()), None)
if any_run and any_run["files"].get("heldout") and any_run["files"].get("train45k"):
    hh = {x["hash"] for x in any_run["files"]["heldout"]}; th = {x["hash"] for x in any_run["files"]["train45k"]}
    out["duplicates_reported"] = {"hashes_repeated_in_train.bin": dup(bins.get("train.bin", [])),
                                  "hashes_repeated_in_test.bin": dup(bins.get("test.bin", [])),
                                  "hashes_in_both_heldout_and_train45k": len(hh & th),
                                  "test_hashes_also_in_train.bin": len({h for h, _ in bins.get("test.bin", [])} & {h for h, _ in bins.get("train.bin", [])})}
# D1.2 advisory: row i must be the same image in every run (reported; used to define image i)
for name in ("heldout", "test"):
    cols = [tuple(x["hash"] for x in r["files"][name]) for r in runs.values() if r["files"].get(name)]
    out.setdefault("row_order_identical_across_runs", {})[name] = len(set(cols)) <= 1

# ---------------- R-d: the diff may hold only the allowed hunks ----------------
rd = []
CH = f"{P}/work/code_holdout"
q = subprocess.run(["diff", "-rq", "-x", ".git", f"{P}/code", CH], capture_output=True, text=True).stdout.strip().splitlines()
changed = sorted(l for l in q)
allowed_files = {f"Files {P}/code/run.py and {CH}/run.py differ",
                 f"Files {P}/code/lqr_optimizer/_src/utils/utils.py and {CH}/lqr_optimizer/_src/utils/utils.py differ"}
for l in changed:
    if l not in allowed_files:
        rd.append(f"other change: {l}")
regen = subprocess.run(["diff", "-ru", "-x", ".git", "code", "work/code_holdout"], capture_output=True, text=True, cwd=P).stdout
saved = open(f"{P}/work/code_holdout.diff").read() if os.path.exists(f"{P}/work/code_holdout.diff") else ""
strip_ts = lambda d: re.sub(r"^((?:---|\+\+\+) \S+)\t.*$", r"\1", d, flags=re.M)
if strip_ts(regen) != strip_ts(saved):
    rd.append("work/code_holdout.diff does not match the copy")


def opcodes(a_path, b_path):
    a = open(a_path).read().split("\n"); b = open(b_path).read().split("\n")
    return a, b, [o for o in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes() if o[0] != "equal"]


# utils.py: one added kwarg line inside the signature (803-812) defaulting to None; line 971 changed only in split=
a, b, ops = opcodes(f"{P}/code/lqr_optimizer/_src/utils/utils.py", f"{CH}/lqr_optimizer/_src/utils/utils.py")
for tag, i1, i2, j1, j2 in ops:
    if tag == "insert" and 803 <= i1 <= 812 and j2 - j1 == 1 and re.match(r"^    split: str = None,", b[j1]):
        continue
    if tag == "replace" and (i1, i2) == (970, 971) and j2 - j1 == 1:
        old, new = a[970], b[j1]
        pre, post = old.split("split=")[0], old.split("'test'", 1)[1]
        if new.startswith(pre + "split=") and new.endswith(post) and "split if split is not None else ('train' if train else 'test')" in new:
            continue
    rd.append(f"utils.py hunk not allowed: {tag} orig {i1 + 1}-{i2} new {j1 + 1}-{j2}: {b[j1:j2][:2]}")
# run.py: split kwarg only, inside the calls at 249, 259, 270; one print block after 322; one block after 965
a, b, ops = opcodes(f"{P}/code/run.py", f"{CH}/run.py")
for tag, i1, i2, j1, j2 in ops:
    add = b[j1:j2]
    if tag == "insert" and all("split=" in x and x.strip().startswith("split=") for x in add) and (249 <= i1 <= 257 or 259 <= i1 <= 268):
        continue
    if tag == "replace" and (i1, i2) == (269, 270) and j2 - j1 == 1:
        old, new = a[269], b[j1]
        if new.startswith(old[:-1] + ", split=") and old.endswith(")"):
            continue
    if tag == "insert" and i1 == 322 and all(x.lstrip().startswith("print(") for x in add):
        continue
    if tag == "insert" and i1 == 965:
        continue
    rd.append(f"run.py hunk not allowed: {tag} orig {i1 + 1}-{i2} new {j1 + 1}-{j2}: {add[:2]}")
out["checks"]["R-d"] = {"pass": not rd, "failures": rd}

# ---------------- config ----------------
cfgd = {f"{a}_s{s}": r["config_diffs"] for (a, s), r in runs.items() if r["config_diffs"]}
out["checks"]["config"] = {"pass": not cfgd, "failures": cfgd}

# ---------------- write per-run summary ----------------
for (arm, s), r in runs.items():
    out["runs"][f"{arm}_s{s}"] = {k: r.get(k) for k in ("log", "all_logs", "complete", "is_complete", "train_time_s", "sizes",
                                                       "final", "train45k_rows_printed", "refits", "nan_lines", "exit_code",
                                                       "peak_rss_gb", "gpu", "memfrac", "config_diffs", "rc", "curve")}


def sd(x):
    return st.stdev(x) if len(x) > 1 else float("nan")


def fmt(x, d=2):
    return "nan" if x is None or (isinstance(x, float) and math.isnan(x)) else f"{x:+.{d}f}" if d and x is not None else str(x)


lines = []
checks_ok = all(out["checks"][k]["pass"] for k in ("R-a", "R-b", "R-c", "R-d", "config"))
if MODE == "quick":
    lines.append("C1-holdout quick (smoke): checks only, nothing judged. "
                 + "; ".join(f"{k}: {'pass' if out['checks'][k]['pass'] else 'FAIL'}" for k in ("R-a", "R-b", "R-c", "R-d", "config")))
    for k in ("R-a", "R-b", "R-c", "R-d", "config"):
        lines.append(f"{k}: {json.dumps(out['checks'][k]['failures']) if out['checks'][k]['failures'] else 'ok'}")
    for k, v in out["runs"].items():
        lines.append(f"{k}: complete={v['is_complete']} sizes={v['sizes']} final="
                     + json.dumps({a: (b['acc'], b['flag_mean_printed']) for a, b in (v['final'] or {}).items()})
                     + f" refits={v['refits']} nan={v['nan_lines']} rss_gb={v['peak_rss_gb']} train_s={v['train_time_s']}")
    lines.append(f"row order identical across runs: {out.get('row_order_identical_across_runs')}")
    lines.append(f"duplicates (reported): {out.get('duplicates_reported')}")
else:
    # ---------------- Part A ----------------
    reasons = []
    if n < 4: reasons.append(f"fewer than 4 complete pairs (n = {n})")
    for k in ("R-a", "R-b", "R-c", "R-d"):
        if not out["checks"][k]["pass"]: reasons.append(f"{k} fails")
    if not out["checks"]["config"]["pass"]: reasons.append("printed config differs from Settings")
    res = {"n": n, "pairs": pairs}
    if n >= 2:
        h = {(a, s): runs[(a, s)]["final"]["heldout"]["acc"] for s in pairs for a in ("llqr", "sgdm")}
        tt = {(a, s): runs[(a, s)]["final"]["test"]["acc"] for s in pairs for a in ("llqr", "sgdm")}
        g = [h[("llqr", s)] - h[("sgdm", s)] for s in pairs]; gt = [tt[("llqr", s)] - tt[("sgdm", s)] for s in pairs]
        G = st.mean(g); SE_seed = sd(g) / math.sqrt(n)

        def img_se(name, N):
            rows = {(a, s): runs[(a, s)]["files"][name] for s in pairs for a in ("llqr", "sgdm")}
            # image i = row i of every run's file (rows checked identical across runs above; else join on hash)
            if out["row_order_identical_across_runs"].get(name):
                d = [100.0 * st.mean(int(rows[("llqr", s)][i]["correct"]) - int(rows[("sgdm", s)][i]["correct"]) for s in pairs) for i in range(N)]
            else:
                idx = {k: {x["hash"] + "/" + x["position"]: x for x in v} for k, v in rows.items()}
                keyed = {k: sorted(v, key=lambda x: x["hash"]) for k, v in rows.items()}
                d = [100.0 * st.mean(int(keyed[("llqr", s)][i]["correct"]) - int(keyed[("sgdm", s)][i]["correct"]) for s in pairs) for i in range(N)]
            return sd(d) / math.sqrt(N), d

        SE_img, d_h = img_se("heldout", 5000); SE_img_t, d_t = img_se("test", 10000)
        SE = math.sqrt(SE_seed ** 2 + SE_img ** 2)
        t = T_CRIT.get(n, float("nan"))
        I = (G - t * SE, G + t * SE); I_seed = (G - t * SE_seed, G + t * SE_seed)
        wins = sum(x > 1e-9 for x in g); losses = sum(x < -1e-9 for x in g); ties = n - wins - losses

        def outcome(iv):
            if iv[0] > 0 and wins >= losses: return "holds"
            if iv[1] < 0 and losses >= wins: return "does not hold"
            return "inconclusive"

        if reasons:
            A, A_rule = "inconclusive", "A1 (invalid test): " + "; ".join(reasons)
        elif ties >= (3 if n == 5 else 2):
            A, A_rule = "inconclusive", f"A2 (ties): {ties} of {n}"
        else:
            A = outcome(I)
            A_rule = {"holds": "A3", "does not hold": "A4", "inconclusive": "A5"}[A]
        strength = None
        if A in ("holds", "does not hold"):
            near = min(abs(I[0]), abs(I[1]))
            strength = "weak" if (near <= 0.2 or outcome(I_seed) != A) else "moderate"
            res["strength_reasons"] = {"nearest_end_to_0": near, "seed_only_outcome": outcome(I_seed)}
        else:
            strength = "weak"   # rule names strength for holds/does-not-hold only; an inconclusive verdict carries no strength
            res["strength_reasons"] = {"seed_only_outcome": outcome(I_seed), "note": "inconclusive: strength not graded by the rule"}
        # Part B
        D = G - PAPER_GAIN; SE_B = math.sqrt(SE ** 2 + PAPER_SE ** 2); IB = (D - t * SE_B, D + t * SE_B)
        if A_rule.startswith(("A1", "A2")): B = "not judged"
        elif IB[0] <= 0 <= IB[1]: B = "consistent"
        elif IB[1] < 0: B = "smaller"
        else: B = "larger"
        point = "contains 0.99" if I[0] <= PAPER_GAIN <= I[1] else ("below 0.99" if I[1] < PAPER_GAIN else "above 0.99")
        # reported, not judged
        Dl = [g[i] - gt[i] for i in range(n)]
        SE_delta = math.sqrt(sd(Dl) ** 2 / n + SE_img ** 2 + SE_img_t ** 2)
        Idelta = (st.mean(Dl) - t * SE_delta, st.mean(Dl) + t * SE_delta)
        SE_seed_t = sd(gt) / math.sqrt(n); SE_t = math.sqrt(SE_seed_t ** 2 + SE_img_t ** 2)
        It = (st.mean(gt) - t * SE_t, st.mean(gt) + t * SE_t)
        absacc = {f"{a}_{w}": {"mean": st.mean(src[(a, s)] for s in pairs), "se": sd([src[(a, s)] for s in pairs]) / math.sqrt(n)}
                  for a in ("llqr", "sgdm") for w, src in (("heldout", h), ("test", tt))}
        curve70 = {}; best = {}
        for s in pairs:
            cl = dict(runs[("llqr", s)]["curve"]); cs = dict(runs[("sgdm", s)]["curve"])
            last = 70000 if MODE == "full" else max(cl)
            curve70[s] = cl.get(last, float("nan")) - cs.get(last, float("nan"))
            best[s] = {"llqr_best": max(cl.items(), key=lambda x: x[1]), "sgdm_best": max(cs.items(), key=lambda x: x[1]),
                       "gap_best": max(cl.values()) - max(cs.values())}
        time_alone = {f"llqr_s{s}": runs[("llqr", s)]["train_time_s"] for s in pairs if runs[("llqr", s)]["memfrac"] == "-"}
        sg_alone = {f"sgdm_s{s}": runs[("sgdm", s)]["train_time_s"] for s in pairs if runs[("sgdm", s)]["memfrac"] == "-"}
        ratio = (st.mean(time_alone.values()) / st.mean(sg_alone.values())) if time_alone and sg_alone else None
        res.update(dict(G=G, I=I, I_seed=I_seed, SE=SE, SE_seed=SE_seed, SE_img=SE_img, SE_img_t=SE_img_t, t=t,
                        wins=wins, losses=losses, ties=ties, g={s: g[i] for i, s in enumerate(pairs)},
                        g_test={s: gt[i] for i, s in enumerate(pairs)}, h=h and {f"{a}_s{s}": v for (a, s), v in h.items()},
                        t_acc={f"{a}_s{s}": v for (a, s), v in tt.items()}, PartA=A, PartA_rule=A_rule, strength=strength,
                        D=D, SE_B=SE_B, I_B=IB, PartB=B, point_vs_099=point, delta=dict(zip(pairs, Dl)),
                        delta_mean=st.mean(Dl), delta_I=Idelta, delta_SE=SE_delta,
                        selection="detected" if (Idelta[0] > 0 or Idelta[1] < 0) else "not resolved",
                        test_gain_mean=st.mean(gt), test_gain_I=It, test_gain_SE=SE_t, abs=absacc,
                        gap_at_last_periodic=curve70, best_of_curve=best, time_alone=time_alone, sgdm_alone=sg_alone,
                        time_ratio_alone=ratio,
                        refits={k: v["refits"] for k, v in out["runs"].items()}, nan_lines={k: v["nan_lines"] for k, v in out["runs"].items()},
                        collapsed=[f"{a}_s{s}" for (a, s), v in h.items() if v < 50.0]))
        f2 = lambda iv: f"[{iv[0]:+.3f}, {iv[1]:+.3f}]"
        lines.append(f"C1-holdout: {A} ({strength}) on held-out train[45000:], final eval (pinned = paper-era code, held-out copy); "
                     f"size vs +0.99: {B}; 'small' and 'consistent' are not tested; the overhead part is not tested.")
        lines.append(f"Part A rule branch: {A_rule}; strength basis: {json.dumps(res['strength_reasons'])}")
        lines.append(f"n = {n} pairs {pairs}; t = {t}")
        lines.append(f"G = {G:+.3f} pp; I = G +- t*SE = {f2(I)} (two-sided 90%); SE = {SE:.3f} (SE_seed = {SE_seed:.3f}, SE_img = {SE_img:.3f}); seed-only I = {f2(I_seed)}")
        lines.append(f"wins/losses/ties = {wins}/{losses}/{ties}")
        lines.append("g_s (held-out, LLQR - SGDM, pp): " + ", ".join(f"s{s} {g[i]:+.2f}" for i, s in enumerate(pairs)))
        lines.append(f"Part B: D = G - 0.99 = {D:+.3f}; SE_B = {SE_B:.3f}; I_B = {f2(IB)} -> {B}")
        lines.append(f"Point-value comparison (reported only): I {f2(I)} {point}")
        lines.append("--- reported, not judged ---")
        lines.append("g'_s (test, pp): " + ", ".join(f"s{s} {gt[i]:+.2f}" for i, s in enumerate(pairs)) +
                     f"; mean g' = {st.mean(gt):+.3f}, interval {f2(It)} (SE {SE_t:.3f}; SE_img,t = {SE_img_t:.3f}); L2 50k test gain +0.58 +- 0.21")
        lines.append("Delta_s = g_s - g'_s: " + ", ".join(f"s{s} {Dl[i]:+.2f}" for i, s in enumerate(pairs)) +
                     f"; mean {st.mean(Dl):+.3f}, interval {f2(Idelta)} -> selection effect {res['selection']}")
        lines.append("absolute (mean +- SE): " + "; ".join(f"{k} {v['mean']:.2f} +- {v['se']:.2f}" for k, v in absacc.items()) +
                     " | Table 1: LLQR 79.96, SGDM 78.97 | L2 (50k, test): 79.79 / 79.21")
        lines.append("held-out gap at last periodic eval (step 70,000): " + ", ".join(f"s{s} {v:+.2f}" for s, v in curve70.items()) +
                     f"; mean {st.mean(curve70.values()):+.3f}")
        lines.append("best-of-35 gap (reported only): " + ", ".join(f"s{s} {v['gap_best']:+.2f}" for s, v in best.items()) +
                     f"; mean {st.mean(v['gap_best'] for v in best.values()):+.3f}")
        lines.append(f"refits: {res['refits']}; nan lines: {res['nan_lines']}; collapsed (<50%): {res['collapsed']}")
        lines.append(f"time (runs alone on a GPU): LLQR {time_alone}; SGDM {sg_alone}; ratio {ratio}")
    else:
        lines.append(f"C1-holdout: inconclusive (weak) on held-out train[45000:], final eval (pinned = paper-era code, held-out copy); "
                     f"size vs +0.99: not judged; 'small' and 'consistent' are not tested; the overhead part is not tested.")
        lines.append(f"Part A rule branch: A1 (invalid test): {'; '.join(reasons)}")
    out["result"] = res
    for k in ("R-a", "R-b", "R-c", "R-d", "config"):
        lines.append(f"check {k}: {'pass' if out['checks'][k]['pass'] else 'FAIL ' + json.dumps(out['checks'][k]['failures'])}")
    lines.append(f"row order identical across runs (D1.2, image i = row i): {out.get('row_order_identical_across_runs')}")
    lines.append(f"duplicates (reported): {out.get('duplicates_reported')}")

open(f"{RD}/VERDICT.txt", "w").write("\n".join(lines) + "\n")
json.dump(out, open(f"{RD}/analysis.json", "w"), indent=1, default=str)
print("\n".join(lines))
