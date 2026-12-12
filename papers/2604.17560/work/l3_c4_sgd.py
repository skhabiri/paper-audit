"""L3 test of C4 (2604.17560): SBDC vs plain SGD with a validation-tuned step size, CIFAR10, bs 4096, 50 epochs.

Rule: papers/2604.17560/L3_test.md (written and approved before any run).
The authors' notebook (code/Neural Network/BDC_final.ipynb, cells 0-9) is loaded read-only via nn_run.load_source
(the same two infrastructure patches as L2). The SGD loop below is the authors' `full_sgd` branch of
`train_method_one_run` (set_seed(seed); torch.optim.SGD(model.parameters(), lr); CE; step per batch), without the
Clarke diagnostics, which do not touch the SGD path. SBDC numbers are read from the L2 runs, not rerun.

Steps (all in one process, results in --out):
  check   lr 0.1, seed 0, full train: must match L2 SGD seed 0 last-iterate test acc within 0.1 points
  tune    45k/5k train/val split (randperm seed 12345), lr grid {0.1,0.2,0.4,0.8,1.6} (+ up to 2 extensions),
          tuning seeds; score = mean last-iterate val accuracy
  final   selected lr, full train, test seeds, paired with SBDC (same init and data order)
  verdict paired 90% t-CIs of SBDC - SGD, rule applied as written
"""
import argparse
import copy
import json
import math
import sys
import time
from pathlib import Path

import numpy as np
import pandas as pd
import torch
import torch.nn.functional as F
from torch.utils.data import DataLoader, Subset

HERE = Path(__file__).resolve().parent
P = HERE.parent
sys.path.insert(0, str(HERE))
from nn_run import load_source  # noqa: E402

L2_DIR = P / "results" / "cifar10_bs4096_cpu"
SBDC_FILE = "cifar10_bdc_bs4096_rho0p1_innerlr5e-03_it150_seed{s}_epoch_logs.csv"
SGD_L2_FILE = "cifar10_full_sgd_bs4096_lr0p1_seed{s}_epoch_logs.csv"
BASE_GRID = [0.1, 0.2, 0.4, 0.8, 1.6]
VAL_SPLIT_SEED = 12345
N_VAL = 5000


def load_ns(out: Path) -> dict:
    ns = {"__name__": "authors_nb", "__AUDIT_DEVICE__": "cpu",
          "__AUDIT_RESULTS_DIR__": str(out / "authors_nb_unused"), "display": print}
    exec(compile(load_source(), "BDC_final.ipynb", "exec"), ns)
    return ns


def train_sgd(ns, cfg, lr: float, seed: int, mode: str):
    """mode 'full': authors' make_loaders (full train, test). mode 'tune': 45k train / 5k val."""
    # Same initialization as the authors' run_dataset_variant_sweep for this seed.
    ns["set_seed"](seed)
    base = ns["build_model"](cfg.dims, ns["DEVICE"])
    init_state = copy.deepcopy(base.state_dict())

    if mode == "full":
        train_loader, _, eval_loader, _ = ns["make_loaders"](cfg, seed)
    else:
        train_set, _ = ns["get_datasets"](cfg.name, cfg.data_root)
        g = torch.Generator(); g.manual_seed(VAL_SPLIT_SEED)
        perm = torch.randperm(len(train_set), generator=g).tolist()
        val_idx, tr_idx = perm[:N_VAL], perm[N_VAL:]
        common = ns["_loader_common"](cfg)
        sg = torch.Generator(); sg.manual_seed(seed)
        train_loader = DataLoader(Subset(train_set, tr_idx), batch_size=cfg.batch_size, shuffle=True,
                                  generator=sg, drop_last=False, **common)
        eval_loader = DataLoader(Subset(train_set, val_idx), batch_size=cfg.batch_size, shuffle=False,
                                 drop_last=False, **common)

    model = ns["build_model"](cfg.dims, ns["DEVICE"])
    model.load_state_dict(init_state)
    # --- authors' full_sgd branch (train_method_one_run) ---
    ns["set_seed"](seed)
    ns["set_all_trainable"](model, True)
    opt = torch.optim.SGD(model.parameters(), lr=float(lr))
    t0 = time.time()
    diverged = False
    rows = []
    for epoch in range(1, cfg.epochs + 1):
        model.train()
        for x, y in train_loader:
            opt.zero_grad(set_to_none=True)
            loss = F.cross_entropy(model(x), y)
            loss.backward()
            opt.step()
        if not math.isfinite(loss.item()):
            diverged = True
            print(f"  lr={lr} seed={seed} diverged at epoch {epoch}", flush=True)
            break
        m = ns["evaluate"](model, eval_loader, ns["DEVICE"])
        rows.append({"epoch": epoch, "last_batch_train_loss": loss.item(),
                     "eval_loss": m["loss"], "eval_accuracy": m["accuracy"], "seconds": time.time() - t0})
        if epoch % 10 == 0 or epoch == cfg.epochs:
            print(f"  [{mode}] lr={lr} seed={seed} epoch {epoch:03d} eval_acc={m['accuracy']:.4f} "
                  f"eval_loss={m['loss']:.4f} t={time.time() - t0:.0f}s", flush=True)
    if diverged:
        return {"lr": lr, "seed": seed, "mode": mode, "diverged": True, "accuracy": 0.0, "loss": float("nan")}, rows
    return {"lr": lr, "seed": seed, "mode": mode, "diverged": False,
            "accuracy": rows[-1]["eval_accuracy"], "loss": rows[-1]["eval_loss"],
            "seconds": rows[-1]["seconds"]}, rows


