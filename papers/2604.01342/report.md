# Audit report: Massively Parallel Exact Inference for Hawkes Processes

**Paper:** Ahmer Raza, Hudson Smith (Clemson University), NeurIPS 2026 (*inferred* from the style file, `main.tex:12`), arXiv 2604.01342 · **Code:** https://github.com/ahmrr/HawkesTorch at `52b7bbf1843d65ff2328bf4c803cc5834c60c8b3` (HEAD, pinned); L2 ran branch `old/paper-version` at `ae72972b6c5ddae0062fc4759f2f656ff1e418bd` · **Audited:** 2026-12-12 to 2026-12-14
**Deepest level reached:** L2 reproduce

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: Orders-of-magnitude speedup over other likelihood implementations | not tested | Sequential baseline is an uncompiled Python loop; against the strongest baseline (autograd scan) the speedup is under 10× even in the paper's own figure; autograd baseline uses the slower Blelloch scan; no repeats | L2 |
| C2: Linear time and constant memory to tens of millions of events | not tested | Fig. 1 caption batch size (2¹⁹) is likely wrong (memory matches 2¹⁸); powers of two only; scaling data generator not released; A100 headline (246.67 s, 47.31 GiB) not reproduced | L2 |
| C3: Exact: matches the sequential recurrence to float32 precision | not tested | Table 4 log-likelihood and gradient columns did not reproduce; authors' sequential log-likelihood indexes α transposed; scan and reference share the absolute-time γ-gradient formula the paper says was replaced; float32 tied timestamps | L2 |
| C4: About 10× faster than Lazy MHP on MemeTracker; fits 3.2×10⁷ events | not tested | Lazy MHP numbers copied from another paper on other hardware (caption admits it); ratios 7.6–10.0×; no data pipeline or subset rule released | L1 |

The paper claims a parallel (prefix-scan) way to compute the exact likelihood of multivariate Hawkes processes that is orders of magnitude faster than other implementations, scales linearly with constant memory, and is exact to float32 precision. With the authors' code on a smaller GPU (T4), the audit reproduced the linear-scaling shape and the intensity exactness. The speedup is large against the authors' Python-loop sequential baselines, but under 10× against their autograd scan. The log-likelihood and gradient error columns of the exactness table did not reproduce, and one cause is an indexing bug in the authors' reference code. No claim has been tested at L3, so treat every concern as a lead to check, not a finding.

## 2. Claims
### C1: Orders-of-magnitude speedup over other likelihood implementations
- **Claim:** "the full implementation using the prefix scan is, by far, the most performance efficient, being orders of magnitude faster than the alternative implementations and scalable to arbitrary $N$ due to the constant memory usage." (§4.2, Fig. 2); "We demonstrate orders-of-magnitude speedups on simulated and real datasets" (Abstract)
- **Compared against:** the authors' own naive O(N²) sum, sequential recurrence (GPU, and CPU with 64 cores but no parallelism), and prefix scan with autograd gradients; synthetic hub-and-spoke data, A100 80GB, float32 (§4.2, L0).
- **Concerns:**
  - `weak_baseline`: **confirmed** (L1). The sequential baseline is a Python `for` loop with ~10 (forward) and ~20 (backward) small torch ops per event, nothing compiled, no `set_num_threads` (`ae72972:src/hawkes/models/hawkes_nll_function.py:442-461,504-553`). *Inferred:* the gap measures Python dispatch overhead, not scan vs a good sequential loop.
  - Speedup vs autograd scan is under 10×: **open, leaning against the wording** (L2). 3.1–4.8× on T4; 1.6–7.3× read from the paper's own Fig. 2, never 10× (`results/c1_speedups.csv`).
  - `unequal_tuning` (autograd uses Blelloch, though App. C says Hillis-Steele is faster under autograd, `main.tex:832`): **confirmed (likely), open on run config** (`ae72972:src/hawkes/utils/config.py:57`). Before commit `3a90486` the scan choice was ignored altogether (L1).
  - `weak_statistics`: **open, leaning confirmed.** One run per point, mean over epochs (`hawkes_base.py:280,334-341`).
  - `hardware_dependence`: **confirmed**, wall-clock timing (`hawkes_base.py:258,276`); deterministic mode differs between commits.
  - `code_elsewhere`: **confirmed.** No experiment scripts on any branch (L1).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | vs sequential (GPU), M = 1000, N = 2¹⁴ | fig.: 559× (A100) | 123× (T4); 68–134× over 2¹⁰–2¹⁴ | `results/c1_speedups.csv`, `results/c1.jsonl` |
  | vs sequential (CPU), M = 1000, N = 2¹⁵ | fig.: 138× (Xeon 8580) | 64× (Colab CPU); 41–81× over 2¹⁰–2¹⁵ | `results/c1_speedups.csv` |
  | vs naive, M = 1000, N = 2¹³ | fig.: 3.2× | 4.4×; naive OOM at 2¹⁴ | `results/c1_speedups.csv` |
  | vs autograd scan (Blelloch), M = 1000, N = 2¹⁶ | fig.: 6.7× (7.3× at 2¹⁹) | 4.7×; 3.1–4.8× over 2¹⁰–2¹⁶; OOM at 2¹⁷ | `results/c1_speedups.csv` |
