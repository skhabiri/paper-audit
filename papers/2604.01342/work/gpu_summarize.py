"""Compare T4 results (results/c1.jsonl, results/c2.jsonl) with values read from the paper's figures
(results/paper_*.csv, made by extract_figs.py). Absolute times are not compared (different GPU); we compare
  C2: per-doubling epoch-time growth t(2N)/t(N) and log-log slope in the batched region, and
      peak-memory flatness once batching starts;
  C1: speedups t_baseline(N) / t_scan_manual(N) at each N where both ran.
Usage: uv run python gpu_summarize.py <results_dir>
Writes <results_dir>/c2_scaling_summary.csv and c1_speedups.csv and prints them."""
import csv, json, math, os, sys
from collections import defaultdict


def load_jsonl(p):
    return [json.loads(l) for l in open(p)] if os.path.exists(p) else []


def load_paper(p):
    d = defaultdict(dict)
    for r in csv.DictReader(open(p)):
        d[(r["series"], r["quantity"])][int(round(float(r["log2_N"])))] = float(r["value"])
    return d


def slope(pts):
    xs = [math.log2(n) for n, _ in pts]
    ys = [math.log2(v) for _, v in pts]
    mx, my = sum(xs) / len(xs), sum(ys) / len(ys)
    return sum((x - mx) * (y - my) for x, y in zip(xs, ys)) / sum((x - mx) ** 2 for x in xs)


def c2(res_dir):
    ours = [r for r in load_jsonl(os.path.join(res_dir, "c2.jsonl")) if r.get("status") == "ok"]
    paper = load_paper(os.path.join(res_dir, "paper_single_hub_and_spoke_performance_summary.csv"))
    rows = []
    for M in sorted({r["M"] for r in ours}):
        pts = sorted((r["log2_N"], r) for r in ours if r["M"] == M)
        batch = max((r["batch_size"] or 0) for _, r in pts)
        lb = int(math.log2(batch)) if batch else 99
        t = {k: r["epoch_time_s"] for k, r in pts}
        mem = {k: r["peak_mem_gib"] for k, r in pts}
        ks = sorted(t)
        big = [k for k in ks if k > lb]
        ptime = paper.get((f"M{M}", "epoch_time_s"), {})
        pmem = paper.get((f"M{M}", "peak_mem_gib"), {})
        for k in ks:
            rows.append({
                "M": M, "log2_N": k, "batched": k > lb, "ours_epoch_s": f"{t[k]:.4g}",
                "ours_growth_vs_prev": (f"{t[k] / t[k - 1]:.3f}" if k - 1 in t else ""),
                "paper_epoch_s_A100": (f"{ptime[k]:.4g}" if k in ptime else ""),
                "paper_growth_vs_prev": (f"{ptime[k] / ptime[k - 1]:.3f}" if k in ptime and k - 1 in ptime else ""),
                "t4_over_a100": (f"{t[k] / ptime[k]:.2f}" if k in ptime else ""),
                "ours_peak_mem_gib": (f"{mem[k]:.3f}" if mem[k] is not None else ""),
                "paper_peak_mem_gib": (f"{pmem[k]:.3f}" if k in pmem else ""),
            })
        if len(big) >= 2:
            s_o = slope([(2 ** k, t[k]) for k in big])
            s_p = slope([(2 ** k, ptime[k]) for k in big if k in ptime]) if all(k in ptime for k in big) else float("nan")
            flat = max(mem[k] for k in big) / min(mem[k] for k in big) if mem[big[0]] is not None else float("nan")
            print(f"C2 M={M}: batched region 2^{big[0]}..2^{big[-1]} (batch 2^{lb}): log-log slope ours {s_o:.3f}, "
                  f"paper {s_p:.3f} (same N range); peak-mem max/min ours {flat:.3f}; "
                  f"growth per doubling ours {[round(t[k] / t[k - 1], 2) for k in big if k - 1 in t]}")
    write(os.path.join(res_dir, "c2_scaling_summary.csv"), rows)


def c1(res_dir):
    ours = [r for r in load_jsonl(os.path.join(res_dir, "c1.jsonl")) if r.get("status") == "ok"]
    stops = [r for r in load_jsonl(os.path.join(res_dir, "c1.jsonl")) if r.get("status") != "ok"]
    paper = load_paper(os.path.join(res_dir, "paper_ablation_performance_comparison.csv"))
    t = defaultdict(dict)
    for r in ours:
        t[r["config"]][r["log2_N"]] = r["epoch_time_s"]
    base = t.get("scan_manual", {})
    pbase = paper.get(("scan_manual", "epoch_time_s"), {})
    rows = []
    for cfg in ["naive", "sequential_cpu", "sequential_gpu", "scan_autograd"]:
        pc = paper.get((cfg, "epoch_time_s"), {})
        for k in sorted(set(t.get(cfg, {})) | set(pc)):
            o = t.get(cfg, {}).get(k)
            rows.append({"baseline": cfg, "log2_N": k,
                         "ours_baseline_s": (f"{o:.4g}" if o else ""),
                         "ours_scan_s": (f"{base[k]:.4g}" if k in base else ""),
                         "ours_speedup": (f"{o / base[k]:.1f}" if o and k in base else ""),
                         "paper_baseline_s": (f"{pc[k]:.4g}" if k in pc else ""),
                         "paper_scan_s": (f"{pbase[k]:.4g}" if k in pbase else ""),
                         "paper_speedup": (f"{pc[k] / pbase[k]:.1f}" if k in pc and k in pbase else "")})
        ks = [k for k in t.get(cfg, {}) if k in base]
        pks = [k for k in pc if k in pbase]
        if ks and pks:
            k, pk = max(ks), max(pks)
            print(f"C1 {cfg}: at its largest N run, ours 2^{k}: {t[cfg][k] / base[k]:.1f}x; "
                  f"paper 2^{pk}: {pc[pk] / pbase[pk]:.1f}x")
    for r in stops:
        print(f"C1 stop: {r['config']} N=2^{r['log2_N']}: {r['status']} {r.get('error', r.get('pred_epoch_s', ''))}")
    write(os.path.join(res_dir, "c1_speedups.csv"), rows)


def write(path, rows):
    if not rows:
        print("no rows for", path)
        return
    with open(path, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    print("wrote", path)


if __name__ == "__main__":
    c2(sys.argv[1])
    c1(sys.argv[1])
