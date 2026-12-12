# Audit report: Select-then-differentiate: Solving Bilevel Optimization with Manifold Lower-level Solution Sets

**Paper:** Saeed Masiha, Zebang Shen, Negar Kiyavash, Niao He (EPFL; ETH Zürich), NeurIPS 2026 style preprint, May 2026 (*inferred* from the ID), arXiv 2605.09209 · **Code:** https://github.com/msmasiha1997/Experiment_HG_MS_paper at dd3e6bde7babc28b6122f7186aad180a019bca8d · **Audited:** 2026-12-11
**Deepest level reached:** L1 code audit

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: MNIST hyper-cleaning, HG-MS beats HG-baseline at 60 s (ρ = 0.4, 0.6) (focus) | not tested | Validation set is 100 points in code, not the stated 500; HG-baseline differs from HG-MS in five ways besides selection; undescribed selection gate; no launcher for the 60 s runs; 5 runs, unpaired CIs, ρ = 0.6 intervals overlap; wall-clock matched (≈4× fewer HG-MS steps); table may use best-so-far test accuracy (open) | L1 |
| C2: HG-MS best on every GSM8K/MATH column for three 7-9B models | not tested | Single seed; 4 of 6 margins smaller than the paper's own eval CI half-widths; LoRA settings, ScaleBiO LRs and 12 h/15 h budgets in the paper match no launcher; N = 4 is the best of N ∈ {2, 4, 8}; HG-MS tuned far more than baselines; baselines are simplified in-house versions | L1 |
| C3: Qwen2.5-32B, HG-MS beats ScaleBiO by 4.18 (GSM8K) / 2.03 (MATH) | not tested | Single seed; 32B launcher differs from the paper on budget, LRs, alpha, validation set, LoRA and GPU count (4-8 GPUs, not one H100); HG-MS/ScaleBiO rows may be 7B mixtures transferred to 32B; 2 of 5 baselines OOM | L1 |
| C4: MT-Bench, HG-MS "competitive or best" | not tested | Single seed; every winning margin (≤ 0.12) is far below the paper's own 0.30-0.50 half-widths; outer LRs span 0.01-10.0; ~42 HG-MS configs tuned vs 0-2 for others; default budget in code is 1,004 s, not 9-15 h; judge temperature not set on the primary path | L1 |
| C5: GPT-2 two-source reweighting, HG-MS best test loss | not tested | Single seed, no variance; margins 0.006-0.017 nats; code uses 4 branches vs the stated 2; HG-MS tuned on 3 configs vs 0 for ScaleBiO | L1 |
| C6: Unique optimistic selection gives a C¹ hyper-objective with a pseudoinverse hyper-gradient (theory) | not tested | Proof not checked; the experiments run a heuristic (few SGD/AdamW branches), not the analysed algorithm | L1 |

The paper proposes HG-MS, a bilevel method that runs several lower-level solutions and picks the best one before taking a hyper-gradient, and claims it beats a no-selection baseline on MNIST label-noise cleaning and on LLM data-reweighting benchmarks. The audit read the paper and the authors' code but did not run anything, so no claim is confirmed or refuted. The code differs from the paper in many reported settings (e.g. the MNIST validation set size, the LLM LoRA settings and budgets), launchers for most headline numbers are missing, most LLM results are single-seed with margins inside the paper's own error bars, and the baselines were tuned less than HG-MS. Treat the empirical claims as unverified and weakly supported; the MNIST claim (C1) is the cheapest to check next.

