# Audit report: Massively Parallel Exact Inference for Hawkes Processes

**Paper:** Ahmer Raza, Hudson Smith (Clemson University), NeurIPS 2026 template, arXiv 2604.01342 · **Code:** https://github.com/ahmrr/HawkesTorch at commit 52b7bbf1843d65ff2328bf4c803cc5834c60c8b3 · **Audited:** 2026-12-15
**Deepest level reached:** L3 test

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: Scan gives the exact likelihood and gradients (errors < 1e-5 intensity, < 1e-4 gradients) | **does not hold** on my generated data, CPU, float32 against the authors' float32 sequential loop (rule reviewed by an agent, not a person: check the rule before citing). Cannot show: a worst-case error bound, or behaviour at N > 1e6. | `numerics`: float32 with absolute-time differences. Reference shares the scan's float32 recurrence. `code_version`: γ-gradient rewritten after v1. Data generator is mine, not the authors' (not released). | L3 |
| C2: Scan is "orders of magnitude" faster than the alternatives | **does not hold** on CPU against a compiled (numba) sequential loop, pinned code (rule reviewed by an agent, not a person: check the rule before citing). Cannot show: the A100 comparison. This says nothing about GPU timing. | `weak_baseline`: the authors' baseline is an uncompiled Python loop. `hardware_dependence`: claim is for an A100. No timing repeats stated in the paper. | L3 |
| C3: Scales to thousands of nodes and tens of millions of events, peak memory 47.31 GiB, 246.67 s per epoch | not tested | `hardware_dependence` (A100 80GB). No driver script in the repo. Memory is O(N·K) in code, not constant (`_hawkes_nll.py:35-38`). The paper says the integral term is unbatched, but the code batches it (`:268-275`). | L1 |
| C4: About 10x faster than Lazy MHP on MemeTracker, first exact fit at about 3×10^7 events | not tested | `weak_baseline`: baseline numbers are copied from another paper, hardware and method. Only 4 of 10 subsets compared. No data loader or subsets in the repo. The `crime_data_results` "All" row shows Log-Lik. 1.012 equal to Epoch Time 1.012 s (possible copy error, *inferred*). | L1 |

The paper says it computes the exact Hawkes likelihood with a parallel prefix scan, and that this is orders of magnitude faster than other implementations. On my CPU-only, reduced-scale tests with my own generated data, the accuracy limits were exceeded: the alpha and gamma gradients differ from the authors' own sequential loop by 1e-4 up to about 1, in float32. The scan was also 3x to 5.5x slower than a compiled sequential loop. The GPU speed and scale claims (C3, C4) were never run. The agent did not have a GPU, and the repo has no experiment scripts. The scope and scale of L2/L3 were chosen by the agent and not reviewed by a person.

**How the run was approved:** L2/L3 ran unattended. The brief was approved by the user on 2026-12-15T09:31:13Z. The L3 rule was approved automatically on 2026-12-15T10:25:22Z, after the author settled it with the agents that raised points on it (the reviewer for the draft, draft round 2; the data checker for amendments after L2), not by a person. The L3 rule was drafted before L2 ran, before any result was seen. No review point was left unresolved (`rule_review.md`: ACCEPT; `data_check.md`: OK). No point was ruled over the author's objection: the author accepted every data-check point (`rule_response.md`).

## 2. Claims
### C1: Scan gives the exact likelihood and gradients
- **Claim:** "it computes the exact likelihood without any additional assumptions or approximations" (Abstract). Main text: maximum relative error vs sequential "less than $10^{-5}$ for the intensity and less than $10^{-4}$ for the gradients" (Results, "Confirming Exactness"; Table `correctness_a`).
- **Compared against:** the authors' float32 sequential recurrence (a Python per-event loop) and a naive O(N²) sum. M=10, K=3. My tests also add a float64 reference.
- **Concerns:**
  - `numerics`: **confirmed** at the gradient level. Scan and sequential loop disagree by more than 1e-4 on the alpha or gamma gradient in many cells (L3 C1). Many of the large errors sit on small gradient entries (at N=1e5 the worst alpha entry is 3.2e-5 against a largest entry of 1.1e-2, L2). At N=1e6 the gamma disagreement is 0.32 to 0.94 of the largest gamma entry (L2). The gamma disagreement is not attributed to the scan or to the loop, since both use absolute times (Amendment 5).
  - Reference not independent (same float32 recurrence, `_hawkes_reference.py:464-470`): **confirmed** (L1).
  - Authors' sequential log-likelihood is wrong for non-symmetric alpha (`alpha[:, :, m]`, `_hawkes_reference.py:483`): **confirmed** (L2, `check_seq_nll`). The paper's log-likelihood column therefore cannot be compared with mine. The log-likelihood is not judged.
  - `code_version`: **confirmed**. The γ-gradient was rewritten in 858dc43, which is the same tree as the pinned commit. Verdicts on 8b34e6a and 52b7bbf agree, but the gamma errors differ (e.g. N=1e6: 1.35 vs 3.75).
  - Data generator is mine (the paper gives none for this study): **open**. Epoch-10 parameters only; the paper takes the maximum over all epochs.
  - No accuracy checked beyond N=1e6: **open**, and the naive reference at N=1e4 was not run (memory).
