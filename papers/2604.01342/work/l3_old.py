"""L3 C3 stage 1 (paper-era code, ae72972). Rule: L3_test.md (approved 2026-12-14 UTC).

Per (seed, N): same data, model, init and fitting loop as L2 (c3_correctness.py). At each of 10 epochs,
before the optimizer step, evaluate on the same parameters:
  S-old    : authors' scan, float32, unchanged (intensity_implementation="parallel")
  Q-old    : authors' sequential recurrence, float32, with ONE change: the integral term indexes
             alpha[:, m, :] instead of alpha[:, :, m] (ae72972 hawkes_nll_function.py:461). The forward
             is copied below (QOldFixed.forward); it also records each event's intensity (side output
             only, no change to the computation). The backward is the authors', inherited unchanged.
             N <= 1e5 only.
  S-old-64 : the same authors' scan with the model and times cast to float64 (control)
  R64      : our float64 reference (r64.py), on the float32 parameter values the scan sees
Writes <out>/raw/seed{s}_N{N}.json (metrics) and <out>/stage/seed{s}_N{N}.npz (data + per-epoch raw
parameters, read by stage 2 l3_new.py for the HEAD scan).

Usage: uv run python l3_old.py <out> --seeds 0 1 2 3 4 --Ns 100 1000 10000 100000
       uv run python l3_old.py <out> --gate     (reference gate: R64 vs float64 autograd naive)
"""
import argparse, copy, json, os, sys, time

import numpy as np
import torch

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import c3_correctness as c3  # noqa: E402  (puts src_ae72972/src on sys.path)
import gen  # noqa: E402
import r64  # noqa: E402
from hawkes.models import HawkesFullRank  # noqa: E402
from hawkes.models.hawkes_nll_function import HawkesLogSumIntensitySequential  # noqa: E402
from hawkes.utils import config, EventSequence  # noqa: E402

Q_MAX_N = 100_000
_Q_LAM = []


class QOldFixed(HawkesLogSumIntensitySequential):
    """Copy of HawkesLogSumIntensitySequential.forward (ae72972 hawkes_nll_function.py:422-477) with the
    integral index fixed (marked CHANGED) and intensities recorded into _Q_LAM (marked RECORD)."""

    @staticmethod
    def forward(ctx, seq, mu_at_events, alpha, gamma, gamma_param, integrated_excitation=False):
        K = gamma.shape[0]
        nll_logsum_term = 0.0
        nll_integral_term = 0.0
        state = torch.zeros(K, seq.M, device=seq.ti.device)
        _Q_LAM.clear()  # RECORD
        for i in range(seq.N):
            t, m = seq.ti[i], seq.mi[i]
            dt = (t - seq.ti[i - 1]) if i > 0 else 0.0
            exp_dt = torch.exp(-gamma * dt).unsqueeze(-1)
            alphas = (
                alpha[:, seq.mi[i - 1], :] if i > 0 else torch.zeros_like(alpha[:, 0])
            )
            state = exp_dt * state + exp_dt * alphas
            excitation = torch.sum(gamma[:, None] * state, dim=0)
            intensity = mu_at_events[i] + excitation[m]
            _Q_LAM.append(intensity)  # RECORD
            nll_logsum_term += torch.log(intensity)
            if integrated_excitation:
                exp_term = -torch.expm1(-gamma[:, None] * (seq.T - t))
                nll_integral_term += torch.sum(alpha[:, m, :] * exp_term)  # CHANGED: was alpha[:, :, m]
        ctx.M, ctx.T = seq.M, seq.T
        ctx.gamma_param = gamma_param
        ctx.integrated_excitation = integrated_excitation
        ctx.save_for_backward(seq.ti, seq.mi, mu_at_events, alpha, gamma)
        return nll_logsum_term - nll_integral_term


def eval_q_old(model, seq):
    """Mirrors HawkesBase._nll_sequential_intensity (ae72972 hawkes_base.py:421-434, 744-765)."""
    model.zero_grad(set_to_none=True)
    lsi = QOldFixed.apply(seq, model.mu[seq.mi], model.alpha, model.gamma, True, True)
    nll = -(lsi - model.integrated_base_rate(seq)) / seq.N
    nll.backward()
    grads = {n: p.grad.detach().clone() for n, p in model.named_parameters()}
    lam = torch.stack([x.detach() for x in _Q_LAM])
    return {"nll": nll.detach().clone(), "lam": lam, "grads": grads}