## 2. Claims
### C1: MNIST hyper-cleaning, HG-MS beats HG-baseline at 60 s (ρ = 0.4, 0.6)
- **Claim:** "Mean $\pm$ 95\% CI accuracies (in \%) at a fixed wall-clock budget per algorithm: 60s for $\rho\in\{0.4,0.6\}$ (5 runs each), and 120s for $\rho=0.8$ (5 runs)." HG-MS test 86.98 ± 1.02 vs HG-baseline 81.22 ± 1.45 (ρ = 0.4); 80.08 ± 2.52 vs 73.09 ± 4.86 (ρ = 0.6) (Appendix, Table `tab:dhc-acc`, `Appendix_neurips.tex:3791-3812`; from `L0_read.md`)
- **Compared against:** HG-baseline: differentiable AdamW unroll, 20 inner steps, lower LR 5e-3, upper AdamW LR 0.1; MNIST, 784→300→10 sigmoid MLP, 5,000 train / 500 val / 10,000 test, 60 s per method on one H100, 5 runs (`Appendix_neurips.tex:3739-3787`; from `L0_read.md`)
- **Concerns:**
  - `paper_code_mismatch`: confirmed. Validation set is 100 points, not 500, for every method (`DHC/ITD_baseline.py:228`, `DHC/ITD_minima_selection.py:605`). The selection step has an undescribed gate (≥ 0.01 and ≥ 1.96·SE improvement, `DHC/ITD_minima_selection.py:391-432`). The cosine upper LR never reaches the stated 0.01 within 60 s (`:453-459`). Branches start from independent random inits (`:708-723`). (`L1_code.md`)
  - `unequal_tuning`: confirmed. HG-baseline differs from HG-MS in hyper-gradient estimator, lower LR, lower batch, upper LR schedule and number of trajectories, so the gap cannot be attributed to selection alone. The "pilot sweep" has no script in the repo. (`L1_code.md`)
  - `selective_reporting`: confirmed. No launcher exists for the ρ = 0.4/0.6, 60 s runs; only the ρ = 0.8 script (`run_data_hyper_cleaning_rho0p8_time120_inv50_all_gpu_r5.sbatch`) and a generic one. No raw outputs are tracked (`.gitignore:1-26`). (`L1_code.md`)
  - `weak_statistics`: confirmed. 5 runs, unpaired t-intervals; at ρ = 0.6 the intervals overlap (77.95 vs 77.56). Runs share seeds `2424 + run_idx` (`DHC/run_all_algorithms.py:455, :520, :563`), so a paired test is possible but not reported. (`L0_read.md`, `L1_code.md`)
  - `hardware_dependence`: confirmed. Wall-clock budget (`DHC/ITD_baseline.py:310-315`); HG-MS completes 312 outer steps vs 1,191 for HG-baseline (`tab:mnist-outer-updates`); per-step evaluation counts against the budget (`DHC/run_all_algorithms.py:527, :591`). (`L0_read.md`, `L1_code.md`)
  - `data_leakage`: cleared for the split (disjoint slices of one permutation, `DHC/ITD_baseline.py:78-86`). Open: the code also writes best-so-far *test* accuracy (`DHC/run_all_algorithms.py:624-640`); which summary fed the table is unknown, though figure filenames point to the last-point file (*inferred*). (`L1_code.md`)
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | ρ = 0.4, 60 s, test acc. HG-MS / HG-baseline | 86.98 ± 1.02 / 81.22 ± 1.45 | not run | `tab:dhc-acc` (`L0_read.md`) |
  | ρ = 0.6, 60 s, test acc. HG-MS / HG-baseline | 80.08 ± 2.52 / 73.09 ± 4.86 | not run | `tab:dhc-acc` (`L0_read.md`) |
- **Verdict:** not tested, no strength (L2/L3 not run)
- **Where it holds:** not tested

