"""Wrapper that runs the authors' CIFAR10/FashionMNIST code without editing it.

It reads cells 0-9 of code/Neural Network/BDC_final.ipynb (read-only), applies the
patches listed in PATCHES (each must match exactly once), executes them, and then
runs its own driver in place of cell 10 (the 3-batch-size sweep) and cell 11 (debug).
See work/CHANGES.md for the list of deviations.
"""
import argparse
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
NB = HERE.parent / "code" / "Neural Network" / "BDC_final.ipynb"

# (old, new, reason). Only infrastructure changes; the training path is untouched.
PATCHES = [
    (
        'DEVICE = torch.device("cuda" if torch.cuda.is_available() else "cpu")',
        'DEVICE = torch.device(__AUDIT_DEVICE__)',
        "device chosen on the command line (authors: cpu)",
    ),
    (
        'RESULTS_DIR = Path("results_bdc_ce_variant_sweep_clarke")',
        'RESULTS_DIR = Path(__AUDIT_RESULTS_DIR__)',
        "write results under papers/<id>/results/",
    ),
]


def load_source() -> str:
    nb = json.loads(NB.read_text())
    cells = [c for c in nb["cells"] if c["cell_type"] == "code"]
    assert len(cells) == 12, len(cells)
    src = "\n\n".join("".join(c["source"]) for c in cells[:10])
    for old, new, _ in PATCHES:
        n = src.count(old)
        assert n == 1, f"patch target found {n} times: {old!r}"
        src = src.replace(old, new)
    return src


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dataset", choices=["cifar10", "fashionmnist"], required=True)
    ap.add_argument("--batch-size", type=int, default=4096)
    ap.add_argument("--seeds", type=str, default="0-9", help="e.g. 0-9 or 0,3,5")
    ap.add_argument("--device", default="cpu")
    ap.add_argument("--out", required=True)
    ap.add_argument("--epochs", type=int, default=None, help="override (timing probe only)")
    ap.add_argument("--methods", default="sgd,bdc")
    ap.add_argument("--no-clarke", action="store_true", help="disable Clarke diagnostics (timing probe only)")
    # FashionMNIST settings from the paper text (tex:1635-1636); not in the authors' code.
    ap.add_argument("--paper-fashion", action="store_true")
    ap.add_argument("--threads", type=int, default=None)
    args = ap.parse_args()

    if "-" in args.seeds:
        a, b = args.seeds.split("-")
        seeds = list(range(int(a), int(b) + 1))
    else:
        seeds = [int(s) for s in args.seeds.split(",")]

    ns = {
        "__name__": "authors_nb",
        "__AUDIT_DEVICE__": args.device,
        "__AUDIT_RESULTS_DIR__": args.out,
        "display": print,  # IPython display() used in print_solution_quality_table
    }
    import torch
    if args.threads:
        torch.set_num_threads(args.threads)
    print("torch", torch.__version__, "threads", torch.get_num_threads(), flush=True)
    exec(compile(load_source(), str(NB), "exec"), ns)

    bs = args.batch_size
    if args.paper_fashion:
        assert args.dataset == "fashionmnist"
        # Values quoted in L0 from tex:1635-1636.
        ns["BATCH_SIZE_SWEEP"].append(bs) if bs not in ns["BATCH_SIZE_SWEEP"] else None
        ns["EPOCHS_BY_BATCH_SIZE"][bs] = 100
        ns["SGD_LR_BY_BATCH_SIZE"][bs] = 8e-2
        ns["BDC_INNER_LR_BY_BATCH_SIZE"][bs] = 1e-2
        ns["RHO_BY_BATCH_SIZE"][bs] = 1e-3
        ns["FIXED_BDC_INNER_ITERS"] = 50

    cfg = ns["make_batch_cfg"](ns["PAPER_CONFIGS"][args.dataset], bs)
    if args.epochs is not None:
        cfg.epochs = args.epochs
    if args.no_clarke:
        cfg.track_weak_clarke_during_training = False
        cfg.clarke_compute_full = False
    grid = ns["build_two_method_grid_for_batch"](bs)
    keep = {"sgd": "full_sgd", "bdc": "bdc"}
    wanted = {keep[m] for m in args.methods.split(",")}
    grid = [m for m in grid if m.algorithm in wanted]

    print(f"cfg={cfg}", flush=True)
    print(f"methods={grid}", flush=True)
    print(f"seeds={seeds}", flush=True)
    # The driver function writes per-seed epoch logs after each run, then combined CSVs.
    # Its combined files are keyed only by dataset/batch, so we write one combined file per seed
    # by calling it once per seed, renaming the outputs (lets long runs resume after a crash).
    out = Path(args.out)
    for seed in seeds:
        tag = f"{cfg.name}_bs{cfg.batch_size}"
        done = out / f"{tag}_seed{seed}_last_iterate_clarke_summary.csv"
        if done.exists():
            print(f"seed {seed} already done, skipping", flush=True)
            continue
        ns["run_dataset_variant_sweep"](cfg, method_grid=grid, seeds=[seed])
        for kind in ["epoch_logs", "last_iterate_clarke_summary", "last_iterate_block_clarke"]:
            src = out / f"{tag}_sgd_bdc_batch_sweep_{kind}.csv"
            src.rename(out / f"{tag}_seed{seed}_{kind}.csv")
        sys.stdout.flush()


if __name__ == "__main__":
    main()
