# Audit report: Massively Parallel Exact Inference for Hawkes Processes

**Paper:** Ahmer Raza, Hudson Smith (Clemson University), NeurIPS 2026 (*inferred* from the `neurips_2026` `[main, final]` style, `main.tex:12`), arXiv 2604.01342 · **Code:** https://github.com/ahmrr/HawkesTorch at `52b7bbf1843d65ff2328bf4c803cc5834c60c8b3` (HEAD of `main`); paper-era code on branch `old/paper-version`, commit `ae72972` · **Audited:** 2026-12-12
**Deepest level reached:** L1 code audit

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: Orders-of-magnitude faster than other likelihood implementations | not tested | Weak baseline confirmed: the sequential baseline is an uncompiled Python loop over events, so 64 CPU cores do nothing for it; the autograd baseline uses the Blelloch scan, which App. C says is the slower one under autograd; no repeats; wall-clock on one GPU type; speedup not stated as a number | L1 |
| C2: Linear time and constant memory up to ~6.7×10^7 events and 2000 nodes | not tested | Only power-of-two N are run (the scan pads to the next power of two); batch size 2^19 / 2^18 is not set anywhere in the code; "constant memory" keeps an O(N) array (≈1.9 GB at N=2^26, *inferred*); scaling-data generator not released; no repeats | L1 |
| C3: Exact: matches the sequential recurrence to float32 precision | not tested | The paper-era scan and its sequential reference share the same absolute-time γ-gradient formula, which the authors later replaced with the paper's Eq. 13; log-likelihood error grows with N (4.50e-3 at N=10^6) and is left out of the main text; float32 times create ties that naive and scan treat differently; sequential log-likelihood may index α transposed; correctness script not released | L1 |
| C4: About 10× faster than Lazy MHP on MemeTracker; fits 3.2×10^7 events | not tested | Lazy MHP numbers copied from another paper on other hardware (the paper says so); ratios are 7.6×–10.0×; subset choice unexplained; no MemeTracker pipeline released; no repeats | L1 |

The paper says a parallel prefix-scan method computes the exact likelihood of a multivariate Hawkes process much faster than other implementations and scales to tens of millions of events. The audit read the paper and the code but ran nothing, so no claim has been tested. The code review found real problems: the speed baselines are weak, the correctness check compares two copies of the same formula, and no experiment scripts are released. Until L2/L3 are run, the speed and exactness claims should be treated as unverified.

## 2. Claims
### C1: Orders-of-magnitude faster than other likelihood implementations
- **Claim:** "We demonstrate orders-of-magnitude speedups on simulated and real datasets" (Abstract); "the full implementation using the prefix scan is, by far, the most performance efficient, being orders of magnitude faster than the alternative implementations and scalable to arbitrary $N$ due to the constant memory usage." (§4.2, Fig. 2)
- **Compared against:** the authors' own implementations of the same likelihood (§4.2): a naive O(N²) sum, a sequential recurrence (GPU, and CPU "given 64 CPU cores, although there is no parallelization"), and the prefix scan with PyTorch autograd gradients. Hub-and-spoke synthetic data, K=3, N=2^10–2^26, M=125–2000, A100 80GB / Xeon 8580 (§4). No outside Hawkes library is a baseline.
- **Concerns:**
  - `weak_baseline`: **confirmed.** The sequential baseline is a Python `for i in range(seq.N)` loop with ~10 (forward) and ~20 (backward) small torch ops per event, not compiled, no `set_num_threads` (`ae72972:src/hawkes/models/hawkes_nll_function.py:442-461,504-553`). *Inferred:* Fig. 2 measures scan vs. Python dispatch overhead, not scan vs. a good sequential implementation (L1_code.md).
  - `unequal_tuning` (autograd baseline): **confirmed (likely), open on the run config.** It uses the default Blelloch scan (`ae72972:src/hawkes/utils/config.py:57`; `ae72972:src/hawkes/models/hawkes_base.py:603`), while App. C says Hillis-Steele is faster under autograd (`main.tex:832`). Before commit `3a90486` the scan choice was ignored, so the App. C comparison itself may be two Blelloch runs. Open.
  - `weak_statistics`: **open, leaning confirmed.** "Average epoch time" is a mean over epochs of one run (`hawkes_base.py:280,334-341`); no code repeats runs.
  - `hardware_dependence`: **confirmed.** Wall-clock `perf_counter` timing (`hawkes_base.py:258,276`); deterministic-algorithms setting differs between commits (`ae72972:src/hawkes/models/hawkes_nll_function.py:10` vs `_hawkes_nll.py:9`).
  - `selective_reporting` (speedup not given as a number): **open.** No timing logs or result files are released.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Fig. 2, full method vs. other implementations | "orders of magnitude faster" (no number in text) | not run | L0_read.md (§4.2, Fig. 2) |
