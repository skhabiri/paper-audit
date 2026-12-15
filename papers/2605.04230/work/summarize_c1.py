"""Summarize C1 parsed runs: per-seed final/best, means +- SE, paired differences, time ratio (stdlib only).
usage: python -I summarize_c1.py results/c1/c1_parsed.json results/c1/c1_summary.json"""
import json, sys, statistics as st, math
R = json.load(open(sys.argv[1])); by = {(r["arm"], r["seed"]): r for r in R}
seeds = sorted({r["seed"] for r in R})
def ms(x): return {"mean": st.mean(x), "sd": st.stdev(x), "se": st.stdev(x) / math.sqrt(len(x)), "n": len(x)}
out = {"per_seed": [], "paper": {"sgdm": "78.97 +- 0.22", "llqr": "79.96 +- 0.10", "time_ratio": 1.32}}
for s in seeds:
    l, g = by[("llqr", s)], by[("sgdm", s)]
    out["per_seed"].append({"seed": s, "llqr_final": l["final_acc"], "sgdm_final": g["final_acc"],
        "diff_final": round(l["final_acc"] - g["final_acc"], 2), "llqr_best": l["best_acc"], "llqr_best_step": l["best_step"],
        "sgdm_best": g["best_acc"], "sgdm_best_step": g["best_step"], "diff_best": round(l["best_acc"] - g["best_acc"], 2),
        "llqr_train_s": l["train_time_s"], "sgdm_train_s": g["train_time_s"]})
P = out["per_seed"]
for k in ("llqr_final", "sgdm_final", "diff_final", "llqr_best", "sgdm_best", "diff_best"):
    out[k] = ms([p[k] for p in P])
out["paired_t_final"] = out["diff_final"]["mean"] / out["diff_final"]["se"]
out["paired_t_best"] = out["diff_best"]["mean"] / out["diff_best"]["se"]
out["n_seeds_llqr_gt_sgdm_final"] = sum(p["diff_final"] > 0 for p in P)
# time ratio only from runs alone on a GPU: all LLQR runs (GPUs 0-4) vs SGDM seed 0 (GPU 5)
out["time_ratio_alone"] = {"llqr_train_s_mean": st.mean(p["llqr_train_s"] for p in P),
    "sgdm_s0_train_s": by[("sgdm", 0)]["train_time_s"],
    "ratio": st.mean(p["llqr_train_s"] for p in P) / by[("sgdm", 0)]["train_time_s"],
    "ratio_seed0_pair": by[("llqr", 0)]["train_time_s"] / by[("sgdm", 0)]["train_time_s"]}
json.dump(out, open(sys.argv[2], "w"), indent=1)
for p in P: print(p)
for k in ("llqr_final", "sgdm_final", "diff_final", "llqr_best", "sgdm_best", "diff_best"):
    print(k, {a: round(b, 3) for a, b in out[k].items()})
print("t_final", round(out["paired_t_final"], 2), "t_best", round(out["paired_t_best"], 2), "llqr>sgdm", out["n_seeds_llqr_gt_sgdm_final"], "/", len(P))
print("time", {a: round(b, 3) for a, b in out["time_ratio_alone"].items()})
