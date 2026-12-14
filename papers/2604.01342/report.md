# Audit report: Massively Parallel Exact Inference for Hawkes Processes

**Paper:** Ahmer Raza, Hudson Smith (Clemson University), NeurIPS 2026 (*inferred* from the style file, `L0_read.md`), arXiv 2604.01342 · **Code:** https://github.com/ahmrr/HawkesTorch at `52b7bbf` (HEAD, pinned) and `ae72972` (branch `old/paper-version`, used for L2/L3) · **Audited:** 2026-12-12 to 2026-12-14 (UTC)
**Deepest level reached:** L3 test (C3 only)

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: Orders-of-magnitude speedup over other likelihood implementations | not tested | Sequential baseline is an uncompiled Python loop (confirmed, L1); against the strongest baseline (autograd scan) the speedup is under 10× even in the paper's own Fig. 2 (L2); autograd baseline likely uses the slower Blelloch scan; no repeats; no experiment scripts released | L2 |
| C2: Linear time and constant memory to tens of millions of events | not tested | Headline A100 numbers (246.67 s, 47.31 GiB) not checked; Fig. 1 caption batch size 2¹⁹ is *inferred* to be 2¹⁸; "constant memory" keeps a small O(N) term; power-of-two N only | L2 |
| C3: Exactness: the scan matches the sequential recurrence to float32 precision | **does not hold** (paper-era code) | γ gradient off by up to 8.1e-2 at N = 10⁶; the paper's reference shares the same flawed formula; the reference's log-likelihood indexes α transposed | L3 |
| C4: About 10× faster than Lazy MHP on MemeTracker; fits 3.2×10⁷ events | not tested | Lazy MHP numbers copied from another paper on other hardware (the caption says so); no data pipeline released; ratios 7.6–10.0× | L1 |

The paper says a parallel prefix-scan method fits Hawkes process models exactly and much faster than other ways of computing the same likelihood, scaling linearly to tens of millions of events. With the authors' code, the audit reproduced the linear scaling and the large speedups over the slow sequential baselines (on a cheaper GPU). Against the strongest baseline, though, the speedup is below 10×. The exactness claim (C3) was tested against an independent float64 reference, and it fails for the γ gradient in the code the paper ran: the error grows with sequence length and reaches 8e-2. The authors' current code (HEAD) fixes the γ problem. Intensities and the scan's log-likelihood are exact to float32 precision. Only C3 was tested at L3, so C1, C2 and C4 are "not tested".

## 2. Claims
### C1: Orders-of-magnitude speedup over other likelihood implementations
- **Claim:** "We demonstrate orders-of-magnitude speedups on simulated and real datasets" (Abstract); "the full implementation using the prefix scan is, by far, the most performance efficient, being orders of magnitude faster than the alternative implementations" (§4.2, Fig. 2)
- **Compared against:** the authors' own naive O(N²) sum, sequential recurrence (GPU and 64-core CPU), and prefix scan with autograd gradients; hub-and-spoke synthetic data, K = 3, A100 80GB (§4.2, `L0_read.md`).
- **Concerns:**
  - `weak_baseline`: **confirmed.** The sequential baseline is an interpreted Python loop of about 10–20 tiny torch ops per event, with nothing compiled (`ae72972:src/hawkes/models/hawkes_nll_function.py:442-461,504-553`; `L1_code.md`).
  - Strongest baseline under 10×: **confirmed at L2.** Against the autograd scan the speedup is 1.6–7.3× in the paper's own Fig. 2 and 3.1–4.8× on a T4 (`L2_reproduce.md`).
  - `unequal_tuning`: **likely, open.** The autograd baseline uses Blelloch (`ae72972:src/hawkes/utils/config.py:57`), while App. C says Hillis-Steele is faster under autograd (`main.tex:832`).
  - `weak_statistics`, `hardware_dependence`: open / confirmed. One run per point; wall-clock timing (`hawkes_base.py:258,276`).
  - `code_elsewhere`: **confirmed.** No experiment scripts on any branch (`L1_code.md`).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Speedup vs sequential (GPU), M = 1000, N = 2¹⁴ | 559× (A100, read from fig.) | 123× (T4) | `results/c1_speedups.csv` |
  | Speedup vs sequential (CPU), M = 1000, N = 2¹⁵ | 138× (Xeon, fig.) | 64× (Colab CPU) | `results/c1_speedups.csv` |
  | Speedup vs naive, M = 1000, N = 2¹³ | 3.2× (fig.) | 4.4× | `results/c1_speedups.csv` |
  | Speedup vs autograd scan, M = 1000, N = 2¹⁶ | 6.7× (fig.; 7.3× at 2¹⁹) | 4.7× (3.1–4.8× over 2¹⁰–2¹⁶) | `results/c1_speedups.csv` |
