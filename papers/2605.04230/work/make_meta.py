"""Write meta.json for a results folder of the 2605.04230 L2 run (stdlib only).

usage: python -I make_meta.py <results dir> <json with extra fields: command, settings, seeds, wall_time, notes>
"""
import json, sys, pathlib

P = pathlib.Path(__file__).resolve().parent.parent
env = (P / "logs/env_20261215T134506Z_L2_reproduce.txt").read_text().splitlines()
out, extra = pathlib.Path(sys.argv[1]), json.loads(sys.argv[2])
meta = {
    "level": "L2_reproduce",
    "run": env[0],
    "environment": env,
    "remote": {
        "instance": "284747eb-48c8-44bc-bb98-a08715b403b3 (pa-2605-l2b), Lor asia-south-1, 8x NVIDIA H100 80GB HBM3, preemptible",
        "image": "ghcr.io/skhabiri/paper-audit@sha256:61f453cacdf28d4719c53109fa2a5a320a286b2e02bfc4d797f3f627af63a1e0",
        "driver": "580.196.07 (nvidia-smi CUDA 13.0)",
        "cpu": "Intel Xeon Platinum 8481C, 208 cores, 1.8 TB RAM",
        "hardware_log": "logs/hardware_lor_20261215T142629Z.txt",
    },
    "packages": {"python": "3.11.18", "jax": "0.5.3", "jaxlib": "0.5.3", "jax-cuda12-plugin": "0.5.3",
                 "nvidia-cuda-runtime-cu12": "12.9.79", "nvidia-cudnn-cu12": "9.29.0.40", "flax": "0.10.6",
                 "optax": "0.2.6", "numpy": "2.3.4", "tensorflow": "2.20.0", "tensorflow-datasets": "4.9.9",
                 "aim": "3.29.1", "hydra-core": "1.3.2", "lock": "work/uv.lock"},
    "code": "papers/2605.04230/code at d2c62b344ff067fc0e4f6d10f389d1d7e0f6e246 (git archive, shipped in bundle b.tgz sha256 f537236795b3c466c9249bc41b1dee552bc6dbc4caaf889280e2de1368819163)",
    "data": {"cifar100 tfds": "3.0.2", "cifar-100-binary.tar.gz sha256": "58a81ae192c23a4be8b1804d68e518ed807d710a4eb253b1f2a199162a40d8ec",
             "train tfrecord sha256": "a5f65de7871b13f5d0f2a0445beeb17674f4acbab54af1e7f1f11291d6e79f9a",
             "test tfrecord sha256": "b9b81aa20d085bd8106309519524d6882cfa70dc4eb46258da39d33799c7412b"},
    "l3_rule_sha256": None,
}
meta.update(extra)
out.mkdir(parents=True, exist_ok=True)
(out / "meta.json").write_text(json.dumps(meta, indent=1) + "\n")
print("wrote", out / "meta.json")
