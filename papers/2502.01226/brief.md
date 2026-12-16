# Brief: Adaptive Prior Selection in Gaussian Process Bandits with Thompson Sampling (2502.01226)
Status: draft by the agent, 2026-12-15. Every value below is a default that runs as written.
Approve: ./audit.sh 2502.01226 --approve brief   (or run with --accept-defaults to take it unread)

Scope in one line: this batch (`batches/lor-c4`, cap $30) is about C4. L2 reproduces the C4 row of Table 5 on this
Mac's CPU at $0. L3 tests C4's trend with many new seeds on one Lor 8x H100 node, at no more than $24.

Why the work is split this way (all *inferred* from the code, nothing measured yet):
- **The work is CPU-bound.** Each run is one Python process on a 500-arm exact GP in float64. Each step does, for
  each of the |P| candidate models, one posterior prediction over the 500 arms and one likelihood update
  (`HyperPrior.py:99-101,67-72`), plus a data update. GPyTorch's per-call overhead dominates, not FLOPs. The code
  uses CUDA if present and the CPU otherwise. It never uses MPS (`DiscretePriorGPBandit.py:136-139`), and MPS has no
  float64 anyway. So the Mac's Apple GPU is unused.
- **The unit of cost** is the model-step: one candidate model at one of the 500 steps, at **c ≈ 20 ms on one CPU
  core** (planning value, range 5–40 ms). The upper bound comes from App. E: "|P|=128 … ~40 min per seed" is at
  most 128 x 500 model-steps in 40 min, so ≤ 37 ms per model-step on a GPU shared by 8 processes (L1 "Hardware").
  On that basis an HP-GP-TS run takes about 10 s x |P| (|P|=5: ~50 s; |P|=16: ~160 s) and an Oracle GP-TS run
  about 10 s. The quick runs measure c, and the step rules below set the seed counts from it.
- **Memory** per process is about 0.5–1 GB (torch + gpytorch + botorch imports; the data are kilobytes). It is
  measured in quick.
