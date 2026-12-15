"""Parse run.py logs of 2605.04230 L2 runs (stdlib only).

usage: python parse_logs.py <out.json> <log> [<log> ...]
Per log: arm, seed, test curve [(step, acc)], final (last evaluation) and best accuracy, total training time printed by
run.py, wall clock and peak RSS from /usr/bin/time -v, exit code, refit count and time, and a per-step time measured
between report lines (excluding evaluation time) for projecting smoke runs to 200 epochs.
"""
import json, re, sys

def parse(path):
    t = open(path, errors="replace").read()
    name = path.rsplit("/", 1)[-1]
    m = re.match(r"(\w+?)_(llqr|sgdm)_s(\d+)_", name)
    r = {"log": name, "tag": m and m.group(1), "arm": m and m.group(2), "seed": m and int(m.group(3))}
    r["curve"] = [(int(s), float(a)) for s, a in re.findall(r"Step (\d+) \| Test Accuracy: ([\d.]+)%", t)]
    if r["curve"]:
        r["final_step"], r["final_acc"] = r["curve"][-1]
        b = max(r["curve"], key=lambda x: x[1]); r["best_step"], r["best_acc"] = b
    tt = re.search(r"Training complete! Total Time Elapsed: ([\d.]+) seconds", t)
    r["train_time_s"] = tt and float(tt.group(1))
    ec = re.findall(r"^EXIT_CODE=(\d+)", t, re.M); r["exit_code"] = int(ec[-1]) if ec else None
    rss = re.search(r"Maximum resident set size \(kbytes\): (\d+)", t); r["peak_rss_gb"] = rss and int(rss.group(1)) / 1e6
    w = re.search(r"Elapsed \(wall clock\) time \(h:mm:ss or m:ss\): ([\d:.]+)", t)
    if w:
        p = [float(x) for x in w.group(1).split(":")]; r["wall_s"] = sum(v * 60 ** i for i, v in enumerate(reversed(p)))
    refits = [float(x) for x in re.findall(r"Preconditioner was updated in ([\d.]+) seconds", t)]
    r["refits"], r["refit_time_s"] = len(refits), sum(refits)
    evals = [float(x) for x in re.findall(r"Test accuracy across entire dataset computed in ([\d.]+) seconds", t)]
    r["evals"], r["eval_time_mean_s"] = len(evals), (sum(evals) / len(evals) if evals else None)
    # per-step time between the first report line at step >= 400 (after compilation) and the last one
    rep = [(int(s), float(e)) for s, e in re.findall(r"Step (\d+) \| Train Loss: [\d.naninf-]+ \| Time Elapsed: ([\d.]+)", t)]
    rep = [x for x in rep if x[0] >= 400]
    if len(rep) >= 2:
        (s0, e0), (s1, e1) = rep[0], rep[-1]
        n_ev = sum(1 for s, _ in r["curve"] if s0 < s <= s1)
        ev = (r["eval_time_mean_s"] or 0) * n_ev
        r["sec_per_step_excl_eval"] = (e1 - e0 - ev) / (s1 - s0)
        r["steps_per_s"] = 1 / r["sec_per_step_excl_eval"]
    r["nan_lines"] = len(re.findall(r"Train Loss: nan", t))
    r["config_check"] = {k: (re.search(rf"^{k}: (.*)$", t, re.M) or [None, None])[1] for k in
                         ("block_structure", "warm_start_precond", "precond_steps", "precond_lr", "weight_decay",
                          "update_preconditioner_every", "ema_decay", "use_preconditioner", "init_key", "total_epochs")}
    tm = re.search(r"t_max: (\S+)", t); r["config_check"]["lr_scheduler.t_max"] = tm and tm.group(1)
    return r

if __name__ == "__main__":
    out = [parse(p) for p in sys.argv[2:]]
    json.dump(out, open(sys.argv[1], "w"), indent=1)
    for r in out:
        print(r["log"], r["arm"], r["seed"], "final", r.get("final_step"), r.get("final_acc"), "best", r.get("best_acc"),
              "train_s", r["train_time_s"], "wall_s", r.get("wall_s"), "rss_gb", r["peak_rss_gb"],
              "s/step", r.get("sec_per_step_excl_eval"), "rc", r["exit_code"], "refits", r["refits"])