- **Verdict:** not tested, no strength (L2 and L3 not run).
- **Where it holds:** not tested

### C2: Linear time and constant memory up to ~6.7×10^7 events and 2000 nodes
- **Claim:** "Our method reduces the computational complexity to approximately $O(N/P)$ ... and naturally yields a batching scheme to maintain constant memory usage" (Abstract); "the epoch time and memory grow linearly with the number of events ... Once batching begins, the memory usage peaks at 47.31 GiB ... each doubling of $N$ causes a consistent doubling in the average epoch time, which peaks at $246.67$ seconds." (§4.1, Fig. 1)
- **Compared against:** none (scaling study of the method alone). N=2^10–2^26, M=125–2000, K=3, batch size 2^19 (Fig. 1 caption), A100 80GB.
- **Concerns:**
  - `selective_reporting` (powers of two only): **confirmed mechanism.** Blelloch and Hillis-Steele pad every scan to the next power of two (`_torch_scan.py:108-115`, `:48-51`). *Inferred:* with batching only the last batch is padded; the ~2× penalty applies to unbatched runs.
  - `paper_code_mismatch` (batch size 2^19 vs 2^18): **open (not in code).** Default is no batching (`config.py:24`); nothing sets either value or halves on OOM.
  - `paper_code_mismatch` (memory and batching order): **confirmed, minor.** The code runs all forward batches then all backward batches and keeps O(N) arrays (`_hawkes_nll.py:35-38,42-93,116-145`), unlike App. B (`main.tex:742`). Per-batch memory is constant; *inferred* extra ≈1.9 GB at N=2^26, K=3, small next to 47.31 GiB.
  - `paper_code_mismatch` (synthetic setup): **open.** The only released generator uses hub row 0.9 and K=1 (`ae72972:examples/simulate_data.py:73-80`), not 0.1 and K=3 (`main.tex:419`), and its per-event `torch.cat` (`hawkes_base.py:201-202`) makes N=2^26 impractical.
  - `hardware_dependence`, `weak_statistics`: as C1.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | M=2000, N=2^26, batch 2^19, peak memory | 47.31 GiB | not run | L0_read.md (§4.1, Fig. 1) |
  | M=2000, N=2^26, batch 2^19, epoch time | 246.67 s | not run | L0_read.md (§4.1, Fig. 1) |
- **Verdict:** not tested, no strength (L2 and L3 not run). L1 notes the code supports linear scaling with bounded per-batch memory, so a strong contradiction is not expected (*inferred*, L1_code.md).
- **Where it holds:** not tested