- **Verdict:** **not tested** (no L3). L2 reproduction is moderate: ratios match in shape but are 2–5× smaller on a T4 than in the A100 figure.
- **Where it holds:** not tested. At L2, "orders of magnitude" held against both sequential baselines (64–134× on T4) and the method beat naive above about 2¹¹ events; it did not reach 10× against the autograd scan at any N measured.

### C2: Linear time scaling and constant memory to tens of millions of events and thousands of nodes
- **Claim:** "the epoch time and memory grow linearly with the number of events ... Once batching begins, the memory usage peaks at 47.31 GiB ... each doubling of $N$ causes a consistent doubling in the average epoch time, which peaks at $246.67$ seconds." (§4.1, Fig. 1)
- **Compared against:** none (scaling of the method alone); hub-and-spoke data, K = 3, N = 2¹⁰–2²⁶, M = 125–2000, A100 80GB.
- **Concerns:**
  - `paper_code_mismatch` (batch 2¹⁹ in the Fig. 1 caption vs 2¹⁸): **settled by L2, corrected from L1's "open".** Peak memory matches the figure to 3 decimals with batch 2¹⁸; *inferred* caption error (`main.tex:426`). No claim changes.
  - `paper_code_mismatch` (batching order): **confirmed, minor.** Code runs all forward batches then all backward batches and keeps O(N) arrays (`_hawkes_nll.py:35-38,42-93,116-145`), unlike App. B (`main.tex:742`); *inferred* ≈1.9 GB extra at N = 2²⁶.
  - `selective_reporting` (powers of two only): **confirmed mechanism.** Scans pad to the next power of two (`_torch_scan.py:108-115`); *inferred* bounded by one extra batch when batched.
  - `paper_code_mismatch` (synthetic data): **open.** Released generator uses hub row 0.9 and K = 1 (`ae72972:examples/simulate_data.py:73-80`), the paper 0.1 and K = 3; the scaling generator is unreleased.
  - `hardware_dependence`, `weak_statistics`: **confirmed / open**, as for C1.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Epoch-time growth per doubling, batched region, M = 125/250/500/1000 | "consistent doubling"; fig.: 1.94–2.01 | 1.97–2.02 at every M | `results/c2_scaling_summary.csv`, `logs/gpu_summarize_20261214T025032Z.log` |
  | Log-log slope, batched region | fig.: 0.995 / 0.996 / 0.994 / 0.995 | 1.003 / 0.996 / 0.995 / 0.994 | `results/c2_scaling_summary.csv` |
  | Peak memory, M = 125, 2¹⁹ → 2²⁴ | fig.: 2.852 → 3.337 GiB | 2.852 → 3.336 GiB | `results/c2_scaling_summary.csv` |
  | 246.67 s/epoch, 47.31 GiB at M = 2000, N = 2²⁶ | 246.67 s; 47.31 GiB | not run (needs ~47 GiB, T4 has 16 GB) | — |
- **Verdict:** **not tested** (no L3). L2 reproduction of the scaling shape is strong: four M values, every N point, small spread.
- **Where it holds:** not tested. At L2 the linear-time and flat-memory shape reproduced on a T4 for M = 125–1000 and N up to 2²²–2²⁴.