def eval_s_old_64(model, seq):
    m64 = copy.deepcopy(model).double()
    seq64 = EventSequence(seq.ti.double(), seq.mi, T=seq.T, M=seq.M)
    prev = torch.get_default_dtype()
    torch.set_default_dtype(torch.float64)
    try:
        return c3.eval_method(m64, seq64, "parallel")
    finally:
        torch.set_default_dtype(prev)


def metrics(x, ref, scalar=False):
    x = np.asarray(x, np.float64).reshape(-1)
    ref = np.asarray(ref, np.float64).reshape(-1)
    d = np.abs(x - ref)
    per = d / (np.abs(ref) + 1e-12)
    out = {"perindex": float(per.max()), "normwise": float(d.max() / np.abs(ref).max())}
    if not scalar:
        big = np.abs(ref) >= 1e-3 * np.abs(ref).max()
        out["perindex_big"] = float(per[big].max())
        out["n_over_1e-4"] = int((per > 1e-4).sum())
        out["n_over_1e-5"] = int((per > 1e-5).sum())
    return out


def compare(res, ref):
    """res from c3.eval_method-like dict (torch), ref from r64.reference with raw grads."""
    g = res["grads"]
    return {"intensity": metrics(res["lam"].numpy(), ref["lam"]),
            "loglik": metrics(float(res["nll"]), ref["nll"], scalar=True),
            "mu_grad": metrics(g["_inv_mu"].numpy(), ref["raw_mu"]),
            "alpha_grad": metrics(g["_inv_alpha"].numpy(), ref["raw_alpha"]),
            "gamma_grad": metrics(g["_inv_gamma"].numpy(), ref["raw_gamma"])}


def ref_for(model, seq):
    with torch.no_grad():
        raw = [model._inv_mu.detach().double().numpy(), model._inv_alpha.detach().double().numpy(),
               model._inv_gamma.detach().double().numpy()]
        mu, al, ga = (x.detach().double().numpy() for x in (model.mu, model.alpha, model.gamma))
    return r64.reference(seq.ti.double().numpy(), seq.mi.numpy(), mu, al, ga, seq.T, raw=raw), (mu, al, ga)


def make_problem(seed, N):
    mu, alpha, gamma, rate = gen.appd_params(seed)
    t64, m = gen.simulate_n(mu, alpha, gamma, N, np.random.default_rng(seed), rate)
    t32 = torch.tensor(t64, dtype=torch.float32)
    seq = EventSequence(t32, torch.tensor(m), M=10)
    torch.manual_seed(seed)
    model = HawkesFullRank(10, torch.tensor([0.5, 1.0, 5.0]), gamma_param=True,
                           runtime_config=config.HawkesRuntimeConfig())
    return seq, model, int((t32[1:] == t32[:-1]).sum())


def step(model, opt, seq, offdiag):
    """Optimizer step as in L2 c3_correctness.py (HawkesBase.fit, hawkes_base.py:238-284)."""
    opt.zero_grad()
    loss = model.nll(seq) + 0.01 * torch.where((model.alpha < 0.05) & offdiag, model.alpha, 0).sum()
    loss.backward()
    opt.step()


