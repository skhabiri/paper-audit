"""C3 anchor: reproduce App. D / Table 4 (main.tex:843-916) with the authors' paper-era code (ae72972).

Paper setup (main.tex:845-851): M=10, K=3, 5 seeds, N in {1e2..1e6}; fit 10 epochs with the prefix
scan; at each epoch also compute intensity, log-likelihood and gradients with the sequential and naive
implementations; report max_j |x_j - x*_j| / (|x*_j| + 1e-12) over indices, epochs, seeds.

The App. D driver is not released (L1). What this script uses from the authors' code, unchanged:
  - log-likelihood and gradients: HawkesBase.nll with runtime_config.intensity_implementation set to
    "parallel" (scan, manual grads), "sequential" and "general" (naive) (hawkes_base.py:376-405).
    Gradients are .grad of the raw parameters (_inv_mu, _inv_alpha, _inv_gamma) after nll.backward().
    The softplus chain factor is identical for all methods, so relative errors equal those of the
    mu/alpha/gamma gradients up to float32 rounding.
  - scan intensities: HawkesBase.intensity_at_events(seq, return_full_intensity=False) (:530-624).
  - sequential intensities: HawkesBase.intensity_at_next_event called event by event (:681-742), the
    authors' sequential recurrence used by their simulator.
  - naive intensities: naive_intensity() below, a copy of _log_sum_intensity_general_implementation
    (:766-799) that returns the per-event intensity instead of its log-sum (the only change).
Fitting loop: re-implements HawkesBase.fit (:179-332) so the three methods can be evaluated on the same
parameters before each optimizer step: Adam lr 0.1, loss = scan nll + off-diagonal L1 hinge penalty with
lambda1=0.01, h=0.05, no nuclear norm (main.tex:415). Model init: HawkesFullRank defaults (all mu, alpha
= 0.1), gamma init = (0.5, 1.0, 5.0) (not stated in the paper; chosen here).

Usage: uv run python c3_correctness.py <out_dir> [--seeds 0 1 2 3 4] [--Ns 100 1000 ...]
Writes one JSON per (seed, N) and skips existing ones (resume).
"""
import argparse, json, os, sys, time

import numpy as np
import torch

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "src_ae72972", "src"))
from hawkes.models import HawkesFullRank  # noqa: E402
from hawkes.utils import config, EventSequence  # noqa: E402
import gen  # noqa: E402

NAIVE_MAX_N = 10_000  # main.tex:853: naive "could not be run past N=10^4"


def naive_intensity(model, seq):
    """Copy of HawkesBase._log_sum_intensity_general_implementation (hawkes_base.py:775-797 at ae72972),
    returning intensity [N] instead of intensity.log().sum()."""
    t = seq.ti.view(-1, 1, 1)
    ti = seq.ti.view(1, -1, 1)
    mi = seq.mi
    N = ti.shape[1]
    dt = t - ti
    valid = dt > 0
    dt_pos = dt.masked_fill(~valid, 0.0)
    exp_dt = torch.exp(-model.gamma * dt_pos)
    exp_dt = exp_dt * valid
    mus = model.mu[mi].view(N, 1)
    alpha_mi = model.alpha[:, mi].permute(1, 2, 0)
    alpha_batch = alpha_mi[:, mi, :].permute(1, 0, 2)
    excitation = torch.sum(alpha_batch * model.gamma * exp_dt, dim=(1, 2))
    return (mus + excitation.unsqueeze(1)).squeeze(1)


def sequential_intensity(model, seq):
    out = torch.empty(seq.N)
    state = None
    for i in range(seq.N):
        lam, state = model.intensity_at_next_event(
            seq.ti[i], seq.mi[i], seq.ti[:i], seq.mi[:i], state,
            return_full_intensity=False, return_next_state=True)
        out[i] = lam[0]
    return out


def eval_method(model, seq, impl):
    model.runtime_config.intensity_implementation = impl
    model.zero_grad(set_to_none=True)
    nll = model.nll(seq)
    nll.backward()
    grads = {n: p.grad.detach().clone() for n, p in model.named_parameters()}
    with torch.no_grad():
        if impl == "parallel":
            lam = model.intensity_at_events(seq, return_full_intensity=False)
        elif impl == "sequential":
            lam = sequential_intensity(model, seq)
        else:
            lam = naive_intensity(model, seq)
    model.runtime_config.intensity_implementation = "parallel"
    return {"nll": nll.detach().clone(), "lam": lam.detach().clone(), "grads": grads}