### C3: Exactness: matches the sequential recurrence to float32 precision
- **Claim:** "across all sequence lengths, the maximum relative error compared to the sequential implementation is less than $10^{-5}$ for the intensity and less than $10^{-4}$ for the gradients. This indicates that our implementation is also exact in practice" (§4.4); "the maximum relative error in the intensities is $4.39\times10^{-7}$ and in the parameter gradients is $6.68\times10^{-5}$" (App. D, Table 4a)
- **Compared against:** the authors' sequential recurrence (all N) and naive O(N²) sum (N ≤ 10⁴); M = 10, K = 3, 5 seeds, N = 10²–10⁶, 10 epochs, float32 (App. D).
- **Concerns:**
  - Sequential log-likelihood indexes α transposed: **confirmed by L2.** Integral term uses `alpha[:, :, m]` (`ae72972:src/hawkes/models/hawkes_nll_function.py:461`) while the scan and the sequential backward use `alpha[:, m, :]` (`:342`, `:550`). Fixing that index brings the error to the paper's values (`results/c3/diag_summary.csv`). *Inferred:* Table 4's log-likelihood column was not produced by the released code.
  - `numerics` (reference shares formula): **confirmed** (L1). In the paper-era code the scan and the sequential γ-gradient both use the absolute-time form (`ae72972:src/hawkes/models/hawkes_nll_function.py:285-316`, `:524-540`). The paper prints the later Δt form (Eq. 13, `main.tex:705`), added in `858dc43` (2026-11-02). L2 γ-gradient error at N = 10⁶ is 2.59e-2 already at epoch 0, consistent with this. To test in L3.
  - `numerics` (float32 tied timestamps): **confirmed by L2.** Naive drops ties (`ae72972:src/hawkes/models/hawkes_base.py:783`), scan/sequential count them; this explains the whole naive gap (`results/c3/diag_summary.csv`).
  - `selective_reporting`: **confirmed** (L0). The §4.4 sentence omits the log-likelihood column, which grows to 4.50e-3 at N = 10⁶ (Table 4a).
  - `weak_statistics`: **open.** M = 10 only; seed loop not in code (L1).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Intensity, scan vs sequential, max over N = 10²–10⁶ | 4.39e-7 | 3.96e-7 | `results/c3/table4_ours.csv` |
  | Log-likelihood, scan vs sequential, N = 10²…10⁶ | 3.58e-7 … 4.50e-3 | 6.93e-2, 3.33e-3, 2.44e-3, 3.12e-3, 6.74e-3 | `results/c3/table4_ours.csv` |
  | Log-likelihood with α index fixed, N = 10², 10³, 10⁴ | 3.58e-7, 6.15e-6, 7.92e-5 | 2.68e-7, 4.13e-6, 3.55e-5 | `results/c3/diag_summary.csv` |
  | Gradients, scan vs sequential, max over all N | 6.68e-5 | 5.16e-2 (per index); α normwise 8.7e-7–2.2e-6 at N ≤ 10⁴ | `results/c3/table4_ours.csv`, `results/c3/diag_summary.csv` |
  | γ gradient, N = 10⁶ | 3.83e-5 | 2.59e-2 (1 seed) | `results/c3/table4_ours.csv` |
  | vs naive, N = 10²–10⁴: intensity / γ grad | 2.45e-7–4.00e-7 / up to 1.41e-2 | 2.33e-7, 0.383, 4.51 / up to 0.131 (ties; ≤3.5e-7 untied) | `results/c3/table4_ours.csv`, `results/c3/diag_summary.csv` |
- **Verdict:** **not tested** (no L3). L2: intensity match strong; log-likelihood explanation strong; gradient explanation moderate (N = 10⁶ used 1 seed).
- **Where it holds:** not tested. At L2 scan and sequential intensities agreed to ≤4e-7 at every N, and the log-likelihood agreed to paper-level error once the reference's α index was fixed.

### C4: About 10× faster than Lazy MHP on MemeTracker, and fits up to 3.2×10⁷ events
- **Claim:** "Across the four shared subsets, our per-epoch runtimes are approximately an order of magnitude lower than the reported Lazy MHP timings. ... our approach successfully fits substantially larger subsets, up to approximately $3.2\times10^7$ events." (§4.5, Table 2)
- **Compared against:** Lazy MHP timings "obtained from [nickel_modeling_2021]"; "This is not a controlled hardware comparison" (Table 2 caption).
- **Concerns:**
  - `unequal_tuning` / `hardware_dependence`: **confirmed.** Baseline numbers are copied from another paper on other hardware; no Lazy MHP code in the repository (`main.tex:546`).
  - `selective_reporting`: **open.** "ten representative subsets" with no selection rule; ratios on the four shared subsets are 7.8×, 7.6×, 9.7×, 10.0× (Table 2, *inferred* arithmetic, L0).
  - `code_elsewhere`: **confirmed.** No MemeTracker loader, subset selection or preprocessing released (L1).
  - `weak_statistics`: **open.** Single timing per subset.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Four shared subsets, per-epoch time vs Lazy MHP | 0.06 vs 0.47 s … 0.46 vs 4.60 s | not run | — |
  | Prince William, 32,687,780 events | 48.33 s/epoch | not run | — |
