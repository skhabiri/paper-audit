# L2 reproduce: Massively Parallel Exact Inference for Hawkes Processes (2604.01342)

## Setup
- **Hardware**
  - C1, C2: Google Colab free tier, **Tesla T4 15360 MiB**, driver 580.82.07; torch 2.9.1+cu128 (CUDA 12.8), Python 3.11.18 (`logs/hardware_colab_20261214T021358Z.txt`, `logs/run_colab_quick_20261214T021531Z.log`). The paper used an A100 80GB (`main.tex:415`). A T4 has 16 GB and is much slower, so absolute times and the 47 GiB memory point are not comparable (see Notes).
  - C3: MacBook Pro, Apple M1 Pro, 16 GB, macOS 14.6.1, CPU only, `torch.set_num_threads(1)`; torch 2.9.1, numpy 2.3.5 (`logs/hardware_local_20261214T020203Z.txt`).
  - Cost: $0. Colab was free tier, started and stopped by the user. The Mac is local.
- **Environment:** uv project `work/pyproject.toml`, `work/uv.lock` (sha256 `1688539b…585b`). It pins torch==2.9.1 (L1: *inferred* late-2025 PyTorch) and numpy<2.4, plus pymupdf, used only to read the figures. The same lock was used on Colab (`uv sync --frozen`; installed list in `logs/run_colab_quick_20261214T021531Z.log`).
- **Code:** authors' repository at **`ae72972b6c5ddae0062fc4759f2f656ff1e418bd`** (branch `old/paper-version`). It was extracted with `git archive` into `work/src_ae72972/` (archive sha256 `cd6ba060…f402`), unchanged, and imported via `sys.path`.
  - This is the only commit where all Fig. 2 configurations and the reference implementations run (L1). HEAD `52b7bbf` was not used in L2; it is extracted to `work/src_52b7bbf/` for L3.
  - Wrappers in `work/`:
    - `gen.py`: data generators.
    - `gpu_bench.py`: C1/C2 driver. It calls `HawkesFullRank(...).fit(...)` unchanged.
    - `c3_correctness.py`: the App. D driver.
    - `c3_diagnose.py`: diagnostics of the C3 gap.
    - `extract_figs.py`: reads values from the paper's vector figures.
    - `*_summarize.py`: summary scripts.
    - `run.sh`: the single entry point.
    - `colab/run_colab.ipynb` and `colab/bundle.tar.gz` (sha256 `6ff79129…a183`, checked on Colab).
