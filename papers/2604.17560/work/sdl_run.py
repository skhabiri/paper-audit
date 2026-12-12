"""Wrapper that runs the authors' synthetic SDL experiment without editing it.

Reads code cells 4 (data generation) and 6 (algorithm + 10x{L1, LQ} runs) of
code/SDL/SDL_final.ipynb (read-only) and executes them unchanged, after fixing the
global NumPy seed (the authors set none). Cell 1 (imports incl. kagglehub, cv2, torch)
is replaced by the numpy/pandas imports cells 4 and 6 need. Cells 9-12 (plots and the
commented-out to_csv) are replaced by the summary below, which computes the same
mean and mean +/- 2*std (np.std, ddof=0) and writes CSVs with correct column names.
"""
import argparse
import json
from pathlib import Path

import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parent
NB = HERE.parent / "code" / "SDL" / "SDL_final.ipynb"


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--seed", type=int, required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--max-iter", type=int, default=None, help="quick test only")
    args = ap.parse_args()

    nb = json.loads(NB.read_text())
    cells = nb["cells"]
    src4 = "".join(cells[4]["source"])
    src6 = "".join(cells[6]["source"])
    assert src4.startswith("def generate_sparse_data") and src6.startswith("def dict_learning_synthetic_data")
    if args.max_iter is not None:
        old = "max_iter=700"
        assert src6.count(old) == 1
        src6 = src6.replace(old, f"max_iter={args.max_iter}")

    np.random.seed(args.seed)
    ns = {"np": np, "pd": pd, "__name__": "authors_sdl"}
    exec(compile(src4, f"{NB}#cell4", "exec"), ns)
    exec(compile(src6, f"{NB}#cell6", "exec"), ns)

    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    res = {}
    for metric in ["rec_errors", "sparsities"]:
        l1 = np.array(ns[f"{metric}_l1"])
        lq = np.array(ns[f"{metric}_lq"])
        np.save(out / f"{metric}_l1_runs_seed{args.seed}.npy", l1)
        np.save(out / f"{metric}_lq_runs_seed{args.seed}.npy", lq)
        m1, s1, mq, sq = l1.mean(0), l1.std(0), lq.mean(0), lq.std(0)
        df = pd.DataFrame({
            "iter": np.arange(l1.shape[1]),
            f"{metric}_L1": m1, "lower_bound_L1": m1 - 2 * s1, "upper_bound_L1": m1 + 2 * s1,
            f"{metric}_LQ": mq, "lower_bound_LQ": mq - 2 * sq, "upper_bound_LQ": mq + 2 * sq,
        })
        df.to_csv(out / f"{metric}_synthetic_alpha_0_1_seed{args.seed}.csv", index=False)
        res[metric] = df.iloc[-1].to_dict()
        print(metric, "final:", res[metric], flush=True)
    (out / f"final_seed{args.seed}.json").write_text(json.dumps(res, indent=2))


if __name__ == "__main__":
    main()