- **Verdict:** not tested (no L3 test). L2 found that the "orders of magnitude" wording is not met against the autograd scan even in the paper's own figure. That is a weak-to-moderate signal against the wording, not a test result.
- **Where it holds:** not tested

### C2: Linear time and constant memory to tens of millions of events
- **Claim:** "the epoch time and memory grow linearly with the number of events ... Once batching begins, the memory usage peaks at 47.31 GiB ... each doubling of $N$ causes a consistent doubling in the average epoch time, which peaks at $246.67$ seconds." (§4.1, Fig. 1)
- **Compared against:** none (scaling of the method alone); N = 2¹⁰–2²⁶, M = 125–2000, A100 80GB.
- **Concerns:**
  - `paper_code_mismatch` (batch size): **settled.** Measured memory matches Fig. 1 to 3 decimals with batch 2¹⁸; the caption's 2¹⁹ is *inferred* to be an error (`L2_reproduce.md`, `results/c2_scaling_summary.csv`).
  - `paper_code_mismatch` (memory): **confirmed, minor.** The code runs all forward batches, then all backward batches, keeping O(N) arrays (`_hawkes_nll.py:35-38,42-93,116-145`); *inferred* ≈1.9 GB at N = 2²⁶.
  - `selective_reporting` (powers of two only): **confirmed mechanism.** The scan pads to the next power of two (`_torch_scan.py:108-115`).
  - `paper_code_mismatch` (synthetic data): **open.** The released generator differs from the paper and is impractical at N = 2²⁶ (`ae72972:examples/simulate_data.py:73-80`).
  - `hardware_dependence`: the absolute anchor needs an A100 80GB.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Epoch-time growth per doubling of N, batched region, M = 125–1000 | 1.94–2.01 (fig.) | 1.97–2.02 (T4) | `results/c2_scaling_summary.csv` |
  | Log-log slope, M = 125/250/500/1000 | 0.995 / 0.996 / 0.994 / 0.995 (fig.) | 1.003 / 0.996 / 0.995 / 0.994 | `results/c2_scaling_summary.csv` |
  | Peak memory, M = 125, N = 2¹⁹ → 2²⁴ | 2.852 → 3.337 GiB (fig.) | 2.852 → 3.336 GiB | `results/c2_scaling_summary.csv` |
  | 246.67 s/epoch, 47.31 GiB at M = 2000, N = 2²⁶ | 246.67 s; 47.31 GiB | not run (T4 has 16 GB) | — |
- **Verdict:** not tested (no L3 test). L2 reproduced the scaling shape strongly on a T4 (four M values, every N point).
- **Where it holds:** not tested

### C3: Exactness: the scan matches the sequential recurrence to float32 precision
- **Claim:** "across all sequence lengths, the maximum relative error compared to the sequential implementation is less than $10^{-5}$ for the intensity and less than $10^{-4}$ for the gradients. This indicates that our implementation is also exact in practice" (§4.4); Table 4a (App. D).
- **Compared against:** the paper: the authors' own float32 sequential recurrence (and naive sum for N ≤ 10⁴), M = 10, K = 3, 5 seeds, N = 10²–10⁶. The audit: an independent float64 sequential reference (R64), checked against float64 autograd of the direct sum (worst error 6.0e-13, `results/20261214T033705Z_l3-full/gate.json`).
- **Concerns:**
  - `numerics` (reference shares the γ formula): **confirmed.** In the paper-era code the scan and the sequential reference both use the absolute-time γ gradient $\gamma L_i + (1-\gamma t_i)R_i$ (`ae72972:src/hawkes/models/hawkes_nll_function.py:285-316` and `:524-540`). It loses precision as time grows, and the paper's check could not see it. The paper's text (Eq. 13) describes the later fixed form (`_hawkes_nll.py:208-248`, commit `858dc43`).
  - `numerics` (α transposed in the reference): **confirmed.** The sequential log-likelihood uses `alpha[:, :, m]` (`ae72972:src/hawkes/models/hawkes_nll_function.py:461`). L2 traced the Table 4a log-likelihood gap to it. **Correction from L3:** it is not the only cause; with the index fixed, the authors' float32 sequential log-likelihood is still 7.4e-4 off float64 at N = 10⁵, while the scan is within 3.3e-7 (`L2_reproduce.md` Amendments, `L1_code.md` Amendments).
  - `numerics` (float32 ties): **confirmed.** They explain the whole gap against the naive reference (`L2_reproduce.md`, `results/c3/diag_summary.csv`).
  - `code_elsewhere`: **confirmed.** No App. D script was released; the audit wrote its own driver (`work/c3_correctness.py`, `work/l3_*.py`).