- **Data:** no data or data generators were released (L1). All data are synthetic, from `work/gen.py` (sha256 `7d37dd07…1f1f`). They are generated in float64 and cast to float32 (the paper's precision); they are deterministic given the seed and not stored.
  - **C1/C2 hub-and-spoke** (`main.tex:419`): hub row of α = 0.1, hub μ = 0.1, γ = 1.5.
    - Choices not stated in the paper: spoke μ = 0; the hub row includes the hub's own entry; one simulation kernel; seed 0.
    - One sample per M (N_max = 2²⁴ for M = 125 and 250, 2²³ for 500, 2²² for 1000). Each N is a prefix of that sample.
    - The local copy of the M = 125 sample had sha256 `a2df7573…4fe8` (cache since deleted; regenerated on each run).
  - **C3** (`main.tex:845`): M = 10, K = 3, seeds 0–4. The paper does not state the true parameters. Chosen in `gen.appd_params`: μ = 0.05; γ = (0.2, 1.5, 8); α sparse with density 0.3, spectral radius 0.6, split across kernels by a Dirichlet draw. The data are exact cluster simulations, cut to the first N events.
  - The float32 cast creates **tied timestamps**: 0 / ≤1 / ≤9 / ≤759 / 64,875 tied events per sequence at N = 10²…10⁶ (`results/c3/table4_ours.csv`, last column). The float64 times have none.
- **Paper numbers for figures:** Figs. 1 and 2 print no numbers apart from 246.67 s and 47.31 GiB.
  - Values were read from the vector PDFs (`paper/src/figures/*.pdf`) by `work/extract_figs.py` into `results/paper_ablation_performance_comparison.csv` and `results/paper_single_hub_and_spoke_performance_summary.csv`.
  - Calibration check: the extracted maxima are 246.4 s and 47.33 GiB, against the printed 246.67 s and 47.31 GiB; the red lines read as 86.4 s and 80 GiB.

## Anchors
"Paper (fig.)" means read from the figure as described above. Speedup = baseline epoch time ÷ method epoch time at the same N.

| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| C2 | Epoch-time growth per doubling of N, batched region; M = 125, 250, 500, 1000; N up to 2²⁴/2²⁴/2²³/2²² | "each doubling of $N$ causes a consistent doubling" (§4.1); fig.: 1.94–2.01 per doubling | 1.97–2.02 per doubling at every M | `results/c2_scaling_summary.csv`, `logs/gpu_summarize_20261214T025032Z.log` | **Yes** |
| C2 | Log-log slope of epoch time vs N, batched region, same N range | fig.: 0.995 / 0.996 / 0.994 / 0.995 (M = 125/250/500/1000) | 1.003 / 0.996 / 0.995 / 0.994 | same | **Yes** |
| C2 | Peak memory constant once batching starts | fig.: plateau (rises slightly with N, e.g. M = 125: 2.85 → 3.34 GiB from 2¹⁹ to 2²⁴) | max/min over batched N: 1.17 / 1.09 / 1.02 / 1.01. M = 125: 2.852 → 3.336 GiB (paper 2.852 → 3.337) | `results/c2_scaling_summary.csv` | **Yes** |
| C2 | Peak memory, every point M ≤ 500 (N = 2¹⁰…2²⁴) | fig. | Equal to the figure within 0.003 GiB at every point, including the batched region with **our batch 2¹⁸** (e.g. M = 500, 2²³: 11.536 vs 11.540) | `results/c2_scaling_summary.csv` | **Yes**, but implies batch 2¹⁸, not the caption's 2¹⁹ (Notes) |
| C2 | 246.67 s/epoch and 47.31 GiB at M = 2000, N = 2²⁶ (A100 80GB) | 246.67 s; 47.31 GiB (§4.1) | **Not run.** Needs about 47 GiB at the paper's batch, more than a T4's 16 GB. The T4 is a steady 6.5–7.7× slower than the A100 figure at every batched point | `results/c2_scaling_summary.csv` (column `t4_over_a100`) | Not tested |
| C1 | Speedup vs sequential (GPU), M = 1000, N = 2¹⁴ (largest N both ran) | fig.: 559× (A100); 500× at 2¹⁶, its last point | 123× (T4); 68–134× over 2¹⁰–2¹⁴ | `results/c1_speedups.csv`, `results/c1.jsonl` | **Partly**: orders of magnitude holds; size 2–5× smaller on a T4 |
| C1 | Speedup vs sequential (CPU), M = 1000, N = 2¹⁵ | fig.: 138× (Xeon 8580); 98× at 2¹⁸, its last point | 64× (Colab CPU, T4); 41–81× over 2¹⁰–2¹⁵ | same | **Partly**: orders of magnitude holds; about 2× smaller |
| C1 | Speedup vs naive, M = 1000, N = 2¹³ | fig.: 3.2×; 8.5× at 2¹⁴, its last point | 4.4×; naive OOM at 2¹⁴ on 16 GB | same | **Yes** (same shape; crossover near 2¹¹ in both) |
| C1 | Speedup vs prefix scan with autograd (Blelloch), M = 1000, N = 2¹⁶ | fig.: 6.7×; **7.3× at 2¹⁹, its last point** | 4.7×; 3.1–4.8× over 2¹⁰–2¹⁶; autograd OOM at 2¹⁷ | same | **Yes** (both under 10×, see Notes) |
| C1 | Fig. 2 setting | M not stated | Unbatched peak memory equals Fig. 2 within 0.5% for scan and naive at M = 1000 (e.g. 2¹⁷: 8.397 vs 8.391 GiB) | `results/c1.jsonl`, `results/paper_ablation_performance_comparison.csv` | Confirms Fig. 2 used M = 1000 (*inferred* before the run) |
| C3 | Table 4a intensity, scan vs sequential, N = 10²…10⁶ | 2.34e-7, 2.45e-7, 3.21e-7, 3.86e-7, 4.39e-7 | 2.23e-7, 3.12e-7, 3.26e-7, 3.96e-7, 3.92e-7 | `results/c3/table4_ours.csv` | **Yes** |
| C3 | Table 4a log-likelihood, scan vs sequential | 3.58e-7, 6.15e-6, 7.92e-5, 6.48e-4, 4.50e-3 | 6.93e-2, 3.33e-3, 2.44e-3, 3.12e-3, 6.74e-3 (epoch 0 only: 1.97e-7, 3.53e-7, 3.31e-7, 8.85e-7, 1.66e-6) | same | **No** (cause found: transposed α in the authors' sequential log-likelihood, Notes) |
| C3 | Table 4a μ gradient | 2.45e-7, 3.28e-7, 1.01e-6, 3.38e-6, 9.91e-6 | 3.67e-6, 6.74e-7, 5.62e-7, 5.76e-7, 2.13e-7 | same | Yes in size (within 15× at N = 10², below the paper above) |
| C3 | Table 4a α gradient | 5.10e-6, 8.95e-7, 2.59e-6, 8.75e-6, 6.68e-5 | 3.25e-4, 1.11e-4, 1.32e-2, 1.98e-2, 5.16e-2 | same | **No**, per index; normwise it is 1.1e-6, 8.7e-7, 2.2e-6 at N ≤ 10⁴ (Notes) |
| C3 | Table 4a γ gradient | 2.74e-6, 5.77e-6, 4.09e-6, 1.14e-5, 3.83e-5 | 8.87e-4, 1.71e-2, 1.57e-3, 1.98e-2, 2.59e-2 (2.59e-2 already at epoch 0 at N = 10⁶) | same | **No** |
| C3 | Headline (§4.4, App. D): max scan-vs-sequential error, all N | intensity 4.39e-7; gradients 6.68e-5 | intensity 3.96e-7; gradients 5.16e-2 | same | Intensity **Yes**; gradients **No** |
| C3 | Table 4b/4c (vs naive), N = 10², 10³, 10⁴ | intensity 2.45e-7–4.00e-7; α grad up to 3.09e-3; γ grad up to 1.41e-2 | intensity 2.33e-7, 0.383, 4.51; α grad up to 3.58; γ grad up to 0.131 | same | **No**; the gap comes entirely from float32 ties (Notes) |

C3 used 5 seeds for N ≤ 10⁵ and **1 seed (seed 0) for N = 10⁶ (time limit)**: 10 epochs at about 210 s each for the sequential reference (`logs/c3_correctness_20261214T015929Z.log`).

## Notes
**Deviations from the authors' setup**
- **GPU.** We used a T4 16 GB instead of an A100 80 GB, as the user asked (free Colab only).
  - Absolute times are not compared. C2 is judged on growth per doubling and slope, C1 on speedup ratios at equal N.
  - The method is a steady 6.5–7.7× slower on the T4 (`results/c2_scaling_summary.csv`).
  - The sequential baselines are dominated by per-event Python and launch overhead, which changes far less between GPUs. So T4 speedups vs the sequential baselines are expected to be smaller than on an A100, and they are (2–5×).
- **Batch size and N range.** We used batch 2¹⁸ (M ≤ 500) and 2¹⁷ (M = 1000), against the caption's 2¹⁹ for Fig. 1 and the *inferred* 2²⁰ for Fig. 2. N was capped at 2²⁴ / 2²⁴ / 2²³ / 2²², and M = 2000 was not run, all to fit 16 GB and the 1-hour stage limit.
  - In Fig. 2 the method was batched only from 2¹⁸ in our run. Our unbatched points (N ≤ 2¹⁷) match Fig. 2's memory.
- **Epochs.** Each point ran 2–20 epochs, not 1000. The first epoch is dropped as warm-up and the rest are averaged. Per-epoch times within a point vary by a few percent (`results/c1.jsonl`, `results/c2.jsonl`, field `epoch_times`).
- **Caps.**
  - C1 stopped a baseline at a predicted 30 s/epoch (paper: 86.4 s/epoch) or at OOM. So the paper's largest-N speedups (sequential at 2¹⁶ / 2¹⁸, autograd at 2¹⁹) were not reached.
  - Stops: naive OOM at 2¹⁴ (tried to allocate 3 GiB) and autograd OOM at 2¹⁷; sequential GPU stopped by the cap at 2¹⁵, sequential CPU at 2¹⁶ (`logs/run_colab_c1_20261214T023607Z.log`).
- **CPU baseline.** The sequential CPU baseline ran on the Colab VM's CPU, not 64 Xeon 8580 cores. The paper says the core count gives "negligible benefit" (`main.tex:432`).
- **Settings not stated in the paper.**
  - Model init: γ init (0.5, 1.5, 5.0) for C1/C2 and (0.5, 1.0, 5.0) for C3; HawkesFullRank defaults otherwise.
  - Penalties: nuclear norm 0 (library default 0.01; the paper describes only the L1 hinge).
  - Fitting: Adam lr 0.1, λ₁ 0.01, h 0.05 (`main.tex:415`).
- **App. D driver.** No driver was released, so C3 uses our own (`work/c3_correctness.py`). It calls the authors' `nll` with `intensity_implementation` ∈ {parallel, sequential, general}.
  - Intensities come from `intensity_at_events` (scan), `intensity_at_next_event` looped event by event (sequential), and a copy of `_log_sum_intensity_general_implementation` (`ae72972:src/hawkes/models/hawkes_base.py:775-797`) that returns intensities instead of their log-sum (naive).
  - Gradients are `.grad` of the raw (softplus-inverse) parameters.
  - The loop re-implements `fit` (`hawkes_base.py:238-284`) so all three methods see the same parameters before each step.
- **Deterministic mode.** The paper-era module turns on `torch.use_deterministic_algorithms(True)` at import (`ae72972:src/hawkes/models/hawkes_nll_function.py:10`). It ran without errors on CUDA (all stage logs show `deterministic=True`).

**What the results say**
- **C2 holds on a T4 in shape.**
  - Every doubling of N doubles epoch time (1.97–2.02) once batching starts, and peak memory stays flat (≤17% rise over 2¹⁹…2²⁴ at M = 125, ≤1% at M = 1000).
  - The slopes match the figure's to within 0.008.
  - This is strong: four M values, every N point, small spread.
  - The absolute anchor (246.67 s, 47.31 GiB at M = 2000, N = 2²⁶) was not tested.
- **C2 batch size: Fig. 1 most likely used 2¹⁸, not 2¹⁹.**
  - Peak memory depends only on N, M, K, the batch size and the code, not on the GPU or the event times.
  - Ours equals the paper's figure to 3 decimals at every M ≤ 500 point, including batched N, with batch **2¹⁸**.
  - At M = 1000 we ran 2¹⁷ and get exactly half the figure's plateau (11.35 vs 22.61 GiB at 2¹⁹).
  - *Inferred:* Fig. 1 was produced with batch 2¹⁸, which also matches the grey "batching" region starting at 2¹⁸ and §4's "initial batch size of $2^{18}$". The caption's "$2^{19}=524288$" (`main.tex:426`) is then a caption error. This settles L1's open `paper_code_mismatch` (2¹⁹ vs 2¹⁸) in favour of 2¹⁸. It does not change any claim: per-epoch work does not depend on the batch size.
  - Fig. 2's memory plateau (about 45 GiB at M = 1000) is twice Fig. 1's M = 1000 plateau, i.e. *inferred* batch 2¹⁹ or 2²⁰ there. Its batch size is not stated.
- **C1: "orders of magnitude" holds against the two sequential baselines but not against the autograd scan.**
  - Against the sequential baselines: 64–134× on T4; 98–559× in the paper's figure.
  - Against the autograd scan, the strongest baseline: 3.1–4.8× on T4. In the paper's own figure it is 1.6–7.3× and never 10× at any N.
  - The L0 criterion says a ratio below about 10× against the fastest other implementation counts against "orders of magnitude". Read from the paper's own figure, that criterion is already not met. This is a weak-to-moderate result against the wording: the method is consistently faster than autograd and also scales further, since autograd runs out of memory.
  - Against naive the method wins only above about 2¹¹ events, in both runs.
- **C3: intensity exactness reproduces; the log-likelihood and gradient columns of Table 4 do not.**
  - **Intensity matches the paper.** Scan vs sequential intensity agrees to ≤4e-7 at every N, as in the paper.
  - **Log-likelihood gap: the authors' sequential log-likelihood uses α transposed in its integral term.**
    - The term is `alpha[:, :, m]` (`ae72972:src/hawkes/models/hawkes_nll_function.py:461`). The scan uses `alpha[:, m_i, :]` (`:342`), and so does the sequential backward pass (`:550`).
    - At epoch 0 α is symmetric (all 0.1), and the error is 2e-7…2e-6. After the first Adam step α is asymmetric, and the error jumps to 1e-3…7e-2.
    - Diagnostic (`work/c3_diagnose.py`, N ≤ 10⁴, 5 seeds, same runs): replacing the sequential integral with the correctly indexed one, computed in float64, brings the error to **2.68e-7, 4.13e-6, 3.55e-5** at N = 10², 10³, 10⁴. Paper: 3.58e-7, 6.15e-6, 7.92e-5 (`results/c3/diag_summary.csv`).
    - *Inferred:* the paper's Table 4 log-likelihood column was not produced by `ae72972`'s sequential `nll` as released. The unreleased driver either indexed α correctly or used other code. This confirms L1's open flag ("sequential log-likelihood indexes α transposed").
  - **α/γ gradient gap: per-index relative error on entries close to zero.**
    - Measured as max|x − x*| / max|x*| (normwise), scan vs sequential agrees to 8.7e-7–2.2e-6 (α) and 1.5e-5–2.0e-4 (γ) at N ≤ 10⁴ (`results/c3/diag_summary.csv`).
    - The paper's metric divides each index by |x*_j| + 1e-12, so a gradient entry near zero inflates it. Our data and fits give such entries (our true α is sparse); the paper's unstated data may not.
    - The **γ gradient at N = 10⁶ is already 2.59e-2 at epoch 0**, before any asymmetry. That fits L1's flag that both the scan and the sequential γ-gradient use the absolute-time form $\gamma L_i + (1-\gamma t_i)R_i$, which loses precision as $t_i$ grows ($T\approx 7\times10^5$ here).
    - Not tuned; to test in L3 with a float64 reference.
  - **Naive gap: entirely float32 ties.**
    - The naive reference drops pairs with equal times (`valid = dt > 0`, `hawkes_base.py:783`). The recurrence and the scan count them with weight 1.
    - Excluding tied events, the intensity agrees to ≤3.5e-7 in all three comparisons (`results/c3/diag_summary.csv`, `intensity_untied/*`).
    - Normwise α-gradient error vs naive is 5.6e-7–7.2e-7 in every sequence with no tie, and 9.5e-3–4.4e-2 in every sequence with ≥1 tie (`results/c3/diag/seed*_N1000*.json`).
    - The paper's naive gradient errors at N = 10⁴ (α 3.09e-3, γ 1.41e-2) are of the same kind and size. *Inferred:* their data had ties too, but their intensity column (4.0e-7) shows no tied event got through. The two simulators differ (theirs is Ogata thinning, `hawkes_base.py:117-177`), so tie counts differ.
  - **Strength.** The intensity match is strong (5 seeds, all N; 1 seed at 10⁶). The log-likelihood explanation is strong: the error is removed exactly by one index fix, and 5 seeds × 10 epochs agree. The gradient explanation is moderate: the normwise numbers support it, but the paper's metric itself is what we fail to match.

**Failures, stops and corrections**
- **Diagnostic sign error.** The first C3 diagnostic run applied the integral correction with the wrong sign (`wrong − right` instead of `right − wrong`), which doubled the error instead of removing it.
  - Its output is kept in `results/c3/diag_signbug/` with `logs/c3_diagnose_20261214T020258Z.log`.
  - The rerun with the fix (`logs/c3_diagnose_20261214T022014Z.log`, `results/c3/diag/`) has identical values in every other field.
- **C3 stopped early, as asked.** The run was stopped by the user's request after seed 0 at N = 10⁶ (time limit). Seed 1 at N = 10⁶ was in progress and is discarded; there is a note at the end of `logs/c3_correctness_20261214T015929Z.log`.
- **Colab returns.** All three Colab stages finished within budget (c2 about 17 min, c1 about 10 min). The returned archives (`colab_results_{quick,c2,c1}_*.tar.gz`) hold identical copies of shared files. Their contents were copied into `logs/` and `results/`.
- **C4 skipped**, per plan: no data pipeline is released, and the Lazy MHP numbers are copied from another paper.

## Amendments
- **2026-12-14, from L3** (`L3_test.md`, `results/20261214T033705Z_l3-full/VERDICT.txt`). L3 compared against an independent float64 reference, R64. This refines two L2 conclusions:
  - **Log-likelihood column.** The transposed α was not the only cause of the Table 4a log-likelihood gap.
    - With the α index fixed, the authors' float32 sequential recurrence is still 4.0e-6, 5.4e-5 and 7.4e-4 off the float64 value at N = 10³, 10⁴, 10⁵.
    - The scan itself is within 3.3e-7.
    - So the values that "match the paper" after the fix (Notes) are the sequential reference's own float32 error, not the scan's. *Inferred:* the cause is its running float32 sum over events.
  - **γ-gradient gap.** It is a real error of the paper-era scan, not of the metric: 1.1e-3–3.2e-3 normwise at N = 10⁵ (5 seeds) and 8.1e-2 at N = 10⁶. The sequential reference shares it. The HEAD Eq. 13 scan and the float64 run of the same code do not.