### C2: HG-MS best on every GSM8K/MATH column for three 7-9B models
- **Claim:** "Under these budgets, \textsc{HG-MS} improves over \textsc{HG-baseline} and is best in every reported GSM8K and MATH column." (Section 5.2, `main.tex:1132`; Table `tab:llm-realworld-math`, `main.tex:1110-1131`; from `L0_read.md`)
- **Compared against:** Uniform, RHO-LOSS, LESS, ScaleBiO, HG-baseline, as "adapted single-H100 LoRA reproductions" in the authors' pipeline; wall-clock matched 9 h (Qwen-2-7B), 12 h (Llama-3-8B), 15 h (Gemma-2-9B); seed 2424; full GSM8K/MATH test sets (`Appendix_neurips.tex:4390, 4398`; from `L0_read.md`)
- **Concerns:**
  - `weak_statistics`: confirmed. Single seed (`RW/run_exact_math_reasoning.sbatch:29`). Four of six margins (0.40, 0.72, 0.28, 0.25) are smaller than the paper's own CI half-widths (2.07-2.64 GSM8K, 1.22-1.35 MATH); only Qwen (+6.29, +2.05) is clearly larger. Multi-seed launchers exist (`RW/submit_math_gsm8k_multiseed.sh:7-8`) but only seed 2424 is reported. (`L0_read.md`, `L1_code.md`)
  - `paper_code_mismatch`: confirmed. LoRA is r4/a8/len 256 in code vs r16/32/512 in the paper (`RW/model_presets.sh:11-13`); ScaleBiO outer LR is 1.0 for Llama/Gemma vs the stated 0.1 (`RW/submit_iterative_longbudget_seed2424.sh:30`); Llama/Gemma branch noise 1e-5 not found. (`L1_code.md`)
  - `selective_reporting`: confirmed. No launcher with the main-table N = 4 configuration; no 12 h or 15 h budget anywhere in the repo. N = 4 is the best of N ∈ {2, 4, 8} (N = 8 falls below HG-baseline), with no record that N = 4 was fixed before test evaluation. (`L0_read.md`, `L1_code.md`)
  - `unequal_tuning`: confirmed. Four HG sweep scripts vs one fixed ScaleBiO config; different optimizers and LRs per method. (`L1_code.md`)
  - `weak_baseline`: confirmed, as disclosed. LESS/RHO-LOSS are "simplified internal approximations"; the RHO-LOSS reference model is the target model (`RW/model_presets.sh:10`). (`L1_code.md`)
  - `hardware_dependence`: open. Wall-clock matched; at 9 h on Qwen, ScaleBiO takes 13,804 outer steps vs 3,754 for HG-MS (`tab:llm-budget-sensitivity-qwen`). (`L0_read.md`)
  - `data_leakage`: cleared for GSM8K/MATH test items (validation uses train splits only, EMRD:50-51; test splits loaded only for evaluation, EMRD:506-515). Open for third-party sources. (`L1_code.md`)
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | GSM8K, HG-MS vs best other (Llama / Qwen / Gemma) | 74.85 vs 74.45 / 82.03 vs 75.74 / 80.86 vs 80.14 | not run | `tab:llm-realworld-math` (`L0_read.md`) |
  | MATH, HG-MS vs best other (Llama / Qwen / Gemma) | 30.86 vs 30.58 / 38.98 vs 36.93 / 38.48 vs 38.23 | not run | `tab:llm-realworld-math` (`L0_read.md`) |
- **Verdict:** not tested, no strength (L2/L3 not run)
- **Where it holds:** not tested

