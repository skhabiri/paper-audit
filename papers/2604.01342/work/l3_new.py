"""L3 C3 stage 2 (HEAD 52b7bbf). Rule: L3_test.md (approved 2026-12-14 UTC).

The two commits both install a package named `hawkes`, so the HEAD scan runs in this separate process.
For each <out>/stage/seed{s}_N{N}.npz written by l3_old.py (float32 data + the raw parameters at each
epoch of the paper-era fit), evaluate:
  S-new : authors' HEAD scan, float32, unchanged: Hawkes.nll (hawkes_base.py:344-383, Eq. 13 gamma-gradient
          in _hawkes_nll.py:208-248); intensities from intensity_states + intensity_at_events (:463-560)
and compare to R64 on the same parameter values. Adds "S-new" to vs_R64 in <out>/raw/seed{s}_N{N}.json.

Usage: uv run python l3_new.py <out>
"""
import glob, json, os, sys, time

import numpy as np
import torch

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "src_52b7bbf", "src"))
sys.path.insert(1, HERE)
from hawkes.models import Hawkes, Poisson  # noqa: E402
from hawkes.utils import EventSequence  # noqa: E402
import r64  # noqa: E402


def metrics(x, ref, scalar=False):  # same as l3_old.metrics (not imported: it would import the old package)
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


def main(out):
    torch.set_num_threads(1)
    print("torch", torch.__version__, "HEAD package", Hawkes.__module__, flush=True)
    for f in sorted(glob.glob(os.path.join(out, "stage", "*.npz"))):
        name = os.path.basename(f)[:-4]
        jf = os.path.join(out, "raw", name + ".json")
        rec = json.load(open(jf))
        if "S-new" in rec["epochs"][0]["vs_R64"]:
            print("skip", name, flush=True)
            continue
        z = np.load(f)
        seq = EventSequence(torch.tensor(z["t"]), torch.tensor(z["m"]), T=float(z["T"]), M=10)
        assert abs(seq.T - rec["T"]) == 0.0
        base = Poisson(10, mu_init=0.1)
        model = Hawkes(torch.tensor([0.5, 1.0, 5.0]), gamma_param=True, base_process=base, alpha_init=0.1)
        for ep, e in enumerate(rec["epochs"]):
            with torch.no_grad():
                base._mu.copy_(torch.tensor(z["raw_mu"][ep]))
                model._alpha.copy_(torch.tensor(z["raw_alpha"][ep]))
                model._gamma.copy_(torch.tensor(z["raw_gamma"][ep]))
                mu, al, ga = (x.detach().double().numpy() for x in (base.mu_values, model.alpha, model.gamma))
            raw = [z["raw_mu"][ep].astype(np.float64), z["raw_alpha"][ep].astype(np.float64),
                   z["raw_gamma"][ep].astype(np.float64)]
            ref = r64.reference(seq.ti.double().numpy(), seq.mi.numpy(), mu, al, ga, seq.T, raw=raw)
            assert abs(ref["nll"] - e["nll"]["R64"]) <= 1e-12 * abs(ref["nll"]), "R64 differs between stages"
            t0 = time.perf_counter()
            model.zero_grad(set_to_none=True)
            base.zero_grad(set_to_none=True)
            nll = model.nll(seq)
            nll.backward()
            with torch.no_grad():
                lam = model.intensity_at_events(seq, model.intensity_states(seq, full_states=False),
                                                full_intensity=False)
            e["sec"]["S-new"] = time.perf_counter() - t0
            e["nll"]["S-new"] = float(nll)
            e["vs_R64"]["S-new"] = {
                "intensity": metrics(lam.numpy(), ref["lam"]),
                "loglik": metrics(float(nll), ref["nll"], scalar=True),
                "mu_grad": metrics(base._mu.grad.numpy(), ref["raw_mu"]),
                "alpha_grad": metrics(model._alpha.grad.numpy(), ref["raw_alpha"]),
                "gamma_grad": metrics(model._gamma.grad.numpy(), ref["raw_gamma"])}
            e["gamma_grad"]["S-new"] = model._gamma.grad.double().numpy().tolist()
            sn = e["vs_R64"]["S-new"]
            print(f"{name} ep={ep} S-new: lam {sn['intensity']['perindex']:.2e} ll {sn['loglik']['perindex']:.2e} "
                  f"a {sn['alpha_grad']['perindex']:.2e} g {sn['gamma_grad']['perindex']:.2e}/"
                  f"{sn['gamma_grad']['normwise']:.2e} sec {e['sec']['S-new']:.2f}", flush=True)
        with open(jf + ".tmp", "w") as fh:
            json.dump(rec, fh)
        os.replace(jf + ".tmp", jf)


if __name__ == "__main__":
    main(sys.argv[1])