- **Fit to Lor.** A Lor node bills 8 GPUs whatever the work uses. This work needs CPU cores, not GPUs, so Lor is a
  poor fit by price, and the GPUs will mostly idle. It is used for L3 only, because the batch asks for Lor and the
  node has many cores (208 visible in 2605.04230's `logs/hardware_lor_20261215T132227Z.txt`). How many of them the
  container may use is measured in the L3 smoke.

Flags checked against the pinned code (`DiscretePriorGPBandit.py`, `parse_args` :70-104). The authors' scripts launch
all eight algorithms per seed (`experiment_scripts/subspace.sh:49-112`). The agent instead writes
`work/run_one.sh`, which calls `python DiscretePriorGPBandit.py` for one (algorithm, |P|, seed) with exactly the
subspace flags of `subspace.sh:36-45`:
- `--seed <s>`: `torch.manual_seed` (:140). Default 3 (:73), so it must be passed.
- `--num_arms 500`: default 200 (:74), so it must be passed.
- `--num_dims 16`: default 1 (:75). It must be passed; with 1 the arms would be a 1-D grid, not uniform in
  [0,20]^16 (`BaseGPModels.py` `init_higher_dim`).
- `--sigma_y 0.25`: default 0.1 (:76), so it must be passed.
- `--horizon 500`: default 500 (:79). The loop is `range(1, horizon + 1)`, so it runs 500 steps with T included
  (`HyperPrior.py:96`). A finished run has 500 data rows after `Data:` and prints `Done` (:206).
- `--true_prior_index -1`: the default (:83). It draws p* uniformly (:123-124) and asserts the index is below the
  prior count (:122). `--priorprobs` and `--true_prior_probs` stay unset, which gives uniform priors (:106-109).
- `--spec experiment_specfiles/subspace/overlapping/dim16_subdim4_overlaps3_P<P>.yml` for P ∈ {5, 8, 12, 16}. All
  four files exist. The default is `kernels.yml` (:80), so it must be passed.
- `--lb 0 --ub 20`: the defaults (:77-78), matching the paper's [0,20]^16.
- `--algorithm`: **the default is `hpucb` (:93), not HP-GP-TS.** Always pass it.
  - HP-GP-TS is `--name "HP-GP-TS" --algorithm hpts` (`subspace.sh:84-88`).
  - Oracle GP-TS is `--name "Oracle GP-TS" --algorithm pets --delta 0.05 --oracle` (`subspace.sh:75-81`). The
    default `--delta` is 0.1 (:95), so 0.05 must be passed.
- `--log_dir experiment_output/subspace-ol-16-4-3-<P>/`: this is the path `plot/scaling.py:133` reads. It is L1's
  fix 1: `subspace.sh:44` writes to `-dummy-`, which the plot scripts never read.
- `--log_file <alg>-<s>.log`, unique per run. The logger opens the file with `filemode="w"` (:23), so a repeated
  name overwrites the earlier run.
- Pairing: for one seed and one |P|, HP-GP-TS and Oracle GP-TS share p*, the arms and f. All three are drawn after
  `manual_seed` and before any algorithm-specific randomness (:140-175, L1). The agent checks that `TruePriorIndex`
  in the first log line is the same for both runs. Pairing holds only when both runs use the same device (CPU or
  CUDA).
- A run's result is its final cumulative regret: the sum of the `regret` column, as in `plot/utils.py:105,147`.
  `plot/utils.py:read_experiment_logs_in_dir` (:119-127) reads every `.log` file in a directory. So L2 and L3 write
  to different output roots, and pooling them is a choice the L3 rule makes, not an accident.

## Claims to reproduce (L2)
- [x] C4: "the regret of HP-GP-TS does not empirically increase with $|P|$" (Sec. 1); "In the subspace experiment, the regret of the prior elimination algorithms scales approximately as $\sqrt{|P|}$ whilst MAP- and HP-GP-TS are consistently close to the constant regret of the oracle." (Sec. 5, Fig. 5); Table 5 HP-GP-TS "88.3 ± 0.9 / 88.8 ± 0.9 / 89.5 ± 0.9 / 90.8 ± 0.9" for |P| = 5, 8, 12, 16, Oracle GP-TS 86.0 → 84.8 (`L0_read.md`) | setting: subspace setup (d=16, 4 active dims per prior, RBF ℓ=8, 500 uniform arms in [0,20]^16, σ=0.25, T=500, p* uniform), |P| ∈ {5, 8, 12, 16}, algorithms HP-GP-TS and Oracle GP-TS only, flags as listed above, on this Mac's CPU, 6 runs at once, each with `OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 TQDM_DISABLE=1` | scale: reduced (seeds 1–120 instead of 500; 2 of the 8 algorithms; no PE-GP-TS, PE-GP-UCB, MAP GP-TS, EEI or SCoreBO) | seeds: 120 (seeds 1–120, the same seeds at every |P|; set by the step rule under "Allowed", between 60 and 200) | code: pinned | est. time: per seed, all four |P| and both algorithms ≈ (41 + 4) x 500 x 20 ms ≈ 7.5 core-min; 120 seeds ≈ 900 core-min / 6 workers ≈ 2.5 h, plus ~0.3 h for setup and quick and ~0.4 h for analysis and writing ≈ 3.2 h
      can show: whether the authors' code gives HP-GP-TS mean regrets near Table 5's 88.3–90.8 (per-|P| s.e. ≈ 20/√120 ≈ 1.8, from the paper's s.e. 0.9 at 500 seeds, i.e. a per-seed SD ≈ 20) and Oracle GP-TS near 86–85; the per-seed paired gap HP-GP-TS − Oracle GP-TS at each |P| and its SD, which sizes L3; HP-GP-TS's prior-selection accuracy at |P|=5 (the paper says "around 96%", App. F), as an observation from the `p_t` column.
      cannot show: the 2.5-point rise from |P|=5 to 16 (difference s.e. ≈ 2.6 at 120 seeds); the PE methods' √|P| growth or MAP GP-TS (not run); the paper's per-seed values (architecture-dependent RNG, `README.md:53`); anything beyond |P|=16 (the design ties the active dimensions to |P|, `create_subspace_specs.py:19,28`).
      # best match: the paper's 500 seeds and all eight algorithms on GPUs ("500 seeds on each setup", Sec. 5; A100/A40/T4/V100, App. E). (a) Closest affordable option: HP-GP-TS + Oracle GP-TS at 500 seeds on Lor in L2. That is 500 x 7.5 ≈ 62 process-h, about 1–2 node-h with 32–64 processes, ≈ $16–32 preemptible (*inferred*). To choose it, set `seeds: 500` and replace "on this Mac's CPU" with "on Lor as in L3" in this line, and raise the money cap to $60. The batch's own cap (`batches/lor-c4/money_cap.txt`, $30) must be raised by the human too. (b) All eight algorithms ≈ 4 x 500 x 5 GPU-min ≈ 167 GPU-h (L1 "Estimated cost"), ≈ $100–340 on Lor, plus 8–12 h wall clock. (c) Free: the same 500 seeds of HP-GP-TS + Oracle on this Mac ≈ 10 h, with `wall clock: 12 h`.
- [ ] C1: "yields a regret bound of order $\O(\sqrt{T \bar{\gamma}_T(P_1) \log T})$" (Sec. 1, Theorem 4.4) | left out: a proof claim. Nothing to run; the open questions are constants in App. B.2 (`L0_read.md`, `L1_code.md`).
      # best match: a separate proof check of App. B.2 (Lemma 4.3, ξ_t with √12 vs √14, η vs η_T); no compute.
- [ ] C2: "Across the experiments, the Thompson sampling based methods outperform PE-GP-UCB." (Sec. 1, Table 2) | left out: not the batch's claim, and it does not fit with C4 in the caps. One Table 2 synthetic column needs 7 algorithms (SCoreBO dropped) x 500 seeds ≈ 44 core-h for Kernel (*inferred*, 32 units of 500 model-steps per seed), so ~7 h on this Mac for one column.
      # best match: the Kernel, Lengthscale (|P|=8) and Subspace (|P|=5) columns at 500 seeds without SCoreBO, on Lor, ≈ 3–5 node-h ≈ $50–80 preemptible. Select it here, raise the money cap and the batch cap, and set wall clock 8.
- [ ] C3: "HP-GP-TS has either the lowest regret or is within 1 standard error of the algorithm with the lowest regret" (Sec. 5, Table 2) | left out: needs every Table 2 column, including PeMS (Caltrans account and browser cookie, ~11 GB, L1 "Data") and SCoreBO (the costliest method).
      # best match: Kernel, Subspace and PNW (data in the repo) at 500 seeds with all eight algorithms ≈ 125 GPU-h (L1) ≈ $100–250 on Lor; PeMS needs the human's PeMS cookie and an interactive run.
- [ ] C5: "HP-GP-TS selects the correct prior more often than the other algorithms" (Sec. 1); kernel accuracy "62.9% and 63.2% for MAP and HP-GP-TS" (Sec. 5) | left out: the comparison needs MAP GP-TS, PE-GP-TS and PE-GP-UCB runs (kernel setup). L2 records HP-GP-TS's own |P|=5 subspace accuracy as an observation only.
      # best match: kernel setup, HP-GP-TS + MAP GP-TS + PE-GP-TS + PE-GP-UCB, 500 seeds ≈ 25 core-h (*inferred*): ~4.5 h on this Mac or under 1 node-h on Lor (≈ $16). Select it here and set wall clock 8 for the local route.

## Claims to test (L3)
- [x] C4: "the regret of HP-GP-TS does not empirically increase with $|P|$" (Sec. 1; Table 5) | why it may not hold: `weak_statistics`: the HP-GP-TS subspace values rise monotonically, 88.3 → 88.8 → 89.5 → 90.8 (+2.5, about 2.8 single s.e.s), while Oracle GP-TS goes 86.0 → 84.8, so the gap to the oracle widens from 2.3 to 6.0. "Does not increase" reads this rise as noise. `selective_reporting`: the lengthscale family adds near-duplicate priors (`create_lengthscale_specs.py:13`), and the subspace design stops at |P|=16 (L1) | test idea: HP-GP-TS and Oracle GP-TS at the two ends, |P|=5 and |P|=16, on N new seeds (1001–1000+N, the same seed numbers at both |P|), flags as in L2, on one Lor node. Two quantities: (1) the difference of mean HP-GP-TS total regret, |P|=16 minus |P|=5, with its s.e.; (2) the per-seed paired gap HP-GP-TS − Oracle GP-TS at each |P| (same seed and |P| ⇒ same p*, arms and f) and its change from 5 to 16. L2's seeds 1–S at |P| ∈ {5, 8, 12, 16} are available for a pooled slope if `L3_rule.md` says so. The endpoints carry most of the information for a linear trend, and |P|=8 and 12 would cost 20/21 more per seed | scale: N = 1000 seeds per endpoint (set by the step rule under "Allowed", between 300 and 1000); |P| 8 and 12 come from L2 only | code: pinned | est. time: per seed (HP-GP-TS at 5 and 16, Oracle at 5 and 16) ≈ (5 + 16) x 10 s + 2 x 10 s ≈ 230 s of one core; 1000 seeds ≈ 64 process-h, which is ~1.0 h of wave at 64 processes at once, or ~2 h at 32. The Lor instance is `--hours 1.5`: ~0.25 h start and setup, ~0.1 h smoke, ~0.9 h wave, ~0.25 h copy-back and margin. With a ~0.9 h wave, N ≈ 400 at 32 processes, ≈ 800 at 64 and 1000 (the cap) at 128
      can show: at N = 1000, whether HP-GP-TS's regret at |P|=16 exceeds that at |P|=5 by about the paper's 2.5 points (difference s.e. ≈ 20·√(2/1000) ≈ 0.9, so the paper's own rise would sit near 2.8 s.e.); whether the paired gap to the oracle grows (its s.e. is likely much smaller than 0.9, sized by L2's paired SD); both on the paper's own setup and code.
      cannot show: a rise smaller than about 2 s.e. (≈ 1.8 points at N = 1000, ≈ 2.5 at N = 500); anything beyond |P|=16, or for the lengthscale family, or at T = 1500; the paper's GPU per-seed values; whether the 0.9 s.e.s in Table 5 came from exactly 500 seeds (*inferred* from "500 seeds on each setup").
      # best match: the paper's full scaling grid, |P| ∈ {5, 8, 12, 16} x 500 seeds x all eight algorithms (Table 5), ≈ 167 GPU-h (L1) ≈ $100–340 on Lor. The extra power over this test would come from more seeds at the endpoints, not from the grid. A cheaper upgrade is N = 2000 at the endpoints: ~2 node-h ≈ $32 more, `--hours 2.5` in the Compute line, money cap $45 and the batch cap raised by the human.
- [ ] C2: same claim as above | why it may not hold: `unequal_tuning`: PE-GP-UCB uses the untuned theory-style √β_t (≈ 4.6 → 6.8, `PriorEliminationGP.py:46-50`), and the paper's oracle argument does not cover Lengthscale (L1) | test idea: PE-GP-UCB with √β_t x 0.5 and x 0.25 (changed copy in `work/`) vs PE-GP-TS and HP-GP-TS on Lengthscale |P|=8 and Kernel | left out: not the batch's claim; needs L2 of C2 first.
      # best match: 500 seeds x 2 settings x (3 PE-GP-UCB variants + PE-GP-TS + HP-GP-TS) ≈ 30 core-h ≈ 1 node-h on Lor ≈ $16–24, after L2 of C2.
- [ ] C3: paired re-analysis of the "within 1 s.e." ties (L1: PeMS and the T = 1500 lengthscale tie pass only under the overlapping-intervals rule, `plot/utils.py:159-190`) | left out: needs C3's L2 runs (see above).
      # best match: comes free from C3's L2 logs (per-seed paired differences), once C3 is selected.
- [ ] C5: interval on the 63.2% vs 62.9% accuracy | left out: needs C5's L2 runs.
      # best match: comes free from C5's L2 logs (per-seed accuracy, paired by seed).

## Code
- pinned: cea169f1dc19b1ba4a06bfd736d5543a3506c606 (2026-11-06)   paper-era: none available (the only public commit is the squashed "Initial public release (private commit 61e7c38)"; no earlier commit, branch or tag; L1 "Code version")   paper date: 2025-02-03 (v1; current v4 2026-06-08)
- later commits that change a selected claim's code: none readable. The release postdates every arXiv version, and its lock file postdates v1–v3 (`uv.lock:88-90`), so `code: both` is impossible. What is lost: if L2 misses Table 5, the cause cannot be split between a code change, package versions and seed or architecture noise (L1 `code_version`).

## Compute
- target: lor          # unattended options: local | ssh <host> | lor (colab, runpod, aws, azure, gcp: interactive only). L2 runs on this Mac (free); only L3 starts a Lor instance. All-free alternative: target local, L3 on this Mac with N = 1000 ≈ 64 core-h / 6 workers ≈ 11 h, wall clock 12 h, money cap $0.
- machine: this Mac (Darwin arm64, 8 cores, 16 GB shared memory, 135 GB free disk) runs L2 on its CPU with 6 workers and drives L3. For L3: one Lor 8x H100 80GB node, preemptible, the asia-south-1 cluster of the 2026-12-15 tests (the agent reads the name from `lor compute clusters --table`). `compute/lor-guard.sh papers/2502.01226 create --cluster <name> --tier preemptible --hours 1.5 --name apsgp-l3 --resources '{"workers":1,"accelerator":{"kind":"COMPUTE_ACCELERATOR_KIND_GPU","model":"H100","countPerWorker":8}}' --spec '<image ghcr.io/skhabiri/paper-audit:v1.0 by digest, command ["sleep","infinity"]>' --pod-config papers/2502.01226/lor_pod.json`, with no extra egress (PyPI and GitHub are open). JSON shapes as in `papers/2605.04230/work/run_l3.sh` and its L3 logs.
- GPU: L2 none (CPU; the code never uses MPS, `DiscretePriorGPBandit.py:136-139`). L3 Lor H100 node, CPU path by default (`CUDA_VISIBLE_DEVICES=` so `torch.cuda.is_available()` is false), GPU path only if the smoke shows it faster (see "Allowed")   # best match: the paper's GPUs, "a mix of GPUs (Nvidia A100, A40, T4 and V100)" (App. E). Running the L3 wave on the node's GPUs (CUDA path) is the closest unattended option at the same $2.00/GPU-h preemptible ($16/node-h). Per-seed values cannot match on any device (`README.md:53`).
- money cap (compute): $30      # lor: L2 $0 (this Mac) + L3 1 node x 8 GPUs x $2.00/GPU-h preemptible x 1.5 h = $24 worst case (the guard's arithmetic; price from the 2026-12-15 smoke test, $1.06 for 0.53 GPU-h, `compute/lor.md`; the guard reads the live one) + $6 margin for one failed attempt stopped within ~20 min. This equals the batch's cap (`batches/lor-c4/money_cap.txt`), which binds too. Expected spend ≈ $20–24.
- agent cap (tokens): $0        # $0 = free: Claude plan only, no API billing; $<n> allows API spending up to n per level run
- wall clock: 4 h               # per level run; options: 1 | 4 | 8 | 12. L2 ≈ 3.2 h on this Mac at 120 seeds; L3 ≈ 2 h (bundle, 1.5 h instance, analysis). best match: 12 h for L2 at the paper's 500 seeds on this Mac (≈ 10 h), or 4 h on Lor (see the C4 L2 best match).

## Known blockers
- **CPU request** (added by the human, 2026-12-15): Lor gives a run 4 CPUs and 16 GB per GPU unless the pod asks
  for more, so without it the container may get 32 of the node's 208 cores. `papers/2502.01226/lor_pod.json` asks
  for 192 CPUs and 512 GiB (requests and limits) on the task container (`ray-node`). Untested on Lor. If Lor refuses
  the instance because of it (an error naming the pod config, CPU or memory), start it once more without
  `--pod-config` and let the L3 smoke and step rule size N to the cores it gets. In the smoke, record `nproc`,
  `/sys/fs/cgroup/cpu.max` and `/sys/fs/cgroup/memory.max`, and say in L3 whether the request took effect.
- **Lor guard refuses** (exit 3: the live price makes 1 node x 1.5 h more than $30 minus spend so far, or the Lor credit is below the worst case; the Lor compute balance was $68.03 on 2026-12-15, `lor billing get`). The agent writes `BLOCKED.md` with L2's results and stops. It does not shorten `--hours` below 1.5 to fit, except for the replacement instance allowed below.
- **`lor` not signed in** on the Mac, or `lor compute clusters --table` lists no H100 cluster: block. The human runs `lor login` or picks a cluster.
- **Image digest unreadable** (`docker buildx imagetools inspect`, `crane digest` or the GHCR API): use the tag `:v1.0` and record the digest the instance reports.
- **uv sync on the node.** The lock pins torch 2.12.0 and, on Linux, `jax[cuda13]` (`pyproject.toml:13`). If the node's driver is too old for those CUDA wheels, torch falls back to CPU, which is the default path anyway. If `uv sync` itself fails on the jax CUDA extra, see "Allowed".
- **uv sync on this Mac**: Python 3.11 (`.python-version`); uv fetches it if missing. If torch 2.12.0 or jax 0.9.2 has no macOS arm64 wheel, block L2. Do not change the pinned versions locally.
- **Mac sleep or other load**: run the L2 wave under `caffeinate -dims`. Times come from the logs' own timestamps.
- **Memory**: 6 local workers x ~1 GB (*inferred*) is far below 80% of 16 GB. The quick run measures peak RSS (`/usr/bin/time -l`, "maximum resident set size"), and the worker count follows the rule under "Allowed". On the node, read `/sys/fs/cgroup/memory.max` and keep K x peak RSS ≤ 80% of it.
- **Per-run time much above plan** (c > 40 ms): the step rules lower the seeds to their floors. Below the floors the agent blocks (L2) or stops the instance and blocks (L3).
- **Preemption** (L3): `run.sh` skips runs whose log has 500 data rows and `Done`. The agent copies finished logs back to `papers/2502.01226/results/l3/` about every 15 min, so a preemption loses at most the runs in progress.
- Data and credentials: none needed (synthetic setup only; no gated data, no token).

## Allowed without asking
- Write `work/run_one.sh`, `work/run.sh [quick|full]`, a log parser and a results table in `work/`, using the authors' code from `git -C papers/2502.01226/code archive cea169f | tar -x -C papers/2502.01226/work/code_cea169f/`. Logs go to `experiment_output/subspace-ol-16-4-3-<P>/` inside that copy, which is L1's fix 1 applied by the wrapper and noted. L3 uses a separate root (`experiment_output_l3/`).
- Set `OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 TQDM_DISABLE=1` for every run. These change thread counts and progress bars, not the algorithm.
- **L2 quick**, on this Mac, alone: HP-GP-TS and Oracle GP-TS at |P|=16, seed 1, full T=500, each under `/usr/bin/time -l`. Record wall time, peak RSS and c = HP time / (16 x 500). Check that both logs have 500 data rows, the same `TruePriorIndex` and the flags above in their first line.
- **L2 workers** = min(6, floor(9 GB / peak RSS)). 9 GB is 80% of 16 GB, minus ~3.8 GB for macOS and the agent.
- **L2 step rule:** with t_seed = 45 x 500 x c (all four |P|, both algorithms) and H = hours left on the wall clock − 0.6 h, take S = the largest multiple of 10 ≤ 200 with S x t_seed / workers ≤ H (≈ 120 at the planned c). If S < 60, run only |P| = 5 and 16 at the largest S ≥ 60 that fits (noted as reduced). Otherwise block. Run seed-major (seed 1 at every |P|, then seed 2, …), so a cut-off leaves equal seeds per |P|.
- **L3 smoke**, on the node, CPU path: (a) HP-GP-TS at |P|=16, seed 1001, full T, alone, timed (c_node). (b) K copies at once of HP-GP-TS |P|=16 with `--horizon 100` for K ∈ {32, 64, 128}; pick the K with the most runs finished per minute that keeps K x peak RSS ≤ 80% of `memory.max`. (c) The same as (a) on the CUDA path with K = 4 per GPU. Use the CUDA path for the whole wave only if it finishes more seeds per hour than the CPU path at its best K. Record both. All L3 runs use one path, so HP and Oracle of a seed are paired.
- **L3 step rule:** with t_seed = (21 x 500 x c_node + 2 x 500 x c_node) and W = hours left on the instance − 0.25 h, take N = min(1000, floor(0.9 x K x W / t_seed)), rounded down to a multiple of 50. If N ≥ 300, run seeds 1001–1000+N, seed-major. If N < 300, stop the instance and block. A run with N < 500 is reported as weak (difference s.e. ≥ 1.3).
- If `uv sync` on the node fails on `jax[cuda13]`: drop that line from the work copy's `pyproject.toml`, re-lock and note it. jax is not used by HP-GP-TS or Oracle GP-TS (*inferred*: neither imports it; `HyperPrior.py:1-15`, `PriorEliminationGP.py:1-14`).
- Fix the spelling of fields in `--resources`/`--spec` to what `lor compute instance create --help` shows, without changing the GPU model or count.
- After a preemption or instance failure, start one replacement with `--hours` between 0.75 and 1.5, if the guard accepts it within the cap. Keep the finished seeds and apply the L3 step rule to the time left. If the guard refuses, analyse what finished if N ≥ 300 per endpoint; otherwise block.
- Retry once a run that died without a Python error (exit 137, `Killed`); record it.

## Not allowed
- Editing this brief, L3_rule.md or anything outside papers/2502.01226/; paid compute beyond the money cap, or started other than through `compute/lor-guard.sh`; tuning the authors' method until it matches.
- Editing `code/`; changing any flag listed above (σ, arms, dims, horizon, δ, spec, priors); running algorithms or setups other than HP-GP-TS and Oracle GP-TS on the subspace specs; running L2 on Lor or L3 at more than 1000 seeds; dropping or re-drawing finished seeds; mixing CPU-path and CUDA-path runs within a level; leaving the instance running after the copy-back (`lor compute instance stop`, then record the cost with `lor compute usage`).