def run_one(ns, cfg, lr, seed, mode, out: Path):
    tag = f"{mode}_lr{lr:g}_seed{seed}"
    res, rows = train_sgd(ns, cfg, lr, seed, mode)
    pd.DataFrame(rows).to_csv(out / f"{tag}_epochs.csv", index=False)
    (out / f"{tag}.json").write_text(json.dumps(res, indent=2))
    return res


def paired_ci(d: np.ndarray, tcrit) -> dict:
    n = len(d)
    mean = float(d.mean())
    half = float(tcrit(n) * d.std(ddof=1) / math.sqrt(n)) if n > 1 else float("nan")
    return {"n": n, "mean": mean, "lo": mean - half, "hi": mean + half, "half": half,
            "positive_seeds": int((d > 0).sum()), "per_seed": d.tolist()}


def judge(ci: dict) -> str:
    if ci["lo"] > 0:
        return "favours SBDC, " + ("strong" if ci["lo"] > ci["half"] else "weak")
    if ci["hi"] < 0:
        return "SGD significantly better"
    return "CI includes 0"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--tune-seeds", default="100,101")
    ap.add_argument("--final-seeds", default="0-9")
    ap.add_argument("--mode-name", default="full")
    args = ap.parse_args()
    out = Path(args.out); out.mkdir(parents=True, exist_ok=True)
    tune_seeds = [int(s) for s in args.tune_seeds.split(",")]
    a, b = args.final_seeds.split("-")
    final_seeds = list(range(int(a), int(b) + 1))
    torch.set_num_threads(torch.get_num_threads())
    print("torch", torch.__version__, "threads", torch.get_num_threads(), flush=True)

    ns = load_ns(out)
    cfg = ns["make_batch_cfg"](ns["PAPER_CONFIGS"]["cifar10"], 4096)
    print("cfg", cfg, flush=True)
    assert cfg.epochs == 50 and cfg.batch_size == 4096 and tuple(cfg.dims) == (3072, 1024, 128, 10)

    # 1. check against L2 SGD seed 0
    chk = run_one(ns, cfg, 0.1, 0, "full", out)
    l2 = pd.read_csv(L2_DIR / SGD_L2_FILE.format(s=0)).iloc[-1]
    chk_diff = float(abs(chk["accuracy"] - l2["test_accuracy"]) * 100)
    check = {"ours": float(chk["accuracy"]), "l2": float(l2["test_accuracy"]), "diff_pts": chk_diff,
             "pass": bool(chk_diff <= 0.1)}
    print("CHECK", check, flush=True)
    (out / "check.json").write_text(json.dumps(check, indent=2))
    if not check["pass"]:
        print("CHECK FAILED: loop does not reproduce L2 SGD seed 0; stopping.", flush=True)
        (out / "VERDICT.txt").write_text(f"ABORTED: check failed {check}\n")
        sys.exit(2)

    # 2. tuning on validation split
    scores = {}

    def score(lr):
        if lr not in scores:
            accs = [run_one(ns, cfg, lr, s, "tune", out)["accuracy"] for s in tune_seeds]
            scores[lr] = float(np.mean(accs))
            print(f"TUNE lr={lr:g} mean_val_acc={scores[lr]:.4f} ({accs})", flush=True)
        return scores[lr]

    grid = list(BASE_GRID)
    for lr in grid:
        score(lr)
    extensions = 0
    while extensions < 2:
        best = max(scores, key=scores.get)
        if best == max(scores):
            new = max(scores) * 2
        elif best == min(scores):
            new = min(scores) / 2
        else:
            break
        print(f"best lr {best:g} at grid edge; extending with {new:g}", flush=True)
        score(new); extensions += 1
    best_lr = max(scores, key=scores.get)
    tuning = {"scores": {f"{k:g}": v for k, v in sorted(scores.items())}, "selected_lr": best_lr,
              "extensions": extensions, "tune_seeds": tune_seeds,
              "selected_at_edge_after_extensions": bool(best_lr in (max(scores), min(scores)))}
    print("TUNING", tuning, flush=True)
    (out / "tuning.json").write_text(json.dumps(tuning, indent=2))

    # 3. final paired runs
    rows = []
    for s in final_seeds:
        if best_lr == 0.1 and s == 0:
            r = chk  # identical run already done in the check
        else:
            r = run_one(ns, cfg, best_lr, s, "full", out)
        sb = pd.read_csv(L2_DIR / SBDC_FILE.format(s=s)).iloc[-1]
        sg_l2 = pd.read_csv(L2_DIR / SGD_L2_FILE.format(s=s)).iloc[-1]
        assert int(sb["epoch"]) == 50
        rows.append({"seed": s, "sbdc_acc": float(sb["test_accuracy"]), "sbdc_ce": float(sb["test_loss"]),
                     "sgd_tuned_acc": r["accuracy"], "sgd_tuned_ce": r["loss"],
                     "sgd_paper_acc": float(sg_l2["test_accuracy"]), "sgd_paper_ce": float(sg_l2["test_loss"])})
    df = pd.DataFrame(rows)
    df.to_csv(out / "final_paired.csv", index=False)

    tc = ns["tcrit_90_two_sided"]
    d_acc = paired_ci((df.sbdc_acc - df.sgd_tuned_acc).to_numpy() * 100, tc)
    d_ce = paired_ci((df.sgd_tuned_ce - df.sbdc_ce).to_numpy(), tc)
    ref_acc = paired_ci((df.sbdc_acc - df.sgd_paper_acc).to_numpy() * 100, tc)

    def mci(x, scale=1.0):
        return paired_ci(np.asarray(x) * scale, tc)

    holds = d_acc["lo"] > 0 and d_ce["lo"] > 0
    verdict = "HOLDS" if holds else "DOES NOT HOLD"
    summary = {"mode": args.mode_name, "check": check, "tuning": tuning, "delta_acc_pts": d_acc,
               "delta_ce": d_ce, "reference_untuned_delta_acc_pts": ref_acc,
               "sbdc_acc_pts": mci(df.sbdc_acc, 100), "sgd_tuned_acc_pts": mci(df.sgd_tuned_acc, 100),
               "sbdc_ce": mci(df.sbdc_ce), "sgd_tuned_ce": mci(df.sgd_tuned_ce), "verdict": verdict}
    (out / "summary.json").write_text(json.dumps(summary, indent=2))

    def fmt(c, unit=""):
        return f"{c['mean']:+.3f}{unit} [90% CI {c['lo']:+.3f}, {c['hi']:+.3f}], positive on {c['positive_seeds']}/{c['n']} seeds"

    lines = [
        f"L3 C4 verdict (2604.17560), mode={args.mode_name}, written {time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())}",
        "Rule (L3_test.md, approved 2026-12-12): holds iff both paired 90% CIs (SBDC better) have lower bound > 0.",
        "",
        f"Check (lr 0.1 seed 0 vs L2): ours {check['ours']:.4f} vs L2 {check['l2']:.4f}, diff {check['diff_pts']:.3f} pts -> {'pass' if check['pass'] else 'FAIL'}",
        "Tuning (mean last-iterate val acc, seeds " + ",".join(map(str, tune_seeds)) + "): "
        + ", ".join(f"lr {k}: {v:.4f}" for k, v in tuning["scores"].items()),
        f"Selected lr: {best_lr:g} (extensions used: {extensions}; still at grid edge: {tuning['selected_at_edge_after_extensions']})",
        "",
        f"SBDC test acc      {summary['sbdc_acc_pts']['mean']:.3f} ± {summary['sbdc_acc_pts']['half']:.3f}",
        f"tuned SGD test acc {summary['sgd_tuned_acc_pts']['mean']:.3f} ± {summary['sgd_tuned_acc_pts']['half']:.3f}",
        f"SBDC test CE       {summary['sbdc_ce']['mean']:.4f} ± {summary['sbdc_ce']['half']:.4f}",
        f"tuned SGD test CE  {summary['sgd_tuned_ce']['mean']:.4f} ± {summary['sgd_tuned_ce']['half']:.4f}",
        "",
        f"Delta acc (SBDC - tuned SGD), pts: {fmt(d_acc)} -> {judge(d_acc)}",
        f"Delta CE  (tuned SGD - SBDC):      {fmt(d_ce)} -> {judge(d_ce)}",
        f"(reference, paper's untuned SGD lr 0.1: Delta acc {fmt(ref_acc)})",
        "",
        f"VERDICT: C4 (SBDC beats SGD on CIFAR10, acc and CE) {verdict}",
    ]
    (out / "VERDICT.txt").write_text("\n".join(lines) + "\n")
    print("\n".join(lines), flush=True)


if __name__ == "__main__":
    main()
