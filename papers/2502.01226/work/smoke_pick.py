"""L3 smoke arithmetic (brief "L3 smoke", runs on the node with the uv env's python; stdlib only).

  smoke_pick.py <smoke_times.txt> timeout          -> seconds for the CUDA smoke (c): after that the CPU path's best
                                                      rate would already have finished its 32 full runs
  smoke_pick.py <smoke_times.txt> pick <smoke root> -> JSON: c_node, peak RSS, memory.max, K, path and the rates

CPU rate at K (full-T HP-GP-TS |P|=16 runs per second) = K / (T_a * T_b(K) / T_b(1)): the unloaded full run (a)
slowed down by the load factor measured with the T=100 copies (b). The brief picks K by "the most runs finished per
minute" in (b) among K with K x peak RSS <= 80% of memory.max; CUDA is used only if its rate beats the CPU rate at
that K.
"""
import json, math, os, re, sys

lines = open(sys.argv[1]).read().splitlines()
mode = sys.argv[2]
rec = {}
for l in lines:
    m = re.match(r"(\w) (\w+) K=(\d+) .*wall_s=([\d.]+)(?: timeout_s=(\d+))?(?: done=(\d+))?", l)
    if m:
        rec[(m.group(1), int(m.group(3)))] = dict(wall=float(m.group(4)), done=int(m.group(6)) if m.group(6) else None,
                                                   timeout=int(m.group(5)) if m.group(5) else None)
Ta = rec[("a", 1)]["wall"]
Tb1 = rec[("b", 1)]["wall"]
cpu = {}
for K in (32, 64, 128):
    r = rec.get(("b", K))
    if not r:
        continue
    cpu[K] = dict(Tb=r["wall"], done=r["done"], runs_per_min_T100=60 * r["done"] / r["wall"],
                  load_factor=r["wall"] / Tb1, full_runs_per_s=K / (Ta * r["wall"] / Tb1))

if mode == "timeout":
    best = max(v["full_runs_per_s"] for v in cpu.values())
    print(int(min(900, math.ceil(32 / best) + 30)))
    sys.exit(0)

root = sys.argv[3]
a_dir = os.path.join(root, "a", "subspace-ol-16-4-3-16")
out = open(os.path.join(a_dir, "hpgpts-1001.out")).read()
m = re.search(r"Maximum resident set size \(kbytes\): (\d+)", out)
peak_kb = int(m.group(1)) if m else None
ex = open(os.path.join(a_dir, "hpgpts-1001.exit")).read()
wall_a = int(re.search(r"wall_s=(\d+)", ex).group(1))
mm = open("/sys/fs/cgroup/memory.max").read().strip() if os.path.exists("/sys/fs/cgroup/memory.max") else "max"
if mm == "max":
    mem_bytes = int(re.search(r"MemTotal:\s+(\d+)", open("/proc/meminfo").read()).group(1)) * 1024
else:
    mem_bytes = int(mm)
fits = {K: (peak_kb is None or K * peak_kb * 1024 <= 0.8 * mem_bytes) for K in cpu}
cands = [K for K in cpu if fits[K] and cpu[K]["done"] == K]
Kbest = max(cands, key=lambda K: cpu[K]["runs_per_min_T100"]) if cands else None
c_node = wall_a / (16 * 500)
c = rec.get(("c", 32), {})
cuda_ok = c.get("done") == 32 and c.get("wall", 1e9) < c.get("timeout", 1e9)
cuda_rate = 32 / c["wall"] if cuda_ok else None
cpu_rate = cpu[Kbest]["full_runs_per_s"] if Kbest else None
path = "cuda" if (cuda_rate and cpu_rate and cuda_rate > cpu_rate) else "cpu"
res = dict(T_a_wall_incl_probe_s=Ta, a_exit_wall_s=wall_a, c_node_s=c_node, T_b1_s=Tb1, cpu=cpu,
           peak_rss_kb=peak_kb, memory_max=mm, memory_bytes_used_for_80pct=mem_bytes, fits_80pct=fits,
           K_best_cpu=Kbest, cpu_full_runs_per_s_at_K=cpu_rate,
           cuda=dict(wall_s=c.get("wall"), timeout_s=c.get("timeout"), done=c.get("done"), full_runs_per_s=cuda_rate,
                     finished_before_timeout=cuda_ok),
           path=path, K=(32 if path == "cuda" else Kbest),
           c_node_for_step_rule_s=(c["wall"] / 8000 if path == "cuda" else c_node), nproc=os.cpu_count())
print(json.dumps(res, indent=1))