### C3: Exact: matches the sequential recurrence to float32 precision
- **Claim:** "it computes the exact likelihood without any additional assumptions or approximations" (Abstract); "across all sequence lengths, the maximum relative error compared to the sequential implementation is less than $10^{-5}$ for the intensity and less than $10^{-4}$ for the gradients. This indicates that our implementation is also exact in practice" (§4.4); "the maximum relative error in the intensities is $4.39\times10^{-7}$ and in the parameter gradients is $6.68\times10^{-5}$" (App. D, Table 4a).
- **Compared against:** the sequential recurrence (all N) and the naive O(N²) sum (N≤10^4 only). M=10, K=3, 5 seeds, N=10^2–10^6, 10 epochs, float32 (App. D).
- **Concerns:**
  - `numerics` (reference shares formula): **confirmed, stronger than L0 stated.** In the paper-era code the scan γ-gradient (`ae72972:src/hawkes/models/hawkes_nll_function.py:285-316`) and the sequential γ-gradient (`:524-540`) use the same absolute-time formula. The authors replaced it in `858dc43` ("gamma grad fix", 2026-11-02) with the form printed as Eq. 13 (`main.tex:700,705`); the HEAD sequential reference was not updated (`_hawkes_reference.py:541-557`). *Inferred:* Table 4 was produced with the old formula while the paper describes the new one.
  - `numerics` (log-likelihood error grows with N): **open.** Scan-vs-sequential log-likelihood error is 3.58e-7 at N=10^2 and 4.50e-3 at N=10^6 (Table 4a), not in the §4.4 summary. The γ-gradient already differs from naive by 1.41e-2 at N=10^4 (Tables 4b, 4c).
  - `numerics` (float32 ties): **open.** At T~10^6 float32 spacing is 0.0625–0.125; naive excludes ties (`ae72972:src/hawkes/models/hawkes_base.py:783`), the scan counts them with weight 1 (`hawkes_base.py:493-510`).
  - `numerics` (α transposed in sequential log-likelihood): **open, L2 check.** Forward integral uses `alpha[:, :, m]` (`ae72972:src/hawkes/models/hawkes_nll_function.py:461`) while the scan and the sequential backward use the other index (`_hawkes_nll.py:266,275`; `:547-550`).
  - `numerics` (`(T - t_i)` in the integral): **confirmed, low risk** (`_hawkes_nll.py:274,308,318-319`).
  - `weak_statistics`: 5 seeds and M=10 only; the 5-seed loop is not in the code.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Max rel. error, intensity, scan vs sequential | 4.39e-7 | not run | L0_read.md (App. D, Table 4a) |
  | Max rel. error, gradients, scan vs sequential | 6.68e-5 | not run | L0_read.md (App. D, Table 4a) |
  | Log-likelihood error, N=10^6 | 4.50e-3 | not run | L0_read.md (Table 4a) |
  | γ-gradient vs naive, N=10^4 | 1.41e-2 | not run | L0_read.md (Tables 4b, 4c) |
- **Verdict:** not tested, no strength (L2 and L3 not run).
- **Where it holds:** not tested

### C4: About 10× faster than Lazy MHP on MemeTracker; fits 3.2×10^7 events
- **Claim:** "Across the four shared subsets, our per-epoch runtimes are approximately an order of magnitude lower than the reported Lazy MHP timings. ... our approach successfully fits substantially larger subsets, up to approximately $3.2\times10^7$ events." (§4.5, Table 2)
- **Compared against:** Lazy MHP timings "obtained from [nickel_modeling_2021]"; "This is not a controlled hardware comparison" (Table 2 caption). MemeTracker, ten subsets, K=1, 1000 epochs, batch 2^18 (§4, §4.5).
- **Concerns:**
  - `unequal_tuning` (copied baseline numbers): **confirmed.** No Lazy MHP code in the repository (`main.tex:546`).
  - `hardware_dependence`: **confirmed**, conceded in the Table 2 caption.
  - `selective_reporting`: "ten representative subsets" with no selection rule; ratios on the four shared subsets are 7.8×, 7.6×, 9.7×, 10.0× (*inferred* arithmetic from Table 2).
  - `code_elsewhere`: **confirmed.** No MemeTracker loader, subset selection or preprocessing on any branch.
  - `weak_statistics`: single timing per subset.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Bail Out, s/epoch (ours vs Lazy MHP) | 0.06 vs 0.47 | not run | L0_read.md (Table 2) |
  | Miami Heat | 0.21 vs 1.60 | not run | L0_read.md (Table 2) |
  | Amy Winehouse | 0.34 vs 3.30 | not run | L0_read.md (Table 2) |
  | Arab Spring | 0.46 vs 4.60 | not run | L0_read.md (Table 2) |
  | Prince William, 2,494 nodes, 32,687,780 events | 48.33 s/epoch | not run | L0_read.md (Table 2) |
- **Verdict:** not tested, no strength (L2 and L3 not run).
- **Where it holds:** not tested

