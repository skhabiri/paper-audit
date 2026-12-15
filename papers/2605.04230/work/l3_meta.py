"""Write meta.json for an L3 results folder of 2605.04230 (stdlib only).

usage: python3 -I l3_meta.py <results dir> <mode> <t0> <t1> <instance id> <n runs>
Package versions are read from the node's hardware log (uv pip list) copied back by run_l3.sh.
"""
import glob, hashlib, json, pathlib, re, sys

res, mode, t0, t1, inst, n = sys.argv[1:7]
P = pathlib.Path(__file__).resolve().parent.parent
env = (P / "logs/env_20261215T163649Z_L3_test.txt").read_text().splitlines()
hw = sorted(glob.glob(str(P / "logs/l3_setup_*/hardware_lor_*.txt")))
pk = {}
if hw:
    t = open(hw[-1], errors="replace").read()
    for name in ("jax", "jaxlib", "jax-cuda12-plugin", "jax-cuda12-pjrt", "nvidia-cuda-runtime-cu12", "nvidia-cudnn-cu12",
                 "flax", "optax", "numpy", "tensorflow", "tensorflow-datasets", "aim", "hydra-core"):
        m = re.search(rf"^{re.escape(name)}\s+(\S+)", t, re.M)
        if m: pk[name] = m.group(1)
    m = re.search(r"^(3\.\d+\.\d+)", t, re.M); pk["python"] = m and m.group(1)
    m = re.search(r"Driver Version: (\S+)\s+CUDA Version: (\S+)", t); pk["driver/cuda (nvidia-smi)"] = m and f"{m.group(1)} / {m.group(2)}"
    m = re.search(r"^NVIDIA [^,\n]+", t, re.M); gpu = m and m.group(0)
else:
    gpu = None
rule = P / "L3_rule.md"
bsha = (P / "bundle/l3.tgz.sha256").read_text().split()[0] if (P / "bundle/l3.tgz.sha256").exists() else None
meta = {
    "level": "L3_test",
    "run": env[0],
    "environment": env,
    "remote": {"instance": inst, "cluster": "Lor asia-south-1, 8x H100 80GB, preemptible", "gpu": gpu,
               "hardware_log": hw[-1].replace(str(P) + "/", "") if hw else None},
    "packages": dict(pk, lock="work/uv.lock (sha256 " + hashlib.sha256((P / "work/uv.lock").read_bytes()).hexdigest() + ")"),
    "code": "pinned d2c62b344ff067fc0e4f6d10f389d1d7e0f6e246 as the changed copy work/code_holdout (diff work/code_holdout.diff, sha256 "
            + hashlib.sha256((P / "work/code_holdout.diff").read_bytes()).hexdigest() + ")",
    "bundle_sha256": bsha,
    "data": {"cifar-100-binary.tar.gz sha256": "58a81ae192c23a4be8b1804d68e518ed807d710a4eb253b1f2a199162a40d8ec",
             "tfds": "cifar100 3.0.2 prepared on the node from the shipped tarball (work/tfds_stage.py)",
             "splits": "train train[:45000]; periodic + after-loop held-out train[45000:]; after-loop test"},
    "command": f"INSTANCE={inst} bash papers/2605.04230/work/run_l3.sh {mode}" + (f" {n}" if mode == "full" else ""),
    "settings": {
        "LLQR": "experiment=resnet18-cifar100 sam_mode=null use_preconditioner=true block_structure=e-kfac divergence=ngd ema_decay=0.95 precond_steps=25 precond_lr=0.005 update_preconditioner_every=500 warm_start_precond=false weight_decay=1e-3",
        "SGDM": "experiment=resnet18-cifar100 sam_mode=null use_preconditioner=false block_structure=diagonal weight_decay=1e-3",
        "extra": "total_epochs=3 lr_scheduler.t_max=3 test_eval_freq=500" if mode == "quick" else "none (200 epochs, t_max 200, eval every 2000)",
        "layout": "quick: LLQR s0 GPU 0, SGDM s0 GPU 5 (together)" if mode == "quick" else
                  "LLQR s0-s4 GPUs 0-4 alone; SGDM s0 GPU 5 alone; s1+s3 GPU 6, s2+s4 GPU 7 (mem fraction 0.45)",
    },
    "seeds": "init_key 0" if mode == "quick" else ("init_key 0-4 per arm" if n == "10" else "init_key 0-3 per arm"),
    "l3_rule_sha256": hashlib.sha256(rule.read_bytes()).hexdigest(),
    "wall_time": f"{t0} to {t1} (Mac clock, whole run_l3.sh {mode} incl. transfer and polling); per-run train seconds in analysis.json",
}
pathlib.Path(res, "meta.json").write_text(json.dumps(meta, indent=1) + "\n")
print("wrote", pathlib.Path(res, "meta.json"))