def relerr(x, ref):
    x, ref = x.double().reshape(-1), ref.double().reshape(-1)
    return float(((x - ref).abs() / (ref.abs() + 1e-12)).max())


def compare(a, b):
    g = {"_inv_mu": "mu_grad", "_inv_alpha": "alpha_grad", "_inv_gamma": "gamma_grad"}
    out = {"intensity": relerr(a["lam"], b["lam"]), "loglik": relerr(a["nll"], b["nll"])}
    for n, key in g.items():
        out[key] = relerr(a["grads"][n], b["grads"][n])
    return out


def run_one(seed, N, epochs=10):
    mu, alpha, gamma, rate = gen.appd_params(seed)
    rng = np.random.default_rng(seed)
    t64, m = gen.simulate_n(mu, alpha, gamma, N, rng, rate)
    t32 = torch.tensor(t64, dtype=torch.float32)
    ties = int((t32[1:] == t32[:-1]).sum())
    ties64 = int((t64[1:] == t64[:-1]).sum())
    seq = EventSequence(t32, torch.tensor(m), M=10)
    torch.manual_seed(seed)
    rc = config.HawkesRuntimeConfig()  # own instance: the default argument is a shared object
    model = HawkesFullRank(10, torch.tensor([0.5, 1.0, 5.0]), gamma_param=True, runtime_config=rc)
    opt = torch.optim.Adam(model.parameters(), lr=0.1)
    offdiag = ~torch.eye(10, dtype=torch.bool)[None]
    rec = {"seed": seed, "N": N, "T": seq.T, "ties_float32": ties, "ties_float64": ties64,
           "true": {"mu": mu.tolist(), "alpha": alpha.tolist(), "gamma": gamma.tolist()},
           "epochs": []}
    for ep in range(epochs):
        t0 = time.perf_counter()
        r_scan = eval_method(model, seq, "parallel")
        t1 = time.perf_counter()
        r_seq = eval_method(model, seq, "sequential")
        t2 = time.perf_counter()
        e = {"epoch": ep, "nll": {"scan": float(r_scan["nll"]), "seq": float(r_seq["nll"])},
             "scan_vs_seq": compare(r_scan, r_seq),
             "alpha_asym": float((model.alpha - model.alpha.transpose(1, 2)).abs().max()),
             "sec": {"scan": t1 - t0, "seq": t2 - t1}}
        if N <= NAIVE_MAX_N:
            r_nv = eval_method(model, seq, "general")
            e["nll"]["naive"] = float(r_nv["nll"])
            e["scan_vs_naive"] = compare(r_scan, r_nv)
            e["seq_vs_naive"] = compare(r_seq, r_nv)
            e["sec"]["naive"] = time.perf_counter() - t2
        rec["epochs"].append(e)
        print(f"seed={seed} N={N} ep={ep} scan_vs_seq={e['scan_vs_seq']} sec={e['sec']}", flush=True)
        # optimizer step with the scan loss, as HawkesBase.fit does (hawkes_base.py:238-284)
        opt.zero_grad()
        loss = model.nll(seq)
        loss = loss + 0.01 * torch.where((model.alpha < 0.05) & offdiag, model.alpha, 0).sum()
        loss.backward()
        opt.step()
    return rec


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--seeds", type=int, nargs="+", default=[0, 1, 2, 3, 4])
    ap.add_argument("--Ns", type=int, nargs="+", default=[100, 1000, 10_000, 100_000, 1_000_000])
    ap.add_argument("--epochs", type=int, default=10)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    torch.set_num_threads(1)  # the sequential loop gains nothing from threads; keeps runs comparable
    print("torch", torch.__version__, "threads", torch.get_num_threads(), flush=True)
    for N in a.Ns:
        for s in a.seeds:
            f = os.path.join(a.out, f"seed{s}_N{N}.json")
            if os.path.exists(f):
                print("skip", f, flush=True)
                continue
            rec = run_one(s, N, a.epochs)
            with open(f + ".tmp", "w") as fh:
                json.dump(rec, fh)
            os.replace(f + ".tmp", f)


if __name__ == "__main__":
    main()