### C3: Qwen2.5-32B, HG-MS beats ScaleBiO by 4.18 (GSM8K) / 2.03 (MATH)
- **Claim:** "In this large-model setting, \textsc{HG-MS} is strongest among the completed rows on both GSM8K and MATH, scoring \(92.58\%\) and \(53.32\%\), respectively; this improves over \textsc{ScaleBiO} by \(4.18\) points on GSM8K and \(2.03\) points on MATH." (Section 5.2, `main.tex:1181`; Table `tab:llm-realworld-math-large` (a); from `L0_read.md`)
- **Compared against:** Uniform, ScaleBiO, HG-baseline (RHO-LOSS and LESS "OOM"); fixed 15 h reweighting budget; one H100; single seed (*inferred*) (`main.tex:1180-1181`, `Appendix_neurips.tex:4390`; from `L0_read.md`)
- **Concerns:**
  - `paper_code_mismatch`: confirmed. The 32B launcher sets 9 h (not 15 h), LR 1e-5/0.05 for all methods (not 0.03/8e-6 vs 0.05/5e-5), alpha 10 (not 100), GSM8K+MATH validation (not GSM8K-only) and LoRA r8/len 768 (not r16/512) (`RW/submit_large_qwen25_32b_math_table5.sh:37-47, :83, :114, :128-129`). The paper's 32B mixture table disagrees with `RW/results_summary.md:100-102`, and "MathInteract" is not a source in the code. (`L1_code.md`)
  - `hardware_dependence`: confirmed. 32B FSDP launchers use 4-8 GPUs and stop by epochs/steps, not by 15 h (`T3/run_faithful_scalebio_math_fsdp.sbatch:5, :12`), against "one H100" in the paper. (`L1_code.md`)
  - `weak_baseline`: open. The HG-MS and ScaleBiO rows appear to be 7B 9 h mixtures transferred to 32B (`RW/submit_large_qwen25_32b_math_table5.sh:14, :73-77`; `T3/submit_large_qwen25_32b_fsdp_final_table5.sh:7`) (*inferred*); the `hg_ms_transfer` path uses a `--method` value the script does not accept (EMR:52). (`L1_code.md`)
  - `weak_statistics`: open. Single seed; the MATH margin (+2.03) is within about 1.5 of the paper's stated half-widths (1.37-1.39). (`L0_read.md`)
  - `selective_reporting`: open. Two of five baselines are OOM, leaving two competitors besides Uniform. (`L0_read.md`)
  - `code_elsewhere`: open. The large-run path refers to `/scratch/...` metrics files not in the repo. (`L1_code.md`)
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | GSM8K, HG-MS / ScaleBiO / HG-baseline / Uniform | 92.58 / 88.4 / 86.81 / 78.19 | not run | `tab:llm-realworld-math-large` (`L0_read.md`) |
  | MATH, HG-MS / ScaleBiO / HG-baseline / Uniform | 53.32 / 51.29 / 46.82 / 43.30 | not run | `tab:llm-realworld-math-large` (`L0_read.md`) |
- **Verdict:** not tested, no strength (L2/L3 not run)
- **Where it holds:** not tested

### C4: MT-Bench, HG-MS "competitive or best"
- **Claim:** "\textsc{HG-MS} is best on \texttt{Qwen-2-7B} ($6.92$) and \texttt{Gemma-2-9B} ($8.30$), while \textsc{ScaleBiO} is best on \texttt{Llama-3-8B} ($7.36$). The Llama gap is small ($7.33$ for \textsc{HG-MS}), thus, the table provides matched-budget evidence that explicit minima selection remains competitive in instruction-following source reweighting." (Section 5.2, `main.tex:1185`; Table `tab:llm-realworld-instr-mtbench` (b); from `L0_read.md`)
- **Compared against:** Uniform, RHO-LOSS, LESS, ScaleBiO, HG-baseline in the authors' adapted pipeline; 18-source portfolio; 9/12/15 h budgets; 80 MT-Bench questions judged by GPT-4o; seed 2424 (`Appendix_neurips.tex:4574-4582`; from `L0_read.md`)
- **Concerns:**
  - `weak_statistics`: confirmed. Single seed; winning margins (Qwen +0.12 over LESS 6.80, Gemma +0.01 over RHO-LOSS 8.29, Llama −0.03) are far below the paper's own bootstrap half-widths of 0.30-0.50. The judge's primary call sets no temperature (`RW/mt_bench_eval.py:375-379`), against the stated temperature 0. (`L0_read.md`, `L1_code.md`)
  - `unequal_tuning`: confirmed. About 42 HG-MS configs plus 8 focus profiles vs 2 for HG-baseline, 1 for LESS and 0 for ScaleBiO/RHO-LOSS (`RW/submit_instruction_hg_sweep.sh:68-78`, `RW/submit_instruction_hgms_focus_sweep.sh:45-128`); outer LRs 0.01 / 0.05 / 10.0. (`L1_code.md`)
  - `paper_code_mismatch`: confirmed. Default budget is 1,004 s, not 9-15 h (`RW/submit_instruction_mtbench_table2.sh:31`); iterative methods on Llama/Gemma use r2/a8/len 128 (`:308-311`). (`L1_code.md`)
  - `weak_baseline`: confirmed, as disclosed (adapted reproductions). (`L1_code.md`)
  - `data_leakage`: open. Overlap of the MT-Bench tuning split with the 80 test questions not checked. (`L1_code.md`)
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | MT-Bench, HG-MS vs best other (Qwen / Gemma / Llama) | 6.92 vs 6.80 / 8.30 vs 8.29 / 7.33 vs 7.36 | not run | `tab:llm-realworld-instr-mtbench` (`L0_read.md`) |
- **Verdict:** not tested, no strength (L2/L3 not run)
- **Where it holds:** not tested

