"""meta.json for an L3 results folder. Usage: make_meta_l3.py <results dir> <mode> <t0> <t1> <instance id> <command>"""
import glob, hashlib, json, os, re, sys

res, mode, t0, t1, inst, cmd = sys.argv[1:7]
P = os.path.dirname(os.path.dirname(os.path.abspath(res)))
env = sorted(glob.glob(os.path.join(P, "logs", "env_*_L3_test.txt")))[-1]
env_lines = [l for l in open(env).read().splitlines() if l.strip()]
hw = sorted(glob.glob(os.path.join(P, "results", "*_quick", "setup", "hardware_lor_*.txt")))
pk = {}
if hw:
    txt = open(hw[-1]).read()
    for name in ("python", "torch", "gpytorch", "botorch", "linear_operator", "numpy", "polars"):
        m = re.search(rf"^{name} (\S+)", txt, re.M)
        if m: pk[name] = m.group(1)
    m = re.search(r"^torch \S+ cuda (\S+) cuda_available (\S+)", txt, re.M)
    if m: pk["torch_cuda_build"], pk["cuda_available_unrestricted"] = m.group(1), m.group(2)
    m = re.search(r"Model name:\s*(.+)", txt)
    if m: pk["cpu_model"] = m.group(1).strip()
smoke = os.path.join(res, "quick", "smoke.json")
step = os.path.join(res, "step_rule.txt")
meta = dict(level="L3_test", run=env_lines[0], env_lines=env_lines, env_file=os.path.relpath(env, P),
            packages_node=pk, packages_source=os.path.relpath(hw[-1], P) if hw else None,
            analysis_env="Mac: work/code_cea169f/.venv_arm64 (numpy, scipy, polars from the authors' uv.lock)",
            command=cmd, mode=mode, instance=inst, started_utc=t0, ended_utc=t1, clock="Mac (host) clock, date -u",
            settings=("subspace dim16_subdim4_overlaps3_P{5,16}; HP-GP-TS (--algorithm hpts) and Oracle GP-TS "
                      "(--algorithm pets --delta 0.05 --oracle); --num_arms 500 --num_dims 16 --sigma_y 0.25 --horizon 500 "
                      "--true_prior_index -1; OMP/MKL/OPENBLAS threads 1, TQDM_DISABLE=1; work/run_one_linux.sh"),
            seeds=("1001 (smoke and hashes)" if mode == "quick" else open(step).read().strip().splitlines()[-1] if os.path.exists(step) else None),
            l3_rule_sha256=hashlib.sha256(open(os.path.join(P, "L3_rule.md"), "rb").read()).hexdigest(),
            code="git cea169f1dc19b1ba4a06bfd736d5543a3506c606 (git archive of papers/2502.01226/code)")
if os.path.exists(smoke):
    meta["smoke"] = json.load(open(smoke))
json.dump(meta, open(os.path.join(res, "meta.json"), "w"), indent=1)
print("meta.json written")
