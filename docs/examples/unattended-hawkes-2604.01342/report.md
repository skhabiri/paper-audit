# Audit report: Massively Parallel Exact Inference for Hawkes Processes

**Paper:** Ahmer Raza, Hudson Smith (Clemson University), NeurIPS 2026 template (camera-ready style), arXiv 2604.01342 · **Code:** https://github.com/ahmrr/HawkesTorch at commit 52b7bbf1843d65ff2328bf4c803cc5834c60c8b3 · **Audited:** 2026-12-15
**Deepest level reached:** L3 test

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: Scan is "by far the most performance efficient", orders of magnitude faster than the alternatives | **inconclusive** (CPU only; cannot show any GPU speedup) | Baseline is the authors' own Python loop and does not run as shipped (`_hawkes_reference.py:8`, `:308-316`). On this CPU the scan was 16-22x faster than that loop at N=2^16 but about 6-7x slower than a compiled loop. The rule's repeat-spread guard fired at one N, so no verdict. | L3 |
| C2: Likelihood is exact "without any additional assumptions or approximations", and in practice (errors < 1e-5 intensity, < 1e-4 gradients) | **holds** for exactness (cannot show worst-case bounds, N above 10^6, or GPU); the paper's numeric error thresholds were **not reproduced** at L2 | Reference in the paper's check uses a different gamma-gradient form (`_hawkes_reference.py:541-556`); float32 running sum of the log-likelihood (`_hawkes_nll.py:79`). | L3 |
| C3: Epoch time doubles per doubling of N; constant memory under batching | **holds** on this CPU, one seed, batched region 2^17..2^20 only (cannot show A100 numbers, N above 2^20, or M=2000) | One seed; the 246.67 s and 47.31 GiB figures are A100-specific; memory has a small O(N) residual (`_hawkes_nll.py:86-93`). | L3 |
| C4: About 10x faster per epoch than Lazy MHP on MemeTracker | **not tested** | Baseline numbers come from another paper on unknown hardware ("not a controlled hardware comparison"); no data loader or script in the repo. | L0 |

The paper presents a parallel prefix-scan method for the exact Hawkes likelihood and claims large speedups, exactness and scaling. No experiment scripts are in the released code, so every driver was written new, on an 8-core CPU with no GPU. Exactness and the scaling shape held on CPU. The speedup claim could not be judged, and the paper's own error thresholds were not matched in L2. The L2/L3 scale and design were approved on the user's brief, not reviewed in detail: the paper's GPU timing claims are largely untested, so trust the C2 and C3 verdicts only as CPU results.

**How the run was approved.** L2/L3 ran unattended. The brief was approved by the user on 2026-12-15T03:44:49Z. The L3 rule was approved automatically on 2026-12-15T03:48:41Z after the author settled it with the agents that raised points on it (the reviewer for the draft, draft round 2; the data checker for amendments after L2), not by a person. The rule was drafted before L2 ran, before any result was seen. No verdict is **does not hold**. One advisory review point is open (R2.1, see C3). No points were ruled over the author's objection (the author countered R1.1 and R1.7 and the reviewer conceded both).