- **Evidence:** (S-old = paper-era scan, float32, vs R64; max over 5 seeds × 10 epochs, 1 seed at 10⁶)
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Intensity, per-index, N = 10²…10⁶ | 2.34e-7 … 4.39e-7 | 2.31e-7 … 4.1e-7 | `results/20261214T033705Z_l3-full/VERDICT.txt`, `summary.csv` |
  | μ gradient, per-index, N = 10²…10⁵ | 2.45e-7 … 9.91e-6 | 6.69e-5, 2.51e-6, 6.23e-6, 1.33e-5 | `VERDICT.txt` |
  | α gradient, per-index, N = 10²…10⁵ | 5.10e-6 … 8.75e-6 | 3.68e-4, 1.11e-4, 1.44e-2, 2.01e-2 | `VERDICT.txt` |
  | α gradient, normwise, N = 10²…10⁵ | — | 1.13e-6, 8.0e-7, 2.17e-6, 1.65e-5 | `VERDICT.txt` |
  | γ gradient, normwise, N = 10⁵ (5 seeds) | per-index 1.14e-5 | 1.08e-3, 3.20e-3, 2.01e-3, 1.22e-3, 2.07e-3 | `VERDICT.txt`, `per_seed.csv` |
  | γ gradient, normwise, N = 10⁶ (seed 0) | per-index 3.83e-5 | 8.05e-2 (already at epoch 0) | `VERDICT.txt`, `logs/l3_l3-full_20261214T033703Z.log` |
  | γ gradient, normwise, HEAD Eq. 13 scan (S-new), all N | — | ≤ 5.2e-7 | `summary.csv` |
  | Scan log-likelihood, N = 10²…10⁶ (reported, not judged) | 3.58e-7 … 4.50e-3 | 1.62e-7 … 6.83e-7 | `VERDICT.txt` |
- **Verdict:** **does not hold** for the paper-era code, **strong**. The deciding γ-gradient error is 11–32× above the 1e-4 bound in all 5 seeds at N = 10⁵ (on the lenient normwise metric) and grows about 10× per decade of N. The same code in float64 and the HEAD Eq. 13 scan are both within 5.2e-7, so the cause is the float32 absolute-time formula. The α-gradient part also fails the paper's per-index metric (moderate as evidence: partly near-zero entries, but the scan reaches 1.3e-3 on entries that are not near zero at N = 10⁵, where the sequential loop stays ≤ 2.9e-5).
- **Where it holds:** intensity at every N and seed (≤ 4.1e-7); the scan's log-likelihood up to N = 10⁶ (≤ 6.8e-7); μ gradient per-index everywhere; α gradient normwise at N ≤ 10⁵ (≤ 1.7e-5); paper-era γ gradient only for short sequences (6.6e-5 at N = 10², 1.2e-4 at 10³); HEAD code's γ gradient at every N up to 10⁶ (≤ 5.2e-7). HEAD's α gradient fails per-index like the paper-era scan.

### C4: About 10× faster than Lazy MHP on MemeTracker; fits 3.2×10⁷ events
- **Claim:** "Across the four shared subsets, our per-epoch runtimes are approximately an order of magnitude lower than the reported Lazy MHP timings. ... our approach successfully fits substantially larger subsets, up to approximately $3.2\times10^7$ events." (§4.5, Table 2)
- **Compared against:** Lazy MHP timings "obtained from [nickel_modeling_2021]"; "This is not a controlled hardware comparison" (Table 2 caption).
- **Concerns:**
  - `unequal_tuning` / `hardware_dependence`: **confirmed.** Baseline numbers copied from another paper on other hardware; no Lazy MHP code in the repository (`main.tex:546`, `L1_code.md`).
  - `selective_reporting`: open. "Ten representative subsets" with no selection rule; ratios on the four shared subsets are 7.8×, 7.6×, 9.7×, 10.0× (Table 2, *inferred* arithmetic, `L0_read.md`).
  - `code_elsewhere`: **confirmed.** No MemeTracker loader, subset selection or preprocessing released (`L1_code.md`).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | — | — | not run | — |
