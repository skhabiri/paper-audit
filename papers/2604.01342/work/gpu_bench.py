"""C1 (Fig. 2) and C2 (Fig. 1) timing on a single small GPU (Colab T4 16 GB), with the authors'
paper-era code (ae72972), called through its public API unchanged:

  HawkesFullRank(M, gamma, gamma_param=True, runtime_config=HawkesRuntimeConfig(
      intensity_implementation=X, use_autograd_gradients=Y)).fit(seq, HawkesFitConfig(...))

  config            X             Y      device   paper series (Fig. 2)
  scan_manual       parallel      False  cuda     "Prefix Scan" (the method)
  scan_autograd     parallel      True   cuda     "Prefix Scan (autograd)"  (Blelloch, the default)
  sequential_gpu    sequential    False  cuda     "Sequential (GPU)"
  sequential_cpu    sequential    False  cpu      "Sequential (CPU)"
  naive             general       False  cuda     "Naive"

Fit settings (main.tex:415): Adam lr 0.1, l1 0.01, hinge 0.05, nuclear norm 0 (library default is
0.01; the paper does not use one). Epoch time = HawkesBase.fit's per-epoch perf_counter
(hawkes_base.py:235-289); we report the mean over epochs 2..E (the first, warm-up epoch dropped) with
E a few epochs, not the paper's 1000. Peak memory = fit's torch.cuda.max_memory_allocated (:334).

Data: gen.hub_and_spoke (main.tex:419), one sample per M (seed 0), prefixes of it for each N.
Model init: HawkesFullRank defaults, gamma init (0.5, 1.5, 5.0) (not stated in the paper).

Deviations for a 16 GB T4 (paper: A100 80 GB, batch 2^19 in Fig. 1, inferred 2^20 in Fig. 2):
  batch 2^18 for M <= 500 and 2^17 for M = 1000; N capped per M; Fig. 2 run at M = 1000 (inferred
  from matching Fig. 2's black curve to Fig. 1's M = 1000 curve, see L2_reproduce.md).

Each stage keeps a time budget (--budget seconds) and skips a point whose predicted cost would exceed
what is left. Results are appended per point to <out>/<stage>.jsonl; points already there are skipped
(resume after a Colab disconnect).
"""
import argparse, json, math, os, sys, time

import numpy as np
import torch

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "src_ae72972", "src"))
from hawkes.models import HawkesFullRank  # noqa: E402
from hawkes.utils import config, EventSequence  # noqa: E402
import gen  # noqa: E402

if not torch.cuda.is_available():
    # Wrapper-only change for local smoke tests: fit() calls torch.cuda.max_memory_allocated()
    # unconditionally (hawkes_base.py:334), which raises without CUDA.
    torch.cuda.max_memory_allocated = lambda *a, **k: 0

CONFIGS = {
    "scan_manual": ("parallel", False, "cuda"),
    "scan_autograd": ("parallel", True, "cuda"),
    "sequential_gpu": ("sequential", False, "cuda"),
    "sequential_cpu": ("sequential", False, "cpu"),
    "naive": ("general", False, "cuda"),
}

_DATA = {}


# One sample per M, generated at this length; every N is a prefix of it (shared by quick, c1, c2).
NMAX = {125: 2**24, 250: 2**24, 500: 2**23, 1000: 2**22}


def data(M, N, n_max, cache_dir):
    n_max = NMAX[M]
    key = (M, n_max)
    if key not in _DATA:
        f = os.path.join(cache_dir, f"hub_M{M}_N{n_max}_seed0.npz")
        if os.path.exists(f):
            z = np.load(f)
            t, m = z["t"], z["m"]
        else:
            t0 = time.time()
            t, m = gen.hub_and_spoke(M, n_max, seed=0)
            np.savez(f, t=t, m=m)
            print(f"[data] M={M} N={n_max} generated in {time.time() - t0:.1f}s", flush=True)
        _DATA.clear()
        _DATA[key] = (torch.tensor(t, dtype=torch.float32), torch.tensor(m))
    t, m = _DATA[key]
    return EventSequence(t[:N].clone(), m[:N].clone(), M=M)


def run_point(cfg, M, N, batch, epochs, n_max, cache_dir):
    impl, autograd, dev = CONFIGS[cfg]
    if dev == "cuda" and not torch.cuda.is_available():
        dev = "cpu"
    seq = data(M, N, n_max, cache_dir).to(dev)
    rc = config.HawkesRuntimeConfig(intensity_implementation=impl, use_autograd_gradients=autograd,
                                    prefix_scan_implementation="blelloch")
    model = HawkesFullRank(M, torch.tensor([0.5, 1.5, 5.0], device=dev), gamma_param=True, runtime_config=rc)
    fc = config.HawkesFitConfig(num_steps=epochs, batch_size=(batch if N > batch else None),
                                monitor_interval=10**9, learning_rate=0.1, l1_penalty=0.01,
                                l1_hinge=0.05, nuc_penalty=0)
    if dev == "cuda":
        torch.cuda.synchronize()
    out = model.fit(seq, fc)
    if dev == "cuda":
        torch.cuda.synchronize()
    et = out["epoch_times"]
    meas = et[1:] if len(et) > 1 else et
    return {"epoch_time_s": float(np.mean(meas)), "epoch_times": et,
            "peak_mem_gib": (out["peak_mem_gpu"] / 2**30 if dev == "cuda" else None),
            "device": dev, "batch_size": fc.batch_size, "epochs": epochs,
            "final_loss": out["losses"][-1]}