## 3. Paper vs code
Rows from L1_code.md where the code differs from the paper or cannot be checked. Paths are at HEAD `52b7bbf` unless prefixed `ae72972:`.

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| all | Optimizer / lr | Adam, lr 0.1 (`main.tex:415`) | Library default lr 0.01 (`config.py:26`); only the example sets 0.1 (`ae72972:examples/fit_model.py:85`) | Unverifiable: run configs not released |
| all | Penalty | λ1=0.01, h=0.05, off-diagonal only (`main.tex:169,415`) | Paper-version defaults: hinge 1, nuclear-norm 0.01 (`ae72972:src/hawkes/utils/config.py:27-29`); HEAD penalizes the diagonal by default (`hawkes_base.py:29`) | Unverifiable; defaults differ |
| C2 | Batch size | 2^19 (Fig. 1); real data 2^18, "halve it if needed" (`main.tex:415,426`) | No batching by default (`config.py:24`); no code sets these or halves on OOM | Unverifiable (not in code) |
| C2 | Constant memory via batching | forward then backward per batch, per-batch data discarded (`main.tex:742`) | All forward batches, then all backward; O(N) arrays kept (`_hawkes_nll.py:35-38,42-93,116-145`) | Partial (≈1.9 GB extra at N=2^26, *inferred*) |
| C2 | Synthetic data | hub row 0.1, K=3, N up to 2^26 (`main.tex:419`) | Example only: hub row 0.9, K=1 (`ae72972:examples/simulate_data.py:73-80`); O(N²) simulator (`hawkes_base.py:201-202`) | No / not released |
| C1 | Sequential baseline | recurrences (3), (12), (13), GPU and 64-core CPU (`main.tex:432`) | Uncompiled Python loop; γ state uses absolute times, not Eq. 13 (`ae72972:src/hawkes/models/hawkes_nll_function.py:442-461,504-553`) | Partial |
| C1 | Autograd scan baseline | PyTorch autograd gradients (`main.tex:432`) | Blelloch scan, not the faster Hillis-Steele (`ae72972:src/hawkes/utils/config.py:57`) | Yes (Blelloch) |
| C3 | Exactness reference | sequential (Eqs. 3, 12, 13) and naive (`main.tex:845-853`) | Paper-era scan and sequential share the absolute-time γ-gradient (`ae72972:src/hawkes/models/hawkes_nll_function.py:285-316,524-540`); HEAD scan uses Eq. 13 but HEAD reference does not (`_hawkes_reference.py:541-557`) | No |
| C3 | Seeds | 5 seeds (`main.tex:845`) | Only fixed `torch.manual_seed(42)` (`hawkes_base.py:72-75`) | Unverifiable |
| C4 | MemeTracker | ten subsets, K=1, batch 2^18 (`main.tex:415,538`) | No loader, selection or preprocessing | Not released |
| C4 | Lazy MHP baseline | from [nickel_modeling_2021] (`main.tex:546`) | Not in code (copied numbers) | n/a |

Also from L1: no experiment scripts exist on any branch, and at HEAD the reference implementations cannot run (broken import at `_hawkes_reference.py:8`, undefined `Any` at `:449`, removed config fields).

## 4. Reproduction
Not run.

## 5. Not tested
- **All four claims (C1–C4):** L2 (reproduce) and L3 (test) were not run, so no number was re-measured. L1 recommends C3 first (CPU only, most direct code problem), then C1, then a short C2 run; C1/C2/C4 timings need an A100 80GB (L1_code.md).
- **C4 Lazy MHP comparison:** cannot be tested from this repository. The baseline numbers are copied from another paper and the MemeTracker pipeline is not released; only the "fits 3.2×10^7 events" part is testable (L1_code.md).

## 6. How to rerun
- Audit: `./audit.sh 2604.01342 --level L1`
- Test: no L3 test
- Environment: none (no uv project in `papers/2604.01342/work/`; nothing was run)

## 7. Provenance
- Paper: arXiv 2604.01342, PDF and LaTeX source in `papers/2604.01342/paper/`, fetched 2026-12-12 (`paper/SOURCE.txt`, per L0_read.md)
- Code: https://github.com/ahmrr/HawkesTorch, commit `52b7bbf1843d65ff2328bf4c803cc5834c60c8b3` (pinned); paper-era branch `old/paper-version` at `ae72972`
- Logs: `papers/2604.01342/logs/`