- **Verdict:** not tested
- **Where it holds:** not tested

## 3. Paper vs code
Differences that matter, from `L1_code.md` (paths at HEAD `52b7bbf` unless prefixed `ae72972:`).

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| all | Experiment scripts | Figs. 1, 2, 4, 5; Tables 2, 3, 4 | No driver, data generator, preprocessing or result file on any branch (`git log --all`) | Not released |
| all | Penalty | $\lambda_1=0.01$, $h=0.05$, off-diagonal only (`main.tex:169,415`) | Defaults hinge 1, nuclear-norm 0.01 (`ae72972:src/hawkes/utils/config.py:27-29`) | Unverifiable; defaults differ |
| all | Learning rate | Adam, lr 0.1 (`main.tex:415`) | Library default 0.01 (`config.py:26`) | Unverifiable |
| C1 | Sequential baseline | recurrences (3), (12), (13), on GPU and 64-core CPU (`main.tex:432`) | Python `for` loop, no JIT/compile; γ state uses absolute times (`ae72972:src/hawkes/models/hawkes_nll_function.py:442-461,504-553`) | Partial: loop matches, Eq. 13 does not |
| C1 | Autograd scan baseline | "PyTorch's default autograd gradients" (`main.tex:432`) | Blelloch, the global default (`ae72972:src/hawkes/utils/config.py:57`) | Yes (Blelloch, not the faster Hillis-Steele) |
| C2 | Batch size | 2¹⁹ (Fig. 1 caption); 2¹⁸ for real data (`main.tex:415,426`) | No batching by default (`config.py:24`); L2 memory match implies 2¹⁸ | Unverifiable in code; 2¹⁸ *inferred* |
| C2 | Constant memory via batching | forward/backward alternate per batch (`main.tex:742`) | All forward batches, then all backward; O(N) arrays kept (`_hawkes_nll.py:35-38,42-93,116-145`) | Partial |
| C2 | Synthetic data | hub row 0.1, K = 3 (`main.tex:419`) | Example only: hub row 0.9, K = 1; O(N²) simulator (`ae72972:examples/simulate_data.py:73-80`, `hawkes_base.py:201-202`) | No / not released |
| C3 | Exactness reference | Eq. 13 Δt γ gradient (`main.tex:705`) | Paper-era scan and sequential both use the absolute-time form (`ae72972:src/hawkes/models/hawkes_nll_function.py:285-316,524-540`); HEAD scan uses Eq. 13, HEAD reference does not (`_hawkes_reference.py:541-557`) | No |
| C3 | Sequential log-likelihood | — | Integral indexes α as `alpha[:, :, m]` (`ae72972:src/hawkes/models/hawkes_nll_function.py:461`), scan uses `alpha[:, m_i, :]` (`:342`) | No (bug in reference) |
| C4 | MemeTracker / Lazy MHP | ten subsets, K = 1; Lazy MHP from another paper (`main.tex:538,546`) | Nothing in code | Not released |

## 4. Reproduction
From `L2_reproduce.md`. Code at `ae72972`; C1/C2 on a Colab Tesla T4 16 GB (paper: A100 80GB), C3 on an Apple M1 Pro CPU. "Paper (fig.)" values were read from the vector figures (`results/paper_*.csv`).

| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| C2 | Epoch-time growth per doubling of N, batched, M = 125–1000 | fig.: 1.94–2.01 | 1.97–2.02 | `results/c2_scaling_summary.csv` | **Yes** |
| C2 | Log-log slope, batched | fig.: 0.995 / 0.996 / 0.994 / 0.995 | 1.003 / 0.996 / 0.995 / 0.994 | same | **Yes** |
| C2 | Peak memory constant once batching starts | fig.: plateau (M = 125: 2.85 → 3.34 GiB) | max/min 1.17 / 1.09 / 1.02 / 1.01; M = 125: 2.852 → 3.336 GiB | same | **Yes** |
| C2 | Peak memory, every point M ≤ 500 | fig. | Within 0.003 GiB with batch 2¹⁸ | same | **Yes**, implies batch 2¹⁸ |
| C2 | 246.67 s, 47.31 GiB at M = 2000, N = 2²⁶ | 246.67 s; 47.31 GiB | Not run (16 GB GPU) | — | Not tested |
| C1 | Speedup vs sequential (GPU), M = 1000, N = 2¹⁴ | fig.: 559× | 123× | `results/c1_speedups.csv` | **Partly** (orders of magnitude holds; 2–5× smaller on T4) |
| C1 | Speedup vs sequential (CPU), M = 1000, N = 2¹⁵ | fig.: 138× | 64× | same | **Partly** |
| C1 | Speedup vs naive, M = 1000, N = 2¹³ | fig.: 3.2× | 4.4× | same | **Yes** |
| C1 | Speedup vs autograd scan, M = 1000, N = 2¹⁶ | fig.: 6.7× (7.3× at 2¹⁹) | 4.7× | same | **Yes** (both under 10×) |
| C3 | Table 4a intensity, scan vs sequential | 2.34e-7 … 4.39e-7 | 2.23e-7 … 3.96e-7 | `results/c3/table4_ours.csv` | **Yes** |
| C3 | Table 4a log-likelihood | 3.58e-7 … 4.50e-3 | 6.93e-2, 3.33e-3, 2.44e-3, 3.12e-3, 6.74e-3 | same | **No** (transposed α in the reference; see C3) |
| C3 | Table 4a μ gradient | 2.45e-7 … 9.91e-6 | 3.67e-6 … 2.13e-7 | same | Yes in size |
| C3 | Table 4a α gradient | 5.10e-6 … 6.68e-5 | 3.25e-4 … 5.16e-2 | same | **No** (per-index) |
| C3 | Table 4a γ gradient | 2.74e-6 … 3.83e-5 | 8.87e-4 … 2.59e-2 | same | **No** |
| C3 | Table 4b/4c vs naive, N ≤ 10⁴ | intensity ≤ 4.00e-7 | intensity up to 4.51 | same | **No** (float32 ties) |

C3 used 5 seeds for N ≤ 10⁵ and 1 seed at N = 10⁶ (`logs/c3_correctness_20261214T015929Z.log`).

## 5. Not tested
- **C1, C2, C4 at L3:** the user limited L3 to C3 (one test, Mac CPU, about 2 hours). C1's L1 suggestion (a compiled sequential loop and a Hillis-Steele autograd baseline) was not run.
- **C2 absolute anchor** (246.67 s, 47.31 GiB at M = 2000, N = 2²⁶): needs an A100 80GB; only a 16 GB T4 was used.
- **C1 largest-N speedups** (sequential at 2¹⁶/2¹⁸, autograd at 2¹⁹): L2 stopped baselines at 30 s/epoch or OOM.
- **C4 entirely:** no MemeTracker pipeline released and the Lazy MHP numbers are copied from another paper.
- **C3 at N = 10⁶:** 1 seed only (time budget); the authors' sequential recurrence was not run at 10⁶. The naive reference's tie convention was settled at L2 and left out of L3.

## 6. How to rerun
- Audit: `./audit.sh 2604.01342 --level <L0|L1|L2|L3>`
- Test: `bash papers/2604.01342/work/run.sh l3-quick` (smoke, about 4 min); `bash papers/2604.01342/work/run.sh l3-full` (verdict run, about 19 min on an M1 Pro)
- Environment: uv project and lock in `papers/2604.01342/work/` (`uv.lock`; torch 2.9.1, numpy < 2.4, numba 0.68.1); Colab Tesla T4 16 GB for C1/C2; Apple M1 Pro CPU, 1 thread, for C3

## 7. Provenance
- Paper: arXiv 2604.01342, LaTeX source and PDF in `papers/2604.01342/paper/`, fetched 2026-12-12 (`paper/SOURCE.txt`)
- Code: https://github.com/ahmrr/HawkesTorch, pinned at `52b7bbf1843d65ff2328bf4c803cc5834c60c8b3` (HEAD of `main`, 2026-11-26); L2/L3 also use `ae72972b6c5ddae0062fc4759f2f656ff1e418bd` (branch `old/paper-version`)
- Logs: `papers/2604.01342/logs/`
