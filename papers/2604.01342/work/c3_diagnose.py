"""C3 gap diagnosis (not a tuning step): same data, model, fitting loop and methods as c3_correctness.py,
for N <= 1e4, recording extra quantities that separate the candidate causes of the Table 4 gap.

  1. float32 ties: the naive reference skips pairs with t_j == t_i (`valid = dt > 0`, hawkes_base.py:783),
     the recurrence/scan counts them with weight e^0 = 1. -> intensity error with tied events excluded.
  2. transposed alpha in the sequential log-likelihood integral: alpha[:, :, m] (hawkes_nll_function.py:461)
     vs alpha[:, m, :] in the scan integral (:342) and in the sequential backward (:550). -> nll of the
     sequential method after replacing its integral term with the correctly indexed one, computed here in
     float64 from the closed form sum_i sum_k sum_q alpha[k, m_i, q] (1 - exp(-gamma_k (T - t_i))).
  3. near-zero reference entries in the per-index max relative error -> also a normwise error
     max_j |x_j - x*_j| / max_j |x*_j|.
Usage: uv run python c3_diagnose.py <out_dir>
"""
import json, os, sys, time

import numpy as np
import torch

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import c3_correctness as c3  # noqa: E402  (also puts src_ae72972 on the path)
from hawkes.models import HawkesFullRank  # noqa: E402
from hawkes.utils import config, EventSequence  # noqa: E402
import gen  # noqa: E402


def integral64(model, seq, transposed):
    a = model.alpha.detach().double()
    g = model.gamma.detach().double()
    t = seq.ti.double()
    m = seq.mi
    w = -torch.expm1(-g[None, :] * (seq.T - t[:, None]))  # [N, K]
    rows = a[:, :, m].sum(1) if transposed else a[:, m, :].sum(2)  # [K, N]
    return float((rows.T * w).sum())


def normwise(x, ref):
    x, ref = x.double().reshape(-1), ref.double().reshape(-1)
    return float((x - ref).abs().max() / ref.abs().max())


def run_one(seed, N, epochs=10):
    mu, alpha, gamma, rate = gen.appd_params(seed)
    t64, m = gen.simulate_n(mu, alpha, gamma, N, np.random.default_rng(seed), rate)
    t32 = torch.tensor(t64, dtype=torch.float32)
    seq = EventSequence(t32, torch.tensor(m), M=10)
    tied = torch.zeros(N, dtype=torch.bool)
    tied[1:] = t32[1:] == t32[:-1]
    torch.manual_seed(seed)
    model = HawkesFullRank(10, torch.tensor([0.5, 1.0, 5.0]), gamma_param=True,
                           runtime_config=config.HawkesRuntimeConfig())
    opt = torch.optim.Adam(model.parameters(), lr=0.1)
    offdiag = ~torch.eye(10, dtype=torch.bool)[None]
    rec = {"seed": seed, "N": N, "n_tied_events": int(tied.sum()), "epochs": []}
    for ep in range(epochs):
        r = {k: c3.eval_method(model, seq, impl) for k, impl in
             [("scan", "parallel"), ("seq", "sequential"), ("naive", "general")]}
        with torch.no_grad():
            wrong, right = integral64(model, seq, True), integral64(model, seq, False)
        seq_nll_fixed = float(r["seq"]["nll"]) + (right - wrong) / N  # nll = -(logsum - integral)/N; sign fixed 2026-12-13 (first run had wrong - right)
        e = {"epoch": ep,
             "intensity_untied": {f"{a}_vs_{b}": c3.relerr(r[a]["lam"][~tied], r[b]["lam"][~tied])
                                  for a, b in [("scan", "seq"), ("scan", "naive"), ("seq", "naive")]},
             "loglik_seq_fixed_vs_scan": abs(seq_nll_fixed - float(r["scan"]["nll"])) / abs(float(r["scan"]["nll"])),
             "loglik_seq_vs_scan": c3.relerr(r["seq"]["nll"], r["scan"]["nll"]),
             "integral_transposed_minus_correct_over_N": (wrong - right) / N,
             "grad_normwise": {f"{a}_vs_{b}": {n: normwise(r[a]["grads"][n], r[b]["grads"][n]) for n in r[a]["grads"]}
                               for a, b in [("scan", "seq"), ("scan", "naive"), ("seq", "naive")]},
             "grad_perindex": {f"{a}_vs_{b}": {n: c3.relerr(r[a]["grads"][n], r[b]["grads"][n]) for n in r[a]["grads"]}
                               for a, b in [("scan", "seq"), ("scan", "naive"), ("seq", "naive")]},
             "alpha_asym": float((model.alpha - model.alpha.transpose(1, 2)).abs().max())}
        rec["epochs"].append(e)
        opt.zero_grad()
        loss = model.nll(seq) + 0.01 * torch.where((model.alpha < 0.05) & offdiag, model.alpha, 0).sum()
        loss.backward()
        opt.step()
    print(f"seed={seed} N={N} tied={rec['n_tied_events']} last={json.dumps(rec['epochs'][-1])[:400]}", flush=True)
    return rec


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    torch.set_num_threads(1)
    for N in [100, 1000, 10_000]:
        for s in range(5):
            f = os.path.join(out, f"seed{s}_N{N}.json")
            if not os.path.exists(f):
                json.dump(run_one(s, N), open(f, "w"))