### C5: GPT-2 two-source reweighting, HG-MS best test loss
- **Claim:** "On denoising, all reweighting methods improve over \textsc{Uniform}; \textsc{HG-MS} gives the best test loss and the best clean/noisy recovery. On multilingual training, \textsc{HG-MS} gives the best validation and test losses, while \textsc{ScaleBiO} is closest to the nominal source ratio." (Section 5.1, `main.tex:1047-1049`; Table `tab:llm-controlled`; from `L0_read.md`)
- **Compared against:** Uniform, ScaleBiO, HG-baseline; GPT-2 124M, full-parameter; configs from a method-specific pilot grid on validation loss (`Appendix_neurips.tex:4370-4372`; from `L0_read.md`)
- **Concerns:**
  - `weak_statistics`: confirmed. Single seed 2424 (`CTL/run_small_scale_reweight.sbatch:22`), no variance reported, test-loss margins 0.006-0.017 nats. (`L0_read.md`, `L1_code.md`)
  - `paper_code_mismatch`: confirmed. Multilingual HG-MS uses 4 branches, not the stated 2 (`CTL/submit_controlled_hg_tuning.sh:30`). (`L1_code.md`)
  - `unequal_tuning`: confirmed. 3 HG-MS configs per task, 1 HG-baseline, 0 ScaleBiO (`CTL/submit_controlled_hg_tuning.sh`). (`L1_code.md`)
  - `unstated_cost`: cleared for the HG pair (HG-baseline gets the same 8 inner steps and LRs, `CTL/submit_controlled_hg_tuning.sh:27, :39`); open for ScaleBiO/Uniform. (`L1_code.md`)
  - `selective_reporting`: open. On denoising ScaleBiO has the best validation loss (2.336 vs 2.403); on multilingual HG-MS has the worst source-ratio recovery (0.172). (`L0_read.md`)
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Denoising test loss, HG-MS / ScaleBiO / HG-baseline | 2.437 / 2.443 / 2.454 | not run | `tab:llm-controlled` (`L0_read.md`) |
  | Multilingual test loss, HG-MS / HG-baseline / ScaleBiO | 2.298 / 2.307 / 2.371 | not run | `tab:llm-controlled` (`L0_read.md`) |
- **Verdict:** not tested, no strength (L2/L3 not run)
- **Where it holds:** not tested

### C6: Unique optimistic selection gives a C¹ hyper-objective with a pseudoinverse hyper-gradient (theory)
- **Claim:** "Under the local \PLcirc\ condition, we show that if $\selectedminimizerset(\theta)=\{x^\star(\theta)\}$, then $F$ is continuously differentiable, even when $\calS(\theta)$ is non-singleton and non-convex. The resulting hyper-gradient admits an explicit pseudoinverse-based formula that strictly generalizes the classical singleton-minimizer formula." (Introduction, `main.tex:284`; Theorem `thm:F-diff-unique`, `main.tex:645-650`; from `L0_read.md`)
- **Compared against:** classical singleton-minimizer implicit differentiation and convex-lower-level results (`main.tex:267`; from `L0_read.md`)
- **Concerns:**
  - Proof not checked (outside L0-L3 tooling). (`L0_read.md`)
  - The experiments (C1-C5) run a heuristic version of HG-MS: a few SGD/AdamW branches instead of ULA samples (`main.tex:1010`), one SGD update per branch in the LLM runs (`main.tex:1212`). The empirical claims do not test the analysed algorithm. (`L0_read.md`)
  - No code for this claim (`L1_code.md`).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Toy instance, eq. `eq:hg_formula` vs finite difference of F | formula holds under assumptions | not run | `L0_read.md` |