## 2. Claims
### C1: "By far the most performance efficient"
- **Claim:** "the full implementation using the prefix scan is, by far, the most performance efficient, being orders of magnitude faster than the alternative implementations and scalable to arbitrary $N$ due to the constant memory usage." (Sec. 4.2, Fig. `performance_comparison`)
- **Compared against:** Paper: authors' own naive O(N²), sequential recurrence (GPU and CPU) and autograd-scan baselines, synthetic hub-and-spoke data, A100 and Xeon 8580. Here: scan vs (b) the repaired Python sequential loop and (c) a compiled sequential loop, 8-core CPU, N = 2^10..2^16, M=125, 3 repeats.
- **Concerns:**
  - `weak_baseline`: partly confirmed. The sequential baseline is a Python loop of small torch ops (`_hawkes_reference.py:464-483`, `:521-570`). A compiled loop was about 6-7x faster than the CPU scan (L3, `VERDICT.txt`).
  - Baselines not runnable as shipped: confirmed (`_hawkes_reference.py:8`, `:308-316`). The loop timed here is a repaired copy, not the authors' baseline.
  - `unstated_cost`: both methods do O(N) work; the scan does three scans per epoch (`hawkes_base.py:517`, `_hawkes_nll.py:236`, `:189`). Confirmed in code.
  - `weak_statistics` (no repeats in the paper): confirmed in L0 and L1; here the scan at N=4096 had a repeat spread of 2.82.
  - Naive and autograd-scan baselines and GPU: open, not tested.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | R_b = Python loop / scan, N=2^10, 2^12, 2^14, 2^16 (epochs 2-4) | orders of magnitude (GPU, figure only) | 6.5, 13.6, 18.2, 21.8 | `results/20261215T042052Z_full/VERDICT.txt`, `c1/t_*.json` |
  | R_b repeat pairs at 2^16 | – | 21.8, 21.1, 20.7 | same |
  | R_c = compiled loop / scan (epochs 2-4) | – | 0.14, 0.16, 0.14, 0.16 (loop ~6-7x faster) | same |
  | Scan repeat spread at N=4096 | – | 2.82 (one slow repeat) | same |
- **Verdict:** **inconclusive**. Rule 1 (repeat spread above 1.5) fired, so no verdict was applied as written; the rule was not reinterpreted. Cannot show any GPU speedup (brief). Observation, not a verdict: R_b at 2^16 is about 21, under the 100 line, so the CPU numbers do not support "orders of magnitude" on this CPU.
- **Where it holds:** Not shown. The ratio against the Python loop grows with N (6.5 to 21.8) but stays far below 100.

### C2: Exactness of the likelihood
- **Claim:** "it computes the exact likelihood without any additional assumptions or approximations" (Abstract); "across all sequence lengths, the maximum relative error compared to the sequential implementation is less than $10^{-5}$ for the intensity and less than $10^{-4}$ for the gradients. This indicates that our implementation is also exact in practice" (Sec. 4.4, App. D Table `correctness_a`)
- **Compared against:** Paper: authors' sequential recurrence, float32, M=10, K=3, 5 seeds, N = 10^2..10^6. Here (L3): float32 scan (B) and float32 repaired sequential recurrence (C), each against an independent float64 loop; float64 scan (A) as an exactness check. N = 10^2..10^5 with 5 seeds, N=10^6 with 1 seed. Own simulator.
- **Concerns:**
  - `numerics` (float32 running sum, `_hawkes_nll.py:33,79`): confirmed as a source of error, but the scan was never worse than the sequential float32 error in a decisive way (L3).
  - The paper's reference uses a different gamma-gradient form, absolute event times (`_hawkes_reference.py:541-556`) vs the scan's gap-based form (`_hawkes_nll.py:67-70`): confirmed. Against float64 truth, the sequential gamma gradient was the less accurate one (3.8e-3 … 1.1e-3 vs scan 3.9e-5 … 7.0e-7, L3).
  - The paper's thresholds were not reproduced: float32 scan gradient errors exceed 1e-4 in 30 of 80 units (mostly near-zero gradient entries; metric uses a 1e-12 floor). Reported only, not part of the verdict.
  - Shared code: in my harness the integral term is the repo's code for both scan and the sequential copy, so mu and alpha gradient and `nll` comparisons mostly test the log-sum part (data check D1.2).
  - Reference is a repaired copy, not the authors' baseline (`work/CHANGES.md`).
  - Whether the pinned commit's "gamma grad fix" postdates the paper's runs: open.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Reference check (float64 loop vs naive float64, N=1e2, 1e3) | – | ok (≤1e-9) | `results/20261215T042052Z_full/VERDICT.txt`, `c2/errors.csv` |
  | (A) scan float64 vs float64 truth, worst over N≤1e5 | exact | 4.8e-10 (no entry >1e-7) | same |
  | (B) scan float32, intensity, N=1e2..1e5 | <1e-5 | 2.3e-7, 2.9e-7, 3.4e-7, 4.3e-7 | same |
  | (C) sequential float32, intensity | – | 2.7e-7, 3.8e-7, 3.7e-7, 4.7e-7 | same |
  | (B) scan float32, gamma grad | <1e-4 | 3.9e-5, 1.4e-6, 3.3e-7, 7.0e-7 | same |
  | (C) sequential float32, gamma grad | – | 3.8e-3, 6.1e-4, 5.2e-4, 1.1e-3 | same |
  | (B)/(C) mu grad, alpha grad at N=1e5 | <1e-4 | 1.4e-3 / 1.4e-3; 0.105 / 0.105 (near-zero entries) | same |
  | Units over paper thresholds (80) | – | B 30/80, C 43/80 | same |
  | Rounding cells failing / mixed (of 20) | – | 0 / 0 (largest ratio 1.16) | same |
  | N=1e6, 1 seed, nll (scan / sequential) | 4.5e-3 (paper log-lik.) | 3.1e-8 / 1.1e-6 | same |