- **Verdict:** **not tested** (L2 skipped: no data pipeline, copied baseline numbers).
- **Where it holds:** not tested.

## 3. Paper vs code
Rows from the L1 table that do not match or cannot be checked (`L1_code.md`). Paths are at HEAD `52b7bbf` unless prefixed `ae72972:`.

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| all | Optimizer / lr | Adam, lr 0.1 (`main.tex:415`) | Library default lr 0.01 (`config.py:26`); only the example sets 0.1 (`ae72972:examples/fit_model.py:85`) | Unverifiable: run configs not released |
| all | Penalty | λ₁ = 0.01, h = 0.05, off-diagonal only (`main.tex:169,415`) | Paper-version defaults hinge 1, nuclear-norm 0.01 (`ae72972:src/hawkes/utils/config.py:27-29`); HEAD penalises the diagonal by default (`hawkes_base.py:29`) | Unverifiable; defaults differ |
| C2 | Batch size | 2¹⁹ (Fig. 1 caption, `main.tex:426`); real data 2¹⁸ (`main.tex:415`) | No batching by default (`config.py:24`); no code picks either value | Not in code (L2: memory matches 2¹⁸) |
| C2 | Constant memory via batching | per-batch forward then backward, per-batch arrays discarded (`main.tex:742`) | All forward batches then all backward; O(N) arrays kept (`_hawkes_nll.py:35-38,42-93,116-145`) | Partial |
| C2 | Synthetic data | hub row 0.1, K = 3 (`main.tex:419`) | Example only: hub row 0.9, K = 1 (`ae72972:examples/simulate_data.py:73-80`); simulator O(N²) (`hawkes_base.py:201-202`) | No / not released |
| C1 | Sequential baseline | recurrences (3), (12), (13) (`main.tex:432`) | Python loop; γ state uses absolute times, not Eq. 13 (`ae72972:src/hawkes/models/hawkes_nll_function.py:442-461,504-553`) | Partial |
| C1 | Autograd scan baseline | "PyTorch's default autograd gradients" (`main.tex:432`) | Blelloch scan (`ae72972:src/hawkes/utils/config.py:57`) | Yes (Blelloch, not Hillis-Steele) |
| C3 | Exactness reference | Eqs. 3, 12, 13; 5 seeds (`main.tex:845-853`) | Paper-era scan and sequential share the absolute-time γ-gradient (`ae72972:src/hawkes/models/hawkes_nll_function.py:285-316,524-540`); HEAD scan uses Eq. 13 but HEAD reference does not (`_hawkes_reference.py:541-557`); no App. D script | No |
| C3 | Seeds | 5 seeds (`main.tex:845`) | Fixed seed 42 only (`hawkes_base.py:72-75`) | Unverifiable |
| C4 | MemeTracker | ten subsets, K = 1, batch 2¹⁸ (`main.tex:415,538`) | Nothing released | Not released |

## 4. Reproduction
From `L2_reproduce.md`. Authors' code at `ae72972`, unchanged. C1/C2 on a Colab Tesla T4 16 GB (paper: A100 80GB); C3 on an Apple M1 Pro CPU. "Paper (fig.)" values were read from the paper's vector figures (`results/paper_*.csv`).

| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| C2 | Epoch-time growth per doubling, batched region; M = 125/250/500/1000 | "consistent doubling"; fig.: 1.94–2.01 | 1.97–2.02 at every M | `results/c2_scaling_summary.csv`, `logs/gpu_summarize_20261214T025032Z.log` | **Yes** |
| C2 | Log-log slope, batched region | fig.: 0.995 / 0.996 / 0.994 / 0.995 | 1.003 / 0.996 / 0.995 / 0.994 | same | **Yes** |
| C2 | Peak memory constant once batching starts | fig.: plateau (M = 125: 2.85 → 3.34 GiB) | max/min 1.17 / 1.09 / 1.02 / 1.01; M = 125: 2.852 → 3.336 GiB | `results/c2_scaling_summary.csv` | **Yes** |
| C2 | Peak memory, every point M ≤ 500 | fig. | Within 0.003 GiB at every point, with batch 2¹⁸ | `results/c2_scaling_summary.csv` | **Yes**, implies batch 2¹⁸ |
| C2 | 246.67 s, 47.31 GiB at M = 2000, N = 2²⁶ | 246.67 s; 47.31 GiB | Not run (needs ~47 GiB); T4 6.5–7.7× slower than A100 figure | `results/c2_scaling_summary.csv` | Not tested |
| C1 | vs sequential (GPU), M = 1000, N = 2¹⁴ | fig.: 559× | 123×; 68–134× | `results/c1_speedups.csv`, `results/c1.jsonl` | **Partly** |
| C1 | vs sequential (CPU), M = 1000, N = 2¹⁵ | fig.: 138× | 64×; 41–81× | same | **Partly** |
| C1 | vs naive, M = 1000, N = 2¹³ | fig.: 3.2× | 4.4× | same | **Yes** |
| C1 | vs autograd scan, M = 1000, N = 2¹⁶ | fig.: 6.7× (7.3× at 2¹⁹) | 4.7×; 3.1–4.8× | same | **Yes** (both under 10×) |
| C1 | Fig. 2 setting | M not stated | Memory matches Fig. 2 within 0.5% at M = 1000 | `results/c1.jsonl`, `results/paper_ablation_performance_comparison.csv` | Confirms M = 1000 |
| C3 | Table 4a intensity | 2.34e-7 … 4.39e-7 | 2.23e-7 … 3.92e-7 | `results/c3/table4_ours.csv` | **Yes** |
| C3 | Table 4a log-likelihood | 3.58e-7 … 4.50e-3 | 6.93e-2 … 6.74e-3 | same | **No** (transposed α in authors' sequential code) |
| C3 | Table 4a μ gradient | 2.45e-7 … 9.91e-6 | 3.67e-6 … 2.13e-7 | same | Yes in size |
| C3 | Table 4a α gradient | 5.10e-6 … 6.68e-5 | 3.25e-4 … 5.16e-2 | same | **No** per index; normwise ≤2.2e-6 at N ≤ 10⁴ |
| C3 | Table 4a γ gradient | 2.74e-6 … 3.83e-5 | 8.87e-4 … 2.59e-2 | same | **No** |
| C3 | Headline max error | intensity 4.39e-7; gradients 6.68e-5 | intensity 3.96e-7; gradients 5.16e-2 | same | Intensity **Yes**; gradients **No** |
| C3 | Table 4b/4c vs naive | intensity ≤4.00e-7; γ grad ≤1.41e-2 | intensity up to 4.51; γ grad up to 0.131 | same | **No** (float32 ties) |

C3 used 5 seeds for N ≤ 10⁵ and 1 seed at N = 10⁶ (`logs/c3_correctness_20261214T015929Z.log`). C1/C2 ran 2–20 epochs per point, not 1000, with smaller batches and N caps to fit 16 GB.

## 5. Not tested
- **All claims at L3.** No L3 test was written or run, so no claim has a verdict beyond "not tested".
- **C2 absolute anchor** (246.67 s, 47.31 GiB at M = 2000, N = 2²⁶): needs an 80 GB GPU; the audit used a 16 GB T4.
- **C1 at the paper's largest N** (sequential at 2¹⁶/2¹⁸, autograd at 2¹⁹): baselines were capped at 30 s/epoch or stopped by OOM on the T4.
- **C1 against a compiled sequential loop or a Hillis-Steele autograd baseline:** proposed for L3 in `L1_code.md`, not run.
- **C3 against an independent float64 reference, and at HEAD with the Eq. 13 γ-gradient:** proposed for L3, not run. N = 10⁶ used 1 seed of 5 (time limit).
- **C4 entirely:** no MemeTracker pipeline or subset rule released, and the Lazy MHP numbers are copied from another paper.

## 6. How to rerun
- Audit: `./audit.sh 2604.01342 --level L2`
- Test: no L3 test (L2 entry point: `papers/2604.01342/work/run.sh`; Colab notebook `work/colab/run_colab.ipynb`)
- Environment: uv lock in `papers/2604.01342/work/uv.lock` (torch 2.9.1); Google Colab Tesla T4 16 GB for C1/C2, Apple M1 Pro CPU for C3

## 7. Provenance
- Paper: arXiv 2604.01342, LaTeX source snapshot fetched 2026-12-12 (`paper/SOURCE.txt`)
- Code: https://github.com/ahmrr/HawkesTorch at `52b7bbf1843d65ff2328bf4c803cc5834c60c8b3` (HEAD, pinned) and `ae72972b6c5ddae0062fc4759f2f656ff1e418bd` (`old/paper-version`, used for L2)
- Logs: `papers/2604.01342/logs/`