- **Verdict:** not tested, no strength (theory; no check run)
- **Where it holds:** not tested

## 3. Paper vs code
Differences that matter, from `L1_code.md` (paths relative to `papers/2605.09209/code/`; `DHC/` = `data_hyper_cleaning/code/`, `RW/` = `LLM_paper_qwen25/real_world/`, `CTL/` = `LLM_paper_qwen25/controlled/`, `T3/` = `LLM_paper_qwen25/table3_handoff/`, `EMR` = `RW/exact_math_reasoning.py`).

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C1 | Train / val / test sizes | 5,000 / **500** / 10,000 | `split_data(mnist, 5000, 100, 10000)`: **100** validation points in all five methods (DHC/ITD_baseline.py:228; DHC/ITD_minima_selection.py:605) | **no** |
| C1 | HG-MS optimiser family | "selected by the validation-loss pilot sweep" | backend default `"adamw"` (DHC/run_all_algorithms.py:341); no pilot-sweep script | sweep **not in code** |
| C1 | HG-MS branch initialisation | "no parameter initialization noise" | each branch starts from its own random init (`seed + 1000 + i`, DHC/ITD_minima_selection.py:708-723), persistent chains | partly |
| C1 | HG-MS selection rule | smallest clean validation loss | argmin gated by ≥ 0.01 and ≥ 1.96·SE improvement (DHC/ITD_minima_selection.py:391-432) | partly |
| C1 | HG-MS upper LR schedule | cosine from 0.1 to 0.01 | cosine over `--outer-iterations` (DHC/ITD_minima_selection.py:453-459); at ~312 steps LR is ≈0.080-0.100, never 0.01 (*inferred*) | **no** in practice |
| C1 | Launcher for ρ = 0.4/0.6, 60 s | not stated | none in repo (data_hyper_cleaning/run_data_hyper_cleaning_gpu.sbatch:48-62 defaults to ρ = 0.8, no budget) | **missing** |
| C1 | Reported value | accuracy at a fixed budget | last-point file and a best-so-far **test** accuracy file both written (DHC/run_all_algorithms.py:624-640, :656-710) | likely yes (*inferred*) |
| C2 | Backbones | Llama-3-8B, Qwen-2-7B, Gemma-2-9B | Instruct/-it checkpoints (RW/model_presets.sh:9, :25, :41) | partly |
| C2 | LoRA rank / scaling / max length | 16 / 32 / 512 | 4 / 8 / 256 (RW/model_presets.sh:11-13, :27-29, :43-45) | **no** |
| C2 | HG-MS N, outer/lower LR | N = 4; Adam 0.05; 1e-5 | no launcher with N = 4 at these settings; long-budget launcher uses HG-MS outer LR 10.0, N = 2 (RW/submit_iterative_longbudget_seed2424.sh:33-42) | **launcher missing** |
| C2 | ScaleBiO outer LR | 1.0 (Qwen), 0.1 (Llama/Gemma) | 1.0 for all (RW/submit_iterative_longbudget_seed2424.sh:29-30) | **no** for Llama/Gemma |
| C2 | Branch noise Llama/Gemma | 1e-5 | `BRANCH_NOISE_STD=0` in Llama sweeps (RW/submit_llama3_hgms_tuning.sh:48) | not found |
| C2 | Budgets | 9 h / 12 h / 15 h | only 9 h (`32400`) in a launcher; no `43200`/`54000` in the repo | **12 h / 15 h missing** |
| C3 | Model | Qwen2.5-32B | `Qwen/Qwen2.5-32B-Instruct` (RW/submit_large_qwen25_32b_math_table5.sh:12) | partly |
| C3 | Budget | 15 h | 9 h (`32400`) (RW/submit_large_qwen25_32b_math_table5.sh:41) | **no** |
| C3 | Outer / lower LR | HG 0.03 / 8e-6; ScaleBiO 0.05 / 5e-5 | 0.05 / 1e-5 for every method (:128-129) | **no** |
| C3 | scalebio_alpha | 100 | 10.0 (:83) | **no** |
| C3 | Validation | GSM8K-only | `gsm8k+math` train splits (:114) | **no** |
| C3 | LoRA / max length | r16, 512 | r8 / a16 / 768 (:37, :46-47) | **no** |
| C3 | "HG-MS" row origin | 32B reweighting for 15 h | `hg_ms_transfer` re-uses the Qwen-2-7B 9 h mixture (:14, :73-77); T3 final-table launcher defaults to transferred mixtures (T3/submit_large_qwen25_32b_fsdp_final_table5.sh:7, :12-13) | **unclear** |
| C3 | Hardware | one H100 | 4-8 GPUs, FSDP, stop by epochs/steps (T3/run_faithful_scalebio_math_fsdp.sbatch:5, :12) | **no** |
| C3 | Mixture table | lists "MathInteract" | 32B mixtures identical to 7B ones (RW/results_summary.md:78-102); no such source (EMRD:26-37) | **no** |
| C4 | Budget | 9 / 12 / 15 h | 1,004 s default (RW/submit_instruction_mtbench_table2.sh:31) | **no** |
| C4 | LoRA / max length | r4, a8, 256 | iterative methods on Llama/Gemma r2/a8/128 (:308-311) | partly |
| C4 | Judge temperature | 0 | not sent on the primary path (RW/mt_bench_eval.py:375-379) | **no** |
| C5 | Default config | SGD, batch 64, 1 inner step, LR 1e-5, outer 1e-2 | grid launcher overrides: batch 16, LR 5e-4, outer 0.1, HG inner 4 (CTL/submit_small_scale_tasks.sh:15-24, :37-41) | partly |
| C5 | Multilingual HG-MS branches | 2 | `M_BRANCHES=4` (CTL/submit_controlled_hg_tuning.sh:30) | **no** |