- **Verdict:** **holds**, moderate. Float64 scan matches the float64 reference to 4.8e-10 and no cell shows the float32 scan worse than the sequential one; 0 of 20 cells are near the line. Limits: one simulator, M=10, 5 seeds, partly shared code. Cannot show worst-case bounds, behaviour above N=10^6, or GPU atomic-add behaviour (brief). The verdict is about exactness, not about the paper's numeric thresholds, which L2 did not reproduce (see section 4). The L2 note that the gamma gap "comes mainly from the reference" (L2, an observation) is supported by L3.
- **Where it holds:** Float64 scan is exact to rounding for N=10^2..10^5. Float32 scan is at least as accurate as the sequential recurrence (far better for the gamma gradient). N=10^6 (1 seed) agrees.

### C3: Linear time scaling and constant memory under batching
- **Claim:** "each doubling of $N$ causes a consistent doubling in the average epoch time, which peaks at $246.67$ seconds" and "the memory usage peaks at 47.31 GiB"; "scalable to arbitrary $N$ due to the constant memory usage" (Sec. 4.1-4.2, Fig. `performance_scaling`)
- **Compared against:** Paper: ideal O(N/P) lines, A100, N up to 2^26, M up to 2000, batch 2^19. Here: 8-core CPU, hub-and-spoke data from my own simulator (checked against the library's `simulate`: ratios 0.96 / 1.01 / 1.00), M=125, batch 2^16, N = 2^17..2^20, 1 seed, 2 timed epochs.
- **Concerns:**
  - `hardware_dependence`: confirmed; the absolute figures are A100-specific and were not tested.
  - O(N) memory residual (about 16 bytes per event, `_hawkes_nll.py:86-93`): confirmed in code, not visible in the data up to 2^20 (RSS grows 35 MB over 8x N).
  - `weak_statistics`: one seed, four points. Confirmed.
  - Outside the batched region time and memory grow faster than linear (see table): confirmed, matches the paper's own "grow linearly before batching" note only roughly.
  - Open advisory R2.1: the rule's cap case for N=2^19 relies on an inferred monotonicity of peak RSS. It did not come into play (no point hit the cap).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Epoch time N=2^17, 2^18, 2^19, 2^20 (s) | doubling per doubling | 0.951, 1.743, 3.454, 6.784 | `results/20261215T042052Z_full/c3/M125_N*.json`, `VERDICT.txt` |
  | Ratios r1, r2, r3; log-log slope | ~2 | 1.832, 1.982, 1.964; slope 0.949 | `VERDICT.txt` |
  | Max RSS 2^17 / 2^20 (GB); rho | constant | 1.299 / 1.334; rho = 1.027 (rho_net 1.041) | same |
  | Unbatched N=2^15, 2^16 ratios (reported only) | – | 2.20, 2.26 (RSS 0.99, 1.31 GB) | same |
  | M=500, N=2^14..2^16 (reported only) | – | 0.34, 1.00, 4.42 s; RSS 1.29, 1.80, 2.66 GB | same |
- **Verdict:** **holds** for time and memory, weak: one seed, four points, CPU only, 2^17..2^20 only (margins are comfortable: ratios 1.83-1.98 vs limits 1.6-2.4; rho 1.03 vs 1.25). Cannot show the A100 numbers, N beyond 2^20 ("arbitrary N") or M=2000 (brief). Open point R2.1 (advisory) as above.
- **Where it holds:** Batched region 2^17..2^20 at M=125 on this CPU.

### C4: About 10x faster per epoch than Lazy MHP (MemeTracker)
- **Claim:** "Across the four shared subsets, our per-epoch runtimes are approximately an order of magnitude lower than the reported Lazy MHP timings." (Sec. 4.5, Table `memetracker_results`)
- **Compared against:** Paper: timings copied from another paper, hardware unknown; caption says "This is not a controlled hardware comparison".
- **Concerns:** `weak_baseline` / `unequal_tuning`, `hardware_dependence`, different (low-rank) model, only four of ten subsets with a baseline (all L0). No loader or subset code in the repo (L1). Not run.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | – | – | not run | – |
- **Verdict:** **not tested**. Left out in the brief (needs the data, the baseline code and a GPU).
- **Where it holds:** not tested

## 3. Paper vs code
Locations are `file:line` at the pinned commit (L1_code.md). The repo has no experiment scripts, so most paper settings cannot be checked.

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| All | Learning rate | 0.1 "unless otherwise specified" | default 0.01 (`config.py:26`) | Default differs; L2 and L3 passed 0.1 explicitly |
| All | Penalty | λ1=0.01, h=0.05 | default none (`hawkes_base.py:27-28`); alpha only when set | Plausible, no script |
| All | Optimizer, precision, scan, loss | Adam, float32, Blelloch, NLL per event | `hawkes_base.py:245`, `:144-148`, `config.py:59`, `hawkes_base.py:383` | Yes |
| C1, C2 | Baselines (naive, sequential, autograd scan) | used for comparisons | not runnable: `_hawkes_reference.py:8` (missing module), `:308-316` (wrong argument count), missing methods | No: repaired copy in `work/` |
| C1 | Sequential baseline | recurrence, no parallelisation | Python loop of small torch ops (`_hawkes_reference.py:464-483`, `:521-570`) | Matches description; weak baseline |
| C2 | Gamma gradient of reference | "same recurrence" (L0 inference) | reference uses absolute event times (`_hawkes_reference.py:541-556`); scan uses gaps (`_hawkes_nll.py:67-70`) | Differs |
| C2 | Seeds | 5 random seeds | no seed set unless `deterministic_sim` (`hawkes_base.py:72-75`) | Seeds unrecoverable |
| C3 | Constant memory under batching | constant | O(N·K) saved tensors (`_hawkes_nll.py:86-93`) | Partly: small O(N) residual |
| C3 | Batch 2^19 once batching starts | `main.tex:426` | opt-in, `batch_size = min(batch_size or N, N)` (`hawkes_base.py:353`) | Chosen by a script not released |
| C1, C3 | Hub-and-spoke synthetic data | `main.tex:419` | no generator; library `simulate` has a 1.01 acceptance slack (`hawkes_base.py:188-193`) | No script; minor |
| C4 | MemeTracker pipeline | K=1, subsets, OOM halving | none in repo | No script |
| C2, C3 | Pinned commit vs paper's runs | – | head commits include "gamma grad fix" (`858dc43`) | Open: date not checked |

## 4. Reproduction
L2 covered C2 only. Numbers are from `results/20261215T035317Z_c2_full/summary.md`. Setup: CPU, repo scan float32 vs the repaired sequential recurrence (`work/seq_ref.py`), max relative error over indices, epochs and seeds, own simulator and gradient parametrisation (the paper does not state them). N=1e6 is 1 seed and one epoch only, so it is not comparable to the paper's maximum.

| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| Intensity error < 1e-5, all N | scan32 vs seq32, N=1e2..1e6 | < 1e-5 | 3.2e-7 … 4.7e-7 | summary.md | Yes |
| Gradient error < 1e-4, all N | same | < 1e-4 | mu 2.6e-4…3e-7, alpha 5.8e-4…2.1e-3 (N≤1e5), gamma 3.8e-3…1.5e-3 | summary.md | No (10-100x over) |
| Intensity, N=1e2 / 1e3 / 1e4 / 1e5 / 1e6 | | 2.34e-7 / 2.45e-7 / 3.21e-7 / 3.86e-7 / 4.39e-7 | 3.26e-7 / 3.21e-7 / 4.38e-7 / 4.65e-7 / 3.65e-7 (1e6: 1 seed, 1 epoch) | summary.md | Yes |
| Log-lik., N=1e2 | | 3.58e-7 | 4.46e-7 | summary.md | Yes |
| Log-lik., N=1e3 / 1e4 / 1e5 / 1e6 | | 6.15e-6 / 7.92e-5 / 6.48e-4 / 4.50e-3 | 1.27e-6 / 3.85e-6 / 1.14e-5 / 6.33e-6 (1e6: 1 seed, 1 epoch) | summary.md | No (5x to 700x lower) |
| mu grad, N=1e2 / 1e3 / 1e4 / 1e5 / 1e6 | | 2.45e-7 / 3.28e-7 / 1.01e-6 / 3.38e-6 / 9.91e-6 | 2.62e-4 / 1.16e-4 / 2.87e-5 / 1.81e-5 / 3.03e-7 | summary.md | No at 1e2-1e5 |
| alpha grad, N=1e2 / 1e3 / 1e4 / 1e5 / 1e6 | | 5.10e-6 / 8.95e-7 / 2.59e-6 / 8.75e-6 / 6.68e-5 | 5.77e-4 / 1.43e-3 / 1.65e-3 / 2.09e-3 / 4.14e-7 | summary.md | No at 1e2-1e5 |
| gamma grad, N=1e2 / 1e3 / 1e4 / 1e5 / 1e6 | | 2.74e-6 / 5.77e-6 / 4.09e-6 / 1.14e-5 / 3.83e-5 | 3.83e-3 / 6.03e-4 / 5.18e-4 / 1.14e-3 / 1.50e-3 | summary.md | No |
| Log-lik. error grows ~10x per decade | N=1e2..1e5 | ~10x | about 3x per decade | summary.md | No |
| Scan vs naive, N=1e2 / 1e3 | scan32 vs own O(N²) naive, 5 seeds | intensity 2.45e-7 / 2.61e-7; gamma grad 1.58e-5 / 1.21e-4 | intensity 2.84e-7 / 3.18e-7; gamma grad 3.72e-4 / 1.37e-5 | summary.md | Intensity yes; gradients differ |

Strength: intensity reproduced (about 25x margin); gradient and log-likelihood tables not reproduced. Possible causes are my simulator, initialisation and gradient parametrisation, and near-zero gradient entries driving the relative error; none is shown. The L2 observation that the gap to the sequential reference comes mainly from the reference is tested in L3 (C2 above). The data check found no wrong L2 statements, only line-number slips (`data_check.md`, D1.5).

## 5. Not tested
- C4 (Lazy MHP comparison, MemeTracker): needs the data, the baseline code and a GPU.
- C1 on GPU, and against the naive and autograd-scan baselines; the A100 speedup remains unjudged.
- C3 absolute numbers (246.67 s, 47.31 GiB), N above 2^20, M=2000; "arbitrary N".
- C2: worst-case error bounds, N above 10^6, GPU rounding; the paper's own thresholds at N=10^6 with 5 seeds and the naive comparison at N=10^4.
- Parameter recovery study (side result) and the real-data fits.

## 6. How to rerun
- Audit: `./audit.sh 2604.01342 --level <level>`
- Test: `bash papers/2604.01342/work/run_l3.sh quick` (L2: `bash papers/2604.01342/work/run.sh quick`)
- Environment: uv project in `papers/2604.01342/work/` (lock `work/uv.lock`, sha256 `7f06c82ae9abef26…`; Python 3.14.10, torch 2.15.0, numpy 2.5.5, numba 0.68.1). Hardware: CPU only, Linux aarch64 container, 8 cores, 7.7 GB RAM, no GPU.

## 7. Provenance
- Paper: arXiv 2604.01342 (version not recorded), fetched 2026-12-15T03:39Z; LaTeX source in `paper/src/main.tex`.
- Code: https://github.com/ahmrr/HawkesTorch, commit 52b7bbf1843d65ff2328bf4c803cc5834c60c8b3
- Logs: `papers/2604.01342/logs/`