def sweep(stage, cfg, M, log2_ns, batch, out_path, done, deadline, cache_dir, cap_s, epochs_target_s=15.0):
    n_max = 2 ** max(log2_ns)
    prev = None
    for k in log2_ns:
        N = 2**k
        tag = (cfg, M, N)
        if tag in done:
            prev = done[tag]
            if prev.get("status") != "ok":
                print(f"[{stage}] {cfg} M={M} N=2^{k}: stopped earlier ({prev.get('status')}), not extending", flush=True)
                return
            continue
        # epochs: enough for ~epochs_target_s of measurement, between 2 and 20
        if prev and prev.get("status") == "ok":
            pred_epoch = prev["epoch_time_s"] * 2.2 if cfg != "naive" else prev["epoch_time_s"] * 4.5
            epochs = int(min(20, max(2, math.ceil(epochs_target_s / max(pred_epoch, 1e-3)) + 1)))
            pred_cost = pred_epoch * epochs + 10
            if pred_epoch > cap_s:
                rec = {"status": "skipped_cap", "pred_epoch_s": pred_epoch}
                print(f"[{stage}] {cfg} M={M} N=2^{k}: predicted {pred_epoch:.1f}s/epoch > cap {cap_s}s; stop", flush=True)
                write(out_path, stage, cfg, M, N, k, rec, done)
                return
            if time.time() + pred_cost > deadline:
                print(f"[{stage}] {cfg} M={M} N=2^{k}: predicted {pred_cost:.0f}s exceeds the stage budget; stop", flush=True)
                return
        else:
            epochs = 5
        t0 = time.time()
        try:
            rec = run_point(cfg, M, N, batch, epochs, n_max, cache_dir)
            rec["status"] = "ok"
        except torch.OutOfMemoryError as e:
            rec = {"status": "oom", "error": str(e).splitlines()[0]}
        except RuntimeError as e:
            if "out of memory" in str(e).lower():
                rec = {"status": "oom", "error": str(e).splitlines()[0]}
            else:
                raise
        finally:
            if torch.cuda.is_available():
                torch.cuda.empty_cache()
        rec["wall_s"] = time.time() - t0
        write(out_path, stage, cfg, M, N, k, rec, done)
        print(f"[{stage}] {cfg} M={M} N=2^{k}: {rec.get('status')} "
              f"epoch={rec.get('epoch_time_s', float('nan')):.4g}s mem={rec.get('peak_mem_gib')} "
              f"wall={rec['wall_s']:.1f}s", flush=True)
        if rec["status"] != "ok":
            return
        prev = rec


def write(out_path, stage, cfg, M, N, k, rec, done):
    rec = dict(rec, stage=stage, config=cfg, M=M, N=N, log2_N=k,
               gpu=(torch.cuda.get_device_name() if torch.cuda.is_available() else "none"),
               torch=torch.__version__, utc=time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()))
    with open(out_path, "a") as f:
        f.write(json.dumps(rec) + "\n")
    done[(cfg, M, N)] = rec


def load_done(path):
    done = {}
    if os.path.exists(path):
        for line in open(path):
            r = json.loads(line)
            done[(r["config"], r["M"], r["N"])] = r
    return done


PLANS = {
    # stage: list of (config, M, log2 N range, batch)
    "quick": [(c, 125, range(10, 12), 2**10) for c in CONFIGS],
    "c2": [
        ("scan_manual", 125, range(10, 25), 2**18),
        ("scan_manual", 250, range(10, 25), 2**18),
        ("scan_manual", 500, range(10, 24), 2**18),
        ("scan_manual", 1000, range(10, 23), 2**17),
    ],
    "c1": [
        ("scan_manual", 1000, range(10, 21), 2**17),
        ("scan_autograd", 1000, range(10, 21), 2**17),
        ("naive", 1000, range(10, 17), 2**17),
        ("sequential_gpu", 1000, range(10, 17), 2**17),
        ("sequential_cpu", 1000, range(10, 19), 2**17),
    ],
}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("stage", choices=list(PLANS))
    ap.add_argument("--out", default=os.path.join(HERE, "..", "results"))
    ap.add_argument("--budget", type=float, default=3300.0, help="seconds for the whole stage")
    ap.add_argument("--cap", type=float, default=30.0, help="max predicted seconds per epoch")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    cache_dir = os.path.join(HERE, "..", "data")
    os.makedirs(cache_dir, exist_ok=True)
    out_path = os.path.join(a.out, f"{a.stage}.jsonl")
    done = load_done(out_path)
    deadline = time.time() + a.budget
    print(f"stage={a.stage} torch={torch.__version__} cuda={torch.version.cuda} "
          f"gpu={torch.cuda.get_device_name() if torch.cuda.is_available() else 'none'} "
          f"deterministic={torch.are_deterministic_algorithms_enabled()} budget={a.budget}s", flush=True)
    for cfg, M, ks, batch in PLANS[a.stage]:
        sweep(a.stage, cfg, M, list(ks), batch, out_path, done, deadline, cache_dir, a.cap)
    print(f"stage {a.stage} finished; results in {out_path}", flush=True)


if __name__ == "__main__":
    main()