- **Evidence:** (max over seeds; paper's formula, no exclusion; limits 1e-5 intensity, 1e-4 gradients; scan vs float32 sequential)
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Intensity, N=1e2 to 1e6 | 2.34e-7 to 4.39e-7 | max 2.67e-7 (both commits) | `results/20261215T102927Z_full/VERDICT.txt` |
  | mu gradient, N=1e5 | 3.38e-6 | 2.71e-4 (8b34e6a), 3.30e-5 (52b7bbf) | same |
  | alpha gradient, N=1e2 / 1e3 / 1e4 / 1e5 / 1e6 | 5.10e-6 / 8.95e-7 / 2.59e-6 / 8.75e-6 / 6.68e-5 | 8b34e6a: 1.26e-3 / 1.84e-4 / 6.02e-5 / 1.20 / 0.552 | same |
  | gamma gradient, same N | 2.74e-6 / 5.77e-6 / 4.09e-6 / 1.14e-5 / 3.83e-5 | 8b34e6a: 7.45e-5 / 0.426 / 0.0585 / 0.324 / 1.35. 52b7bbf: 1.19e-4 / 15.1 / 0.0565 / 1.21 / 3.75 | same |
  | Gradient violations of the 1e-4 limit | n/a | 27 (8b34e6a), 26 (52b7bbf) of 76 checks each | same |
  | float64 seq vs float64 scan, scaled | not in paper | ≤ 3.2e-11 (limit 1e-9) | same |
  | Scan vs naive intensity, float32, N ≤ 1e3 | 2.45e-7, 2.61e-7 | 1.2e-7 to 2.4e-7 | same; L2 |
- **Verdict:** **does not hold** (rule reviewed by an agent, not a person: check the rule before citing). Strength: not weak for the decision. The largest errors are about 1e4 times the limit, far outside the factor-2 band. But the smallest violations (about 1.0x to 1.1x at N=1e2) are weak, and many large ones sit on small entries. It applies only to my generated sequences. Cannot show: a worst-case error bound, or behaviour at N > 1e6.
- **Where it holds:** the intensity bound (< 1e-5) holds in every cell (max 2.7e-7). The mu gradient is below 1e-4 in all cells except 8b34e6a at N=1e5. In float64, scan and sequential loop agree to 1e-9 or better, so the algebra matches the recurrence. Scan and naive intensity agree to float32 rounding at N ≤ 1e3.

### C2: Scan is "orders of magnitude" faster than the alternatives
- **Claim:** "the full implementation using the prefix scan is, by far, the most performance efficient, being orders of magnitude faster than the alternative implementations and scalable to arbitrary $N$ due to the constant memory usage." (Sec. 4.2, Fig. `ablation_performance_comparison`)
- **Compared against:** the authors' naive, Python sequential and scan-with-autograd variants (paper, A100 and 64-core Xeon). My test adds a compiled numba sequential loop on an 8-core CPU, with M=125, K=3, N=2^12 to 2^16.
- **Concerns:**
  - `weak_baseline`: **confirmed**. The authors' sequential baseline is a per-event Python loop (`_hawkes_reference.py:464-483`). A compiled loop beats the scan on this CPU (L3 C2).
  - `hardware_dependence`: **open**. The claim is for an A100, which I did not have. A CPU-only result carries no weight for the GPU claim.
  - `weak_statistics`: **open**. The paper states no repeats. My scan timings were noisy (spread up to 1.16 at 2^14, 0.44 at 2^12), so single ratios may be off by about 2x. This cannot change a result that is 300x from the threshold.
  - The rule was evaluated on the pinned code only; the paper-era code was run in L2 only.
- **Evidence:** (one evaluation = nll + gradients, median of 5, seconds, 52b7bbf)
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Scan vs numba 1 thread, ratio r = baseline/scan, N=2^12 / 2^13 / 2^14 / 2^16 | orders of magnitude (GPU) | 0.18 / 0.25 / 0.26 / 0.23 | `results/20261215T102927Z_full/c2/result.json`, `VERDICT.txt` |
  | Scan vs numba 8 threads, same N | same | 0.30 / 0.35 / 0.36 / 0.33 | same |
  | Scan vs Python sequential, N=2^12 / 2^14 | same | 20.5x / 26.6x | same |
  | Scan vs Python sequential, per epoch, N=2^16 (L2) | same | 23.8x | `results/c2_summary.txt` |
  | Scan vs naive, N=2^12 | same | 12x | same |
  | Autograd / manual scan, N=2^16 | not stated | 7x (L2: 7.6x) | same |
  | Scan time vs N, log-log slope | linear | 0.94 | same |
- **Verdict:** **does not hold** on CPU against a compiled sequential loop, pinned code (rule reviewed by an agent, not a person: check the rule before citing). Strength: not weak (nearest ratio 0.36 vs 100 needed). The compiled baseline is faster than the scan at every N (1 thread: 4x to 5.5x faster; 8 threads: about 3x). The test judges r ≥ 100 on CPU only; the GPU claim is not tested. Cannot show: the A100 comparison. This says nothing about GPU timing. The numba loop is one implementation, written by the agent.
- **Where it holds:** the scan is 20x to 27x faster than the authors' Python sequential loop at N=2^12 and 2^14, 12x faster than the naive code at 2^12, and 7x faster than scan with autograd at 2^16. Time grows roughly linearly in N. Blelloch is faster than Hillis-Steele at 2^14 and 2^16 (L2). The GPU result is untested.

### C3: Scales to thousands of nodes and tens of millions of events with constant memory
- **Claim:** "scaling to thousands of nodes and tens of millions of events, substantially beyond scales reported in prior work." (Abstract). "Once batching begins, the memory usage peaks at 47.31 GiB" and "peaks at $246.67$ seconds" (Sec. 4.1, Fig. `performance_scaling`).
- **Compared against:** no baseline; slope-1 reference lines.
- **Concerns:** `hardware_dependence`: open. `paper_code_mismatch`: confirmed, integral term is batched in code (`_hawkes_nll.py:268-275`) while the paper says unbatched (`main.tex:744`), and N-length buffers (`:35-38`) mean memory is not strictly constant in N. `selective_reporting`: open, single hub-and-spoke simulation. No driver script (L1).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | none | 47.31 GiB; 246.67 s | not run | n/a |
- **Verdict:** not tested.
- **Where it holds:** not tested.

### C4: About 10x faster than Lazy MHP, first exact fit at about 3×10^7 events
- **Claim:** "Across the four shared subsets, our per-epoch runtimes are approximately an order of magnitude lower than the reported Lazy MHP timings." (Sec. 4.5, Table `memetracker_results`)
- **Compared against:** Lazy MHP timings copied from Nickel & Le Bars (2021). The paper's caption says "This is not a controlled hardware comparison".
- **Concerns:** `weak_baseline` / `unequal_tuning`: open (different paper, hardware and method). `selective_reporting`: open (4 of 10 subsets, the smaller ones). The subsets and data loader are not in the repo (L1). `hawkes_low_rank.py` is not Lazy MHP. Table `crime_data_results` "All" row quirk: open.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Bail Out, Miami Heat, Amy Winehouse, Arab Spring | 0.06 vs 0.47 s; 0.21 vs 1.60; 0.34 vs 3.30; 0.46 vs 4.60 | not run | n/a |
- **Verdict:** not tested.
- **Where it holds:** not tested.

## 3. Paper vs code
| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C1 | Exactness | scan gives exact likelihood | log-sum term (`_hawkes_nll.py:12-95`) plus integral (`:251-282`); R states from `prefix_scan` (`hawkes_base.py:463-531`). Nll divided by N | Yes |
| C1 | Float32, absolute times | float32 (`main.tex:415`) | no dtype set in `src/`; dt are differences of absolute `ti` (`_hawkes_nll.py:118-126, 224`) | Yes |
| C1 | Sequential reference | sequential recurrence | Python loop (`_hawkes_reference.py:464, 521`); forward uses `alpha[:, :, m]` (`:483`), backward and scan use row m (L2) | Not independent. Nll wrong for non-symmetric alpha (L2) |
| C1 | Naive reference | O(N²) sum | N×N×K tensors (`_hawkes_reference.py:343-376`); masks `dt > 0` (`:360-365`), so it drops tied times (L2) | Yes |
| C1 | γ gradient | analytic | rewritten in 858dc43 (`_hawkes_nll.py:53-70, 208-248`); 8b34e6a used absolute times (`hawkes_nll_function.py:271`) | Differs between versions |
| C1/C3 | Complexity | O(N/P), later O(KMN/P) | transitions [K, N, M+1] (`_hawkes_nll.py:178`); Blelloch in pure PyTorch (`_torch_scan.py:69-168`) | O(KMN) work |
| C2 | Optimizer, lr | Adam, lr 0.1 | default `learning_rate=0.01` (`config.py:26`); no script sets 0.1 | Not checkable |
| C2/C4 | Penalty λ1=0.01, h=0.05 | as stated | `config.py:27-30` commented out; refactored to `penalty.py` | Open (not diffed) |
| C2 | Sequential baseline | "64 cores, no parallelism" | one Python loop, no threading or compiled code (`_hawkes_reference.py:464-483`) | Yes. Weak baseline |
| C3 | Batching | integral unbatched (`main.tex:744`) | integral batched (`_hawkes_nll.py:268-275`); O(N·K) buffers (`:35-38`) | Partial |
| C3 | Peak memory 47.31 GiB | A100 | no driver | Not checkable |
| C4 | MemeTracker, Lazy MHP | as stated | no loader, subsets, or Lazy MHP code | Not in code |
| all | Experiments | | **no script for any experiment exists on any branch** (L1) | Not in code |
| all | Reference module | | `_hawkes_reference.py:8` imports a renamed module; reference models call methods deleted in 41badf0; autograd path uses a stale signature (L2) | Did not run as shipped |

## 4. Reproduction
Run on CPU only (8 cores, no GPU), float32, with my own data generator (*inferred* parameters). Source: `L2_reproduce.md`, `results/c1_summary_max_over_seeds.txt`, `results/c2_summary.txt`. A = 8b34e6a (paper-era), P = 52b7bbf (pinned, same tree as 858dc43).

| Quantity | Paper | Ours A / P | Match? |
|---|---|---|---|
| Intensity error, N=1e2..1e6 | 2.34e-7 .. 4.39e-7 | 1.7e-7 .. 2.7e-7 | Yes |
| mu gradient error | 2.45e-7 .. 9.91e-6 | below 1e-4 except A at N=1e5 (2.71e-4) | Partly |
| alpha gradient error, N=1e2 / 1e3 / 1e5 / 1e6 | 5.10e-6 / 8.95e-7 / 8.75e-6 / 6.68e-5 | A: 1.3e-3 / 1.8e-4 / 1.20 / 0.55 | No |
| gamma gradient error, N=1e3 / 1e6 | 5.77e-6 / 3.83e-5 | A 0.43 / 1.35; P 15.1 / 3.75 | No |
| Log-likelihood error, N=1e6 | 4.50e-3 | 1.7e-3 | Not comparable (sequential forward bug) |
| Scan vs naive intensity, N=1e2, 1e3 | 2.45e-7, 2.61e-7 | 2.1e-7 to 2.4e-7 | Yes |
| Scan vs naive, N=1e4 | 3.09e-3 (alpha), 1.41e-2 (gamma) | not run (memory) | n/a |
| C2: sequential/scan per epoch, N=2^16 (CPU) | orders of magnitude (A100) | 23.8x (A: 21.6x) | Not on this CPU |
| C2: Blelloch vs Hillis-Steele | Blelloch chosen | Blelloch faster, below 2x | Direction matches |
| C2: autograd / manual, N=2^16 | not stated | 7.6x | Ordering holds |

C3 and C4 were not run. Reduced scale: N ≤ 1e6 with 1 to 5 seeds (1 at N=1e6); 6-epoch timing runs instead of 1000; 10-epoch fits only for N ≤ 1e4; parameters taken at epoch 10 only (paper: maximum over all epochs). Timing noise at N=2^10 is up to 2x.

## 5. Not tested
- C3 (scale, 47.31 GiB, 246.67 s per epoch): needs an 80 GB GPU, and the repo has no driver.
- C4 (Lazy MHP comparison, MemeTracker): needs the data subsets, Lazy MHP, and the authors' preprocessing, none of which are in the repo. The comparison is cross-paper and cross-hardware.
- The GPU part of C2 (A100 vs 64-core Xeon, N up to 2^26): no GPU.
- C1 beyond N=1e6, naive reference at N=1e4, 5-seed statistics at N ≥ 1e5, and the paper's per-epoch maxima.
- The authors' own data generator: not released, so C1 holds only for my generated data.
- Penalty settings (λ1, h) after the refactor, which were not diffed.

## 6. How to rerun
- Audit: `./audit.sh 2604.01342 --level <level>`
- Test: `bash papers/2604.01342/work/run_l3.sh quick` (full: `bash papers/2604.01342/work/run_l3.sh full`, about 24 min)
- Environment: uv project in `papers/2604.01342/work/` (`uv.lock`); Python 3.14, torch 2.15.0, numpy 2.5.5, numba 0.68.1; Linux aarch64 container, 8 CPU cores, 7.7 GB memory, no GPU.

## 7. Provenance
- Paper: arXiv 2604.01342, LaTeX source fetched 2026-12-15T05:12Z (`paper/SOURCE.txt`); version not recorded, most likely v3 (*inferred*, L1).
- Code: https://github.com/ahmrr/HawkesTorch, commit 52b7bbf1843d65ff2328bf4c803cc5834c60c8b3. Also run: paper-era 8b34e6a (2026-03-17).
- Logs: `papers/2604.01342/logs/`
