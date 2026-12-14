"""L3 C3: apply the approved rule (L3_test.md, written 2026-12-14 UTC) to <out>/raw/*.json and <out>/gate.json.
Writes <out>/summary.csv, <out>/per_seed.csv and <out>/VERDICT.txt.
Usage: uv run python l3_verdict.py <out>
"""
import csv, glob, json, os, sys
from collections import defaultdict

THR = {"intensity": 1e-5, "mu_grad": 1e-4, "alpha_grad": 1e-4, "gamma_grad": 1e-4}
A_NS = (100, 1000, 10_000, 100_000)
METHODS = ("S-old", "S-new", "S-old-64", "Q-old")
QTY = ("intensity", "loglik", "mu_grad", "alpha_grad", "gamma_grad")


def main(out):
    recs = [json.load(open(f)) for f in sorted(glob.glob(os.path.join(out, "raw", "*.json")))]
    gate = json.load(open(os.path.join(out, "gate.json")))
    lines = []
    P = lines.append
    # per (method, N, qty, metric): max over seeds and epochs; per seed too
    agg = defaultdict(float)
    seedmax = defaultdict(float)
    for r in recs:
        for e in r["epochs"]:
            for meth, d in e["vs_R64"].items():
                for q, mm in d.items():
                    for k, v in mm.items():
                        key = (meth, r["N"], q, k)
                        agg[key] = max(agg[key], v)
                        sk = (meth, r["N"], r["seed"], q, k)
                        seedmax[sk] = max(seedmax[sk], v)
    Ns = sorted({r["N"] for r in recs})
    seeds_by_N = {N: sorted({r["seed"] for r in recs if r["N"] == N}) for N in Ns}
    with open(os.path.join(out, "summary.csv"), "w", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(["method", "N", "n_seeds", "quantity", "perindex_max", "normwise_max", "perindex_big_max"])
        for meth in METHODS:
            for N in Ns:
                for q in QTY:
                    if (meth, N, q, "perindex") not in agg:
                        continue
                    w.writerow([meth, N, len(seeds_by_N[N]), q, f"{agg[(meth, N, q, 'perindex')]:.3e}",
                                f"{agg[(meth, N, q, 'normwise')]:.3e}",
                                f"{agg.get((meth, N, q, 'perindex_big'), float('nan')):.3e}"])
    with open(os.path.join(out, "per_seed.csv"), "w", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(["method", "N", "seed", "quantity", "perindex_max", "normwise_max"])
        for (meth, N, s, q, k), v in sorted(seedmax.items()):
            if k == "perindex":
                w.writerow([meth, N, s, q, f"{v:.3e}", f"{seedmax[(meth, N, s, q, 'normwise')]:.3e}"])

    P(f"L3 C3 verdict for results/{os.path.basename(os.path.abspath(out))}")
    P(f"runs: " + ", ".join(f"N={N}: seeds {seeds_by_N[N]}" for N in Ns))
    P(f"gate (R64 vs float64 autograd naive): worst per-index {gate['worst_perindex']:.3e} -> "
      f"{'PASS' if gate['pass'] else 'FAIL'}")
    if not gate["pass"]:
        P("VERDICT: none (reference gate failed; comparisons do not count)")
        open(os.path.join(out, "VERDICT.txt"), "w").write("\n".join(lines) + "\n")
        print("\n".join(lines))
        return

    # ---- Part A: S-old vs R64, intensity + mu/alpha grads, N = 1e2..1e5
    a_ns = [N for N in A_NS if N in Ns]
    complete = a_ns == list(A_NS)
    over, normwise_ok = [], True
    for N in a_ns:
        for r in [r for r in recs if r["N"] == N]:
            for e in r["epochs"]:
                for q in ("intensity", "mu_grad", "alpha_grad"):
                    m = e["vs_R64"]["S-old"][q]
                    if m["perindex"] >= THR[q]:
                        over.append((N, r["seed"], e["epoch"], q, m["perindex"], m["normwise"], m["perindex_big"]))
                        if not (m["normwise"] < THR[q] and m["perindex_big"] <= THR[q]):
                            normwise_ok = False
    A = "A-holds" if not over else ("A-normwise" if normwise_ok else "A-fails")
    P("")
    P("Part A (S-old vs R64, per-index max over seeds x epochs; thresholds intensity 1e-5, grads 1e-4):")
    for q in ("intensity", "mu_grad", "alpha_grad"):
        P(f"  {q:10s} " + "  ".join(f"N={N}: {agg[('S-old', N, q, 'perindex')]:.2e} "
                                     f"(normwise {agg[('S-old', N, q, 'normwise')]:.2e})" for N in a_ns))
    P(f"  values over threshold: {len(over)}")
    for o in over[:10]:
        P(f"    N={o[0]} seed={o[1]} ep={o[2]} {o[3]} perindex={o[4]:.2e} normwise={o[5]:.2e} perindex_big={o[6]:.2e}")
    P(f"  -> {A}")

    # ---- Part B: S-old normwise gamma grad, per seed max over epochs
    def gseed(meth, N, s):
        return seedmax.get((meth, N, s, "gamma_grad", "normwise"))
    P("")
    P("Part B (S-old vs R64, normwise gamma-gradient error, max over epochs, per seed; threshold 1e-4):")
    for N in Ns:
        P(f"  N={N}: " + ", ".join(f"s{s} {gseed('S-old', N, s):.2e}" for s in seeds_by_N[N]))
    n5 = [gseed("S-old", 100_000, s) for s in seeds_by_N.get(100_000, [])]
    above5 = sum(v > 1e-4 for v in n5)
    ran6 = 1_000_000 in Ns and 0 in seeds_by_N[1_000_000]
    v6 = gseed("S-old", 1_000_000, 0) if ran6 else None
    all_below = all(gseed("S-old", N, s) <= 1e-4 for N in Ns for s in seeds_by_N[N])
    if above5 >= 3 or (ran6 and v6 > 1e-4):
        B = "B-real"
    elif all_below:
        B = "B-not-real"
    else:
        B = "B-inconclusive"
    P(f"  seeds above 1e-4 at N=1e5: {above5} of {len(n5)}; N=1e6 seed 0: "
      f"{'not run' if not ran6 else f'{v6:.2e}'}")
    P(f"  -> {B}")
    P("  attribution (reported, not judged): normwise gamma-grad max over seeds x epochs")
    for N in Ns:
        P(f"    N={N}: " + "  ".join(f"{m} {agg[(m, N, 'gamma_grad', 'normwise')]:.2e}"
                                     for m in METHODS if (m, N, "gamma_grad", "normwise") in agg))

    # ---- log-likelihood: reported only
    P("")
    P("Log-likelihood relative error vs R64 (reported, not judged), max over seeds x epochs:")
    for N in Ns:
        P(f"  N={N}: " + "  ".join(f"{m} {agg[(m, N, 'loglik', 'perindex')]:.2e}"
                                   for m in METHODS if (m, N, "loglik", "perindex") in agg))

    # amendment 2026-12-14 (reporting only): S-old vs Q-old, the paper's own comparison with the alpha index fixed
    sq = defaultdict(float)
    for r in recs:
        for e in r["epochs"]:
            for q, mm in e.get("S-old_vs_Q-old", {}).items():
                sq[(r["N"], q)] = max(sq[(r["N"], q)], mm["perindex"])
    if sq:
        P("")
        P("S-old vs Q-old (paper's comparison, alpha index fixed; reported, not judged), per-index max over seeds x epochs:")
        for N in sorted({k[0] for k in sq}):
            P(f"  N={N}: " + "  ".join(f"{q} {sq[(N, q)]:.2e}" for q in QTY))
        P("  per-index alpha-grad vs R64 for the float32 reference itself (Q-old): " + "  ".join(
            f"N={N} {agg[('Q-old', N, 'alpha_grad', 'perindex')]:.2e}" for N in Ns if ('Q-old', N, 'alpha_grad', 'perindex') in agg))

    table = {("A-holds", "B-not-real"): "holds",
             ("A-normwise", "B-not-real"): "holds, with a caveat about the paper's metric",
             ("A-holds", "B-inconclusive"): "inconclusive",
             ("A-normwise", "B-inconclusive"): "inconclusive",
             ("A-fails", "B-not-real"): "does not hold",
             ("A-fails", "B-inconclusive"): "does not hold"}
    verdict = "does not hold (paper-era code)" if B == "B-real" else table[(A, B)]
    P("")
    if not complete:
        P(f"NOTE: Part A needs N = 1e2..1e5; this run has {a_ns}. Smoke run only, not the verdict run.")
    P(f"VERDICT: C3 {verdict}   [{A}, {B}]")
    if B == "B-real":
        sn = [agg.get(("S-new", N, "gamma_grad", "normwise")) for N in Ns]
        ok = all(v is not None and v <= 1e-4 for v in sn)
        P(f"  HEAD Eq. 13 scan (S-new) normwise gamma-grad <= 1e-4 at every N run: {'yes' if ok else 'no'} "
          f"({', '.join(f'{v:.2e}' if v is not None else 'n/a' for v in sn)})")
        sn_a = all(agg.get(("S-new", N, q, "perindex"), 1) < THR[q] for N in a_ns
                   for q in ("intensity", "mu_grad", "alpha_grad", "gamma_grad"))
        P(f"  S-new per-index below thresholds for intensity and all gradients at N=1e2..1e5: {'yes' if sn_a else 'no'}")
    open(os.path.join(out, "VERDICT.txt"), "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))


if __name__ == "__main__":
    main(sys.argv[1])