The repo tracks no raw outputs or logs (`.gitignore:1-26`), so no reported number can be checked against a saved run file.

## 4. Reproduction
Not run.

## 5. Not tested
- **All claims (C1-C6):** L2 (reproduction) and L3 (pre-registered test) were not run, so every verdict is "not tested".
- **C1:** the suggested next step. L1 estimates ~40 min on one H100 and lists what L2 should settle: which summary file (last-point or best-so-far test) matches the table, which `--outer-iterations` reproduces 86.98 / 80.08, the paired per-seed difference, and the effect of the 100-point validation set. Proposed L3 tests: a selection-only ablation (`--hgms-m-candidates 1 --no-hgms-include-base-candidate`), an HG-baseline retuned on the HG-MS grid, and an outer-step-matched run. This Mac has no CUDA. (`L1_code.md`)
- **C2-C4:** not recommended for reruns. Launchers for the reported settings are missing, the 32B rows may be transferred 7B mixtures, and a rerun would cost hundreds of GPU-hours on guessed configurations. L1 recommends asking the authors for the exact launchers and saved per-question outputs, which would allow McNemar tests (C2/C3) and a paired bootstrap (C4). (`L1_code.md`)
- **C5:** runnable in a few GPU-hours, but a weak, single-seed claim; a 3-seed L2 is optional. (`L1_code.md`)
- **C6:** theory; a proof check is outside L0-L3 tooling. A numerical check on a toy instance is described in `L0_read.md` but was not run.

## 6. How to rerun
- Audit: `./audit.sh 2605.09209 --level L1` (L0 and L1 done); `./audit.sh 2605.09209 --level L2` to continue
- Test: no L3 test
- Environment: none (no `papers/2605.09209/work/` project was created; nothing was run)

## 7. Provenance
- Paper: LaTeX source in `papers/2605.09209/paper/src/` (`main.tex`, `Section_Convergence_HG_MS_Neurips.tex`, `Appendix_neurips.tex`), arXiv 2605.09209; version and fetch date not recorded in the level files
- Code: https://github.com/msmasiha1997/Experiment_HG_MS_paper, commit dd3e6bde7babc28b6122f7186aad180a019bca8d (2026-05-06)
- Logs: `papers/2605.09209/logs/`
