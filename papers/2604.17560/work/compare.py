"""Compare our L2 runs with the paper's figure data and the authors' saved notebook log.

Writes results/L2_compare.json and prints a readable summary. Reads only files.
"""
import json
import math
import re
from pathlib import Path

import numpy as np
import pandas as pd

P = Path(__file__).resolve().parent.parent
R = P / "results"
DATA = P / "paper" / "src" / "Data"
NB = P / "code" / "Neural Network" / "BDC_final.ipynb"
T90 = {2: 6.314, 3: 2.920, 4: 2.353, 5: 2.132, 6: 2.015, 7: 1.943, 8: 1.895, 9: 1.860, 10: 1.833}


def ci90(v):
    v = np.asarray(v, float)
    n = len(v)
    if n < 2:
        return float(v.mean()), float("nan")
    return float(v.mean()), float(T90[n] * v.std(ddof=1) / math.sqrt(n))


def authors_log(batch=4096):
    """Per-seed last-epoch lines printed in the authors' notebook output."""
    nb = json.loads(NB.read_text())
    text = "".join("".join(o.get("text", "")) for c in nb["cells"] for o in c.get("outputs", []))
    pat = re.compile(r"\[cifar10\]\[(\w+?)_bs%d[^\]]*\]\[seed=(\d+)\] epoch 050/50 .*?train_loss=([\d.]+) "
                     r"test_loss=([\d.]+) test_acc=([\d.]+)" % batch)
    rows = [dict(method="sgd" if m.group(1) == "full_sgd" else "bdc", seed=int(m.group(2)),
                 train_loss=float(m.group(3)), test_loss=float(m.group(4)), test_acc=float(m.group(5)))
            for m in pat.finditer(text)]
    return pd.DataFrame(rows)


def nn_runs(d: Path, prefix: str):
    files = sorted(d.glob(f"{prefix}_seed*_epoch_logs.csv"))
    files = [f for f in files if re.search(r"_seed\d+_epoch_logs", f.name) and "bdc_" not in f.name
             and "full_sgd_" not in f.name]
    if not files:
        return None
    df = pd.concat([pd.read_csv(f) for f in files], ignore_index=True)
    df["m"] = np.where(df["algorithm"] == "bdc", "bdc", "sgd")
    return df


def summarize_nn(df, final_epoch):
    last = df[df["epoch"] == final_epoch]
    out = {}
    for m, g in last.groupby("m"):
        out[m] = {"n": int(len(g)), "seeds": sorted(g["seed"].tolist())}
        for col in ["test_accuracy", "test_loss", "train_accuracy", "train_loss", "approx_backward_passes", "seconds"]:
            scale = 100 if "accuracy" in col else 1
            mean, ci = ci90(g[col] * scale)
            out[m][col] = {"mean": mean, "ci90": ci}
    piv = last.pivot(index="seed", columns="m", values="test_accuracy").dropna()
    if {"bdc", "sgd"} <= set(piv.columns) and len(piv):
        d = (piv["bdc"] - piv["sgd"]) * 100
        mean, ci = ci90(d)
        out["paired_test_acc_diff_pts"] = {"per_seed": d.round(3).to_dict(), "mean": mean, "ci90": ci,
                                           "n_positive": int((d > 0).sum()), "n": int(len(d))}
    return out


def paper_row(fname, epoch):
    df = pd.read_csv(DATA / fname)
    r = df[df["epoch"] == epoch].iloc[0]
    return {"acc_mean": float(r["acc_mean"]), "ce_mean": float(r["ce_mean"])}


def main():
    res = {}
    # A1 CIFAR10
    df = nn_runs(R / "cifar10_bs4096_cpu", "cifar10_bs4096")
    if df is not None:
        s = summarize_nn(df, 50)
        s["paper"] = {
            "bdc_test": paper_row("cifar10_results_test_by_epoch_rebuttal.csv", 50),
            "sgd_test": paper_row("cifar10_mc_results_sgd_test_by_epoch_pct.csv", 50),
            "bdc_train": paper_row("cifar10_results_train_by_epoch_rebuttal.csv", 50),
            "sgd_train": paper_row("cifar10_mc_results_sgd_train_by_epoch_pct.csv", 50),
        }
        a = authors_log()
        last = df[df["epoch"] == 50]
        per = []
        for _, r in last.iterrows():
            q = a[(a.method == r["m"]) & (a.seed == r["seed"])]
            if len(q):
                per.append({"method": r["m"], "seed": int(r["seed"]),
                            "ours_test_acc": round(float(r["test_accuracy"]), 4),
                            "authors_test_acc": float(q.iloc[0]["test_acc"]),
                            "ours_test_loss": round(float(r["test_loss"]), 4),
                            "authors_test_loss": float(q.iloc[0]["test_loss"])})
        s["per_seed_vs_authors_log"] = per
        if per:
            dd = pd.DataFrame(per)
            s["max_abs_test_acc_diff_vs_authors_pts"] = float((dd.ours_test_acc - dd.authors_test_acc).abs().max() * 100)
        res["A1_cifar10_bs4096"] = s
    # A4 FashionMNIST reconstruction
    df = nn_runs(R / "fashion_bs4096_paperText_cpu", "fashionmnist_bs4096")
    if df is not None:
        s = summarize_nn(df, 100)
        s["paper"] = {"bdc_test": paper_row("fashion_test_ce_acc_with_ci_rebuttal.csv", 100),
                      "sgd_test": paper_row("fashion_test_ce_acc_with_ci_sgd_rebuttal.csv", 100)}
        res["A4_fashion_bs4096_paperText"] = s
    # A2 SDL synthetic
    d = R / "sdl_synthetic"
    if d.exists():
        s = {"paper": {}, "ours": {}}
        for metric, fname in [("rec_errors", "rec_errors_3_alpha_0_1.csv"), ("sparsities", "sparsities_3_alpha_0_1.csv")]:
            p = pd.read_csv(DATA / fname).iloc[-1]
            s["paper"][metric] = {k: float(p[k]) for k in p.index if k != "True_sparsity"}
            for f in sorted(d.glob(f"{metric}_synthetic_alpha_0_1_seed*.csv")):
                seed = f.stem.split("seed")[-1]
                o = pd.read_csv(f).iloc[-1]
                s["ours"].setdefault(f"seed{seed}", {})[metric] = {k: float(o[k]) for k in o.index}
        res["A2_sdl_synthetic"] = s
    out = R / "L2_compare.json"
    out.write_text(json.dumps(res, indent=2, default=float))
    print(json.dumps(res, indent=2, default=float))
    print("wrote", out)


if __name__ == "__main__":
    main()