def run_one(seed, N, epochs, stage_dir):
    seq, model, ties = make_problem(seed, N)
    opt = torch.optim.Adam(model.parameters(), lr=0.1)
    offdiag = ~torch.eye(10, dtype=torch.bool)[None]
    rec = {"seed": seed, "N": N, "T": seq.T, "ties_float32": ties, "epochs": []}
    raws = {"mu": [], "alpha": [], "gamma": []}
    for ep in range(epochs):
        raws["mu"].append(model._inv_mu.detach().numpy().copy())
        raws["alpha"].append(model._inv_alpha.detach().numpy().copy())
        raws["gamma"].append(model._inv_gamma.detach().numpy().copy())
        e = {"epoch": ep, "sec": {}, "vs_R64": {}, "nll": {}}
        t0 = time.perf_counter()
        ref, _ = ref_for(model, seq)
        e["sec"]["R64"] = time.perf_counter() - t0
        e["nll"]["R64"] = ref["nll"]
        e["gamma_grad_R64"] = ref["raw_gamma"].tolist()
        methods = [("S-old", lambda: c3.eval_method(model, seq, "parallel")),
                   ("S-old-64", lambda: eval_s_old_64(model, seq))]
        if N <= Q_MAX_N:
            methods.append(("Q-old", lambda: eval_q_old(model, seq)))
        results = {}
        for name, fn in methods:
            t0 = time.perf_counter()
            res = results[name] = fn()
            e["sec"][name] = time.perf_counter() - t0
            e["nll"][name] = float(res["nll"])
            e["vs_R64"][name] = compare(res, ref)
            e.setdefault("gamma_grad", {})[name] = res["grads"]["_inv_gamma"].double().numpy().tolist()
        if "Q-old" in results:  # amendment 2026-12-14: reporting only, the paper's own comparison (scan vs fixed sequential)
            a, b = results["S-old"], results["Q-old"]
            e["S-old_vs_Q-old"] = {
                "intensity": metrics(a["lam"].numpy(), b["lam"].double().numpy()),
                "loglik": metrics(float(a["nll"]), float(b["nll"]), scalar=True),
                **{q: metrics(a["grads"][n].numpy(), b["grads"][n].double().numpy())
                   for n, q in (("_inv_mu", "mu_grad"), ("_inv_alpha", "alpha_grad"), ("_inv_gamma", "gamma_grad"))}}
        rec["epochs"].append(e)
        so = e["vs_R64"]["S-old"]
        print(f"seed={seed} N={N} ep={ep} S-old: lam {so['intensity']['perindex']:.2e} "
              f"ll {so['loglik']['perindex']:.2e} mu {so['mu_grad']['perindex']:.2e} "
              f"a {so['alpha_grad']['perindex']:.2e}/{so['alpha_grad']['normwise']:.2e} "
              f"g {so['gamma_grad']['perindex']:.2e}/{so['gamma_grad']['normwise']:.2e} "
              f"sec {json.dumps({k: round(v, 2) for k, v in e['sec'].items()})}", flush=True)
        step(model, opt, seq, offdiag)
    np.savez(os.path.join(stage_dir, f"seed{seed}_N{N}.npz"), t=seq.ti.numpy(), m=seq.mi.numpy(),
             T=np.float64(seq.T), **{f"raw_{k}": np.stack(v) for k, v in raws.items()})
    return rec


def gate(out):
    """R64 vs float64 autograd naive at N = 100, 1000, seeds 0-1, epochs 0 and 9 (same fit path)."""
    rows, worst = [], 0.0
    for N in (100, 1000):
        for seed in (0, 1):
            seq, model, _ = make_problem(seed, N)
            opt = torch.optim.Adam(model.parameters(), lr=0.1)
            offdiag = ~torch.eye(10, dtype=torch.bool)[None]
            for ep in range(10):
                if ep in (0, 9):
                    ref, (mu, al, ga) = ref_for(model, seq)
                    nv = r64.naive_autograd64(seq.ti.double().numpy(), seq.mi.numpy(), mu, al, ga, seq.T)
                    r = {"seed": seed, "N": N, "epoch": ep}
                    for k in ("lam", "mu", "alpha", "gamma"):
                        r[k] = metrics(ref[k], nv[k])["perindex"]
                    r["nll"] = metrics(ref["nll"], nv["nll"], scalar=True)["perindex"]
                    worst = max(worst, *(r[k] for k in ("lam", "mu", "alpha", "gamma", "nll")))
                    rows.append(r)
                    print("gate", json.dumps(r), flush=True)
                step(model, opt, seq, offdiag)
    res = {"rows": rows, "worst_perindex": worst, "threshold": 1e-10, "pass": worst <= 1e-10}
    json.dump(res, open(os.path.join(out, "gate.json"), "w"), indent=1)
    print(f"GATE worst per-index rel err {worst:.3e} -> {'PASS' if res['pass'] else 'FAIL'}", flush=True)
    return res["pass"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--seeds", type=int, nargs="+", default=[0, 1, 2, 3, 4])
    ap.add_argument("--Ns", type=int, nargs="+", default=[100, 1000, 10_000, 100_000])
    ap.add_argument("--epochs", type=int, default=10)
    ap.add_argument("--gate", action="store_true")
    a = ap.parse_args()
    torch.set_num_threads(1)
    os.makedirs(a.out, exist_ok=True)
    print("torch", torch.__version__, "threads", torch.get_num_threads(), flush=True)
    if a.gate:
        sys.exit(0 if gate(a.out) else 3)
    raw_dir, stage_dir = os.path.join(a.out, "raw"), os.path.join(a.out, "stage")
    os.makedirs(raw_dir, exist_ok=True)
    os.makedirs(stage_dir, exist_ok=True)
    for N in a.Ns:
        for s in a.seeds:
            f = os.path.join(raw_dir, f"seed{s}_N{N}.json")
            if os.path.exists(f):
                print("skip", f, flush=True)
                continue
            rec = run_one(s, N, a.epochs, stage_dir)
            with open(f + ".tmp", "w") as fh:
                json.dump(rec, fh)
            os.replace(f + ".tmp", f)


if __name__ == "__main__":
    main()
