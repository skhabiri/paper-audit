# Audit report: Select-then-differentiate: Solving Bilevel Optimization with Manifold Lower-level Solution Sets

**Paper:** Saeed Masiha, Zebang Shen, Negar Kiyavash, Niao He (EPFL; ETH Zürich), NeurIPS 2026 style preprint, May 2026 (*inferred* from the ID), arXiv 2605.09209 · **Code:** https://github.com/msmasiha1997/Experiment_HG_MS_paper at dd3e6bde7babc28b6122f7186aad180a019bca8d · **Audited:** 2026-12-13
**Deepest level reached:** L3 test

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: MNIST hyper-cleaning, HG-MS beats HG-baseline (ρ = 0.4, 0.6) (focus) | holds | Strong by the written rule, but the strength bar is cleared by only 0.40 at ρ = 0.4. At matched outer steps the gap is smaller than the paper's 60 s gap (3.28 vs 5.76 at ρ = 0.4). Open: HG-baseline differs from HG-MS in five ways besides selection, so the gain is not shown to come from selection; validation set is 100 points in code, not the stated 500; undescribed selection gate; no launcher for the 60 s runs | L3 |
| C2: HG-MS best on every GSM8K/MATH column for three 7-9B models | not tested | Single seed; 4 of 6 margins smaller than the paper's own eval CI half-widths; LoRA settings, ScaleBiO LRs and 12 h/15 h budgets in the paper match no launcher; N = 4 is the best of N ∈ {2, 4, 8}; HG-MS tuned far more than baselines; baselines are simplified in-house versions | L1 |
| C3: Qwen2.5-32B, HG-MS beats ScaleBiO by 4.18 (GSM8K) / 2.03 (MATH) | not tested | Single seed; 32B launcher differs from the paper on budget, LRs, alpha, validation set, LoRA and GPU count (4-8 GPUs, not one H100); HG-MS/ScaleBiO rows may be 7B mixtures transferred to 32B; 2 of 5 baselines OOM | L1 |
| C4: MT-Bench, HG-MS "competitive or best" | not tested | Single seed; every winning margin (≤ 0.12) is far below the paper's own 0.30-0.50 half-widths; outer LRs span 0.01-10.0; ~42 HG-MS configs tuned vs 0-2 for others; default budget in code is 1,004 s, not 9-15 h; judge temperature not set on the primary path | L1 |
| C5: GPT-2 two-source reweighting, HG-MS best test loss | not tested | Single seed, no variance; margins 0.006-0.017 nats; code uses 4 branches vs the stated 2; HG-MS tuned on 3 configs vs 0 for ScaleBiO | L1 |
| C6: Unique optimistic selection gives a C¹ hyper-objective with a pseudoinverse hyper-gradient (theory) | not tested | Proof not checked; the experiments run a heuristic (few SGD/AdamW branches), not the analysed algorithm | L1 |

The paper proposes HG-MS, a bilevel method that runs several lower-level solutions and picks the best one before
taking a hyper-gradient, and claims it beats a no-selection baseline on MNIST label-noise cleaning and LLM
data-reweighting benchmarks. On MNIST (C1), the authors' code reproduced the paper's numbers, and a pre-registered
test at an equal number of outer steps found HG-MS still ahead on all 10 paired seeds, so the claim holds there,
though the gap is smaller than in the paper's 60 s comparison and the test does not show the gain comes from the
selection step itself. The LLM claims (C2-C5) were only read, not run: code settings often differ from the paper,
launchers are missing, and most results are single-seed with margins inside the paper's own error bars.

## 2. Claims
### C1: MNIST hyper-cleaning, HG-MS beats HG-baseline (ρ = 0.4, 0.6)
- **Claim:** "Mean $\pm$ 95\% CI accuracies (in \%) at a fixed wall-clock budget per algorithm: 60s for $\rho\in\{0.4,0.6\}$ (5 runs each), and 120s for $\rho=0.8$ (5 runs)." HG-MS test 86.98 ± 1.02 vs HG-baseline 81.22 ± 1.45 (ρ = 0.4); 80.08 ± 2.52 vs 73.09 ± 4.86 (ρ = 0.6) (Appendix, Table `tab:dhc-acc`, `Appendix_neurips.tex:3791-3812`; from `L0_read.md`)
- **Compared against:** HG-baseline: differentiable AdamW unroll, 20 inner steps, lower LR 5e-3, upper AdamW LR 0.1; MNIST, 784→300→10 sigmoid MLP, 5,000 train / 500 val / 10,000 test, 60 s per method on one H100, 5 runs (`Appendix_neurips.tex:3739-3787`; from `L0_read.md`)
- **Concerns:**
  - `hardware_dependence`: tested in L3; does not break the claim. The paper's budget is wall-clock (`DHC/ITD_baseline.py:310-315`), with per-step evaluation inside the timed loop (`DHC/run_all_algorithms.py:527, :591`) (`L1_code.md`). Our H100 PCIe ran ~47 HG-MS and ~270 HG-baseline steps in 60 s vs the paper's 312 and 1,191, yet accuracies matched (`L2_reproduce.md` Notes 1). At 300 matched outer steps HG-MS still wins on all 10 paired seeds (`results/20261213T191142Z_full/L3_pairs.csv`). The gap is smaller than at 60 s, by about 2.5 points at ρ = 0.4 and 1.3 at ρ = 0.6 (`L3_test.md`). An HG-MS step costs ~6.7× more GPU time, so matching steps is not matching compute (`L3_test.md`).
  - `unequal_tuning`: confirmed, open. HG-baseline differs from HG-MS in five ways: hyper-gradient estimator (unroll vs implicit CG), lower LR (5e-3 vs 2e-2), lower batch (full vs 256), upper LR schedule (constant vs cosine) and number of trajectories (1 vs 8). The "pilot sweep" has no script in the repo. (`L1_code.md`) The L3 test did not separate selection from these differences (`L3_test.md`).
  - `paper_code_mismatch`: confirmed. The validation set is 100 points, not 500, for every method (`DHC/ITD_baseline.py:228`, `DHC/ITD_minima_selection.py:605`). The selection step has a gate the paper does not describe (≥ 0.01 and ≥ 1.96·SE improvement, `DHC/ITD_minima_selection.py:391-432`). Branches start from independent random inits (`:708-723`). (`L1_code.md`) L2 ran the code as is and matched the paper, which suggests the paper's numbers came from the 100-point path (*inferred*, `L2_reproduce.md` Notes 4). In 60 s the cosine upper LR stays ≈0.1 and never reaches the stated 0.01 (`L2_reproduce.md` Notes 3); in the 300-step L3 test it does decay to 0.01 (`L3_test.md`).
  - `selective_reporting`: confirmed. No launcher exists for the ρ = 0.4/0.6, 60 s runs, and no raw outputs are tracked (`.gitignore:1-26`) (`L1_code.md`). L2 rebuilt the command and still matched (`L2_reproduce.md`).
  - `weak_statistics`: cleared for the sign of the gap. The paper gives only unpaired 5-run t-intervals, which overlap at ρ = 0.6 (`L0_read.md`). Runs share seeds, and the paired differences have CIs that exclude 0 at both ρ in L2 (`results/L2_summary.csv`) and L3 (`results/20261213T191142Z_full/L3_pairs.csv`).
  - `data_leakage`: cleared. The split is disjoint slices of one permutation (`DHC/ITD_baseline.py:78-86`, `L1_code.md`). The table matches the value-at-60 s file, not the best-so-far *test* file (`L2_reproduce.md` Notes 2). Side note, not tested: on the best-so-far metric the HG-MS lead shrinks to +0.6 (ρ = 0.4) and +0.3 (ρ = 0.6).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | L2: ρ = 0.4, 60 s, test acc. HG-MS / HG-baseline, outer-it 1000 | 86.98 ± 1.02 / 81.22 ± 1.45 | 87.76 ± 1.94 / 82.47 ± 1.59 | `results/L2_rho0p4_oi1000/summary_last_time_mean_ci.csv` |
  | L2: ρ = 0.4, 60 s, test acc. HG-MS / HG-baseline, outer-it 30000 | 86.98 ± 1.02 / 81.22 ± 1.45 | 86.45 ± 1.94 / 82.27 ± 1.72 | `results/L2_rho0p4_oi30000/summary_last_time_mean_ci.csv` |
  | L2: ρ = 0.6, 60 s, test acc. HG-MS / HG-baseline, outer-it 1000 | 80.08 ± 2.52 / 73.09 ± 4.86 | 79.67 ± 3.38 / 73.46 ± 1.98 | `results/L2_rho0p6_oi1000/summary_last_time_mean_ci.csv` |
  | L2: ρ = 0.6, 60 s, test acc. HG-MS / HG-baseline, outer-it 30000 | 80.08 ± 2.52 / 73.09 ± 4.86 | 80.51 ± 1.26 / 73.85 ± 1.55 | `results/L2_rho0p6_oi30000/summary_last_time_mean_ci.csv` |
  | L2: ρ = 0.4, paired gap at 60 s (oi 1000 / 30000) | 5.76 (from table means) | 5.28 ± 1.69 / 4.18 ± 0.72 | `results/L2_summary.csv` |
  | L2: ρ = 0.6, paired gap at 60 s (oi 1000 / 30000) | 6.99 (from table means) | 6.21 ± 3.04 / 6.66 ± 2.66 | `results/L2_summary.csv` |
  | L3: ρ = 0.4, 300 steps, test acc. HG-MS / HG-baseline | 86.98 ± 1.02 / 81.22 ± 1.45 (60 s) | 85.58 ± 2.19 / 82.31 ± 1.75 | `results/20261213T191142Z_full/VERDICT.txt` |
  | L3: ρ = 0.4, 300 steps, paired gap | 5.76 (60 s) | 3.28, 95% CI [1.79, 4.76]; per seed 3.37 3.06 5.09 3.12 1.74 | `results/20261213T191142Z_full/L3_pairs.csv` |
  | L3: ρ = 0.6, 300 steps, test acc. HG-MS / HG-baseline | 80.08 ± 2.52 / 73.09 ± 4.86 (60 s) | 79.26 ± 2.67 / 73.60 ± 1.68 | `results/20261213T191142Z_full/VERDICT.txt` |
  | L3: ρ = 0.6, 300 steps, paired gap | 6.99 (60 s) | 5.66, 95% CI [3.34, 7.98]; per seed 3.11 4.53 5.83 7.35 7.48 | `results/20261213T191142Z_full/L3_pairs.csv` |
- **Verdict:** holds, strong by the pre-registered rule (`VERDICT.txt`: "OVERALL: HOLDS (strong)"). Both 95% intervals exclude 0 with room (lower ends 1.79 and 3.34), and HG-MS wins on all 10 paired seeds. The "strong" label at ρ = 0.4 is thin: the mean gap of 3.28 clears the 2.88 bar by 0.40, less than the interval's half-width (1.49). At ρ = 0.6 it clears 3.50 by 2.16. (`L3_test.md`)
- **Where it holds:** MNIST hyper-cleaning, ρ = 0.4 and 0.6, the authors' configuration: at 60 s on an H100 (paper; reproduced in L2 on an H100 PCIe at ~47 vs ~270 steps, 20/20 paired seeds) and at 300 matched outer steps (L3, 10/10 paired seeds). Not tested: ρ = 0.8, other budgets or step counts, a retuned baseline, or HG-MS without selection.

### C2: HG-MS best on every GSM8K/MATH column for three 7-9B models
- **Claim:** "Under these budgets, \textsc{HG-MS} improves over \textsc{HG-baseline} and is best in every reported GSM8K and MATH column." (Section 5.2, `main.tex:1132`; Table `tab:llm-realworld-math`, `main.tex:1110-1131`; from `L0_read.md`)
- **Compared against:** Uniform, RHO-LOSS, LESS, ScaleBiO, HG-baseline, as "adapted single-H100 LoRA reproductions" in the authors' pipeline; wall-clock matched 9 h (Qwen-2-7B), 12 h (Llama-3-8B), 15 h (Gemma-2-9B); seed 2424; full GSM8K/MATH test sets (`Appendix_neurips.tex:4390, 4398`; from `L0_read.md`)
- **Concerns:**
  - `weak_statistics`: confirmed. Single seed (`RW/run_exact_math_reasoning.sbatch:29`). Four of six margins (0.40, 0.72, 0.28, 0.25) are smaller than the paper's own CI half-widths (2.07-2.64 GSM8K, 1.22-1.35 MATH). Only Qwen (+6.29, +2.05) is clearly larger. Multi-seed launchers exist (`RW/submit_math_gsm8k_multiseed.sh:7-8`) but only seed 2424 is reported. (`L0_read.md`, `L1_code.md`)
  - `paper_code_mismatch`: confirmed. LoRA is r4/a8/len 256 in code vs r16/32/512 in the paper (`RW/model_presets.sh:11-13`). ScaleBiO outer LR is 1.0 for Llama/Gemma vs the stated 0.1 (`RW/submit_iterative_longbudget_seed2424.sh:30`). The Llama/Gemma branch noise of 1e-5 was not found. (`L1_code.md`)
  - `selective_reporting`: confirmed. No launcher has the main-table N = 4 configuration, and no 12 h or 15 h budget appears anywhere in the repo. N = 4 is the best of N ∈ {2, 4, 8} (N = 8 falls below HG-baseline), and nothing shows N = 4 was fixed before test evaluation. (`L0_read.md`, `L1_code.md`)
  - `unequal_tuning`: confirmed. Four HG sweep scripts vs one fixed ScaleBiO config; different optimizers and LRs per method. (`L1_code.md`)
  - `weak_baseline`: confirmed, as the paper discloses. LESS/RHO-LOSS are "simplified internal approximations", and the RHO-LOSS reference model is the target model (`RW/model_presets.sh:10`). (`L1_code.md`)
  - `hardware_dependence`: open. Wall-clock matched. At 9 h on Qwen, ScaleBiO takes 13,804 outer steps vs 3,754 for HG-MS (`tab:llm-budget-sensitivity-qwen`). (`L0_read.md`)
  - `data_leakage`: cleared for GSM8K/MATH test items. Validation uses train splits only (EMRD:50-51), and test splits are loaded only for evaluation (EMRD:506-515). Open for third-party sources. (`L1_code.md`)
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | GSM8K, HG-MS vs best other (Llama / Qwen / Gemma) | 74.85 vs 74.45 / 82.03 vs 75.74 / 80.86 vs 80.14 | not run | `tab:llm-realworld-math` (`L0_read.md`) |
  | MATH, HG-MS vs best other (Llama / Qwen / Gemma) | 30.86 vs 30.58 / 38.98 vs 36.93 / 38.48 vs 38.23 | not run | `tab:llm-realworld-math` (`L0_read.md`) |
- **Verdict:** not tested, no strength (no L2/L3 run for this claim)
- **Where it holds:** not tested

### C3: Qwen2.5-32B, HG-MS beats ScaleBiO by 4.18 (GSM8K) / 2.03 (MATH)
- **Claim:** "In this large-model setting, \textsc{HG-MS} is strongest among the completed rows on both GSM8K and MATH, scoring \(92.58\%\) and \(53.32\%\), respectively; this improves over \textsc{ScaleBiO} by \(4.18\) points on GSM8K and \(2.03\) points on MATH." (Section 5.2, `main.tex:1181`; Table `tab:llm-realworld-math-large` (a); from `L0_read.md`)
- **Compared against:** Uniform, ScaleBiO, HG-baseline (RHO-LOSS and LESS "OOM"); fixed 15 h reweighting budget; one H100; single seed (*inferred*) (`main.tex:1180-1181`, `Appendix_neurips.tex:4390`; from `L0_read.md`)
- **Concerns:**
  - `paper_code_mismatch`: confirmed. The 32B launcher differs from the paper on five settings (`RW/submit_large_qwen25_32b_math_table5.sh:37-47, :83, :114, :128-129`): 9 h budget (not 15 h); LR 1e-5/0.05 for all methods (not 0.03/8e-6 vs 0.05/5e-5); alpha 10 (not 100); GSM8K+MATH validation (not GSM8K-only); LoRA r8/len 768 (not r16/512). The paper's 32B mixture table disagrees with `RW/results_summary.md:100-102`, and "MathInteract" is not a source in the code. (`L1_code.md`)
  - `hardware_dependence`: confirmed. The 32B FSDP launchers use 4-8 GPUs and stop by epochs/steps, not by 15 h (`T3/run_faithful_scalebio_math_fsdp.sbatch:5, :12`). The paper says "one H100". (`L1_code.md`)
  - `weak_baseline`: open. The HG-MS and ScaleBiO rows appear to be 7B 9 h mixtures transferred to 32B (`RW/submit_large_qwen25_32b_math_table5.sh:14, :73-77`; `T3/submit_large_qwen25_32b_fsdp_final_table5.sh:7`) (*inferred*). The `hg_ms_transfer` path uses a `--method` value the script does not accept (EMR:52). (`L1_code.md`)
  - `weak_statistics`: open. Single seed. The MATH margin (+2.03) is within about 1.5 of the paper's stated half-widths (1.37-1.39). (`L0_read.md`)
  - `selective_reporting`: open. Two of five baselines are OOM, leaving two competitors besides Uniform. (`L0_read.md`)
  - `code_elsewhere`: open. The large-run path refers to `/scratch/...` metrics files not in the repo. (`L1_code.md`)
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | GSM8K, HG-MS / ScaleBiO / HG-baseline / Uniform | 92.58 / 88.4 / 86.81 / 78.19 | not run | `tab:llm-realworld-math-large` (`L0_read.md`) |
  | MATH, HG-MS / ScaleBiO / HG-baseline / Uniform | 53.32 / 51.29 / 46.82 / 43.30 | not run | `tab:llm-realworld-math-large` (`L0_read.md`) |
- **Verdict:** not tested, no strength (no L2/L3 run for this claim)
- **Where it holds:** not tested

### C4: MT-Bench, HG-MS "competitive or best"
- **Claim:** "\textsc{HG-MS} is best on \texttt{Qwen-2-7B} ($6.92$) and \texttt{Gemma-2-9B} ($8.30$), while \textsc{ScaleBiO} is best on \texttt{Llama-3-8B} ($7.36$). The Llama gap is small ($7.33$ for \textsc{HG-MS}), thus, the table provides matched-budget evidence that explicit minima selection remains competitive in instruction-following source reweighting." (Section 5.2, `main.tex:1185`; Table `tab:llm-realworld-instr-mtbench` (b); from `L0_read.md`)
- **Compared against:** Uniform, RHO-LOSS, LESS, ScaleBiO, HG-baseline in the authors' adapted pipeline; 18-source portfolio; 9/12/15 h budgets; 80 MT-Bench questions judged by GPT-4o; seed 2424 (`Appendix_neurips.tex:4574-4582`; from `L0_read.md`)
- **Concerns:**
  - `weak_statistics`: confirmed. Single seed. The winning margins (Qwen +0.12 over LESS 6.80, Gemma +0.01 over RHO-LOSS 8.29, Llama −0.03) are far below the paper's own bootstrap half-widths of 0.30-0.50. The judge's primary call sets no temperature (`RW/mt_bench_eval.py:375-379`), though the paper states temperature 0. (`L0_read.md`, `L1_code.md`)
  - `unequal_tuning`: confirmed. About 42 HG-MS configs plus 8 focus profiles were tuned, vs 2 for HG-baseline, 1 for LESS and 0 for ScaleBiO/RHO-LOSS (`RW/submit_instruction_hg_sweep.sh:68-78`, `RW/submit_instruction_hgms_focus_sweep.sh:45-128`). Outer LRs are 0.01 / 0.05 / 10.0. (`L1_code.md`)
  - `paper_code_mismatch`: confirmed. The default budget is 1,004 s, not 9-15 h (`RW/submit_instruction_mtbench_table2.sh:31`). Iterative methods on Llama/Gemma use r2/a8/len 128 (`:308-311`). (`L1_code.md`)
  - `weak_baseline`: confirmed, as disclosed (adapted reproductions). (`L1_code.md`)
  - `data_leakage`: open. Overlap of the MT-Bench tuning split with the 80 test questions was not checked. (`L1_code.md`)
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | MT-Bench, HG-MS vs best other (Qwen / Gemma / Llama) | 6.92 vs 6.80 / 8.30 vs 8.29 / 7.33 vs 7.36 | not run | `tab:llm-realworld-instr-mtbench` (`L0_read.md`) |
- **Verdict:** not tested, no strength (no L2/L3 run for this claim)
- **Where it holds:** not tested

### C5: GPT-2 two-source reweighting, HG-MS best test loss
- **Claim:** "On denoising, all reweighting methods improve over \textsc{Uniform}; \textsc{HG-MS} gives the best test loss and the best clean/noisy recovery. On multilingual training, \textsc{HG-MS} gives the best validation and test losses, while \textsc{ScaleBiO} is closest to the nominal source ratio." (Section 5.1, `main.tex:1047-1049`; Table `tab:llm-controlled`; from `L0_read.md`)
- **Compared against:** Uniform, ScaleBiO, HG-baseline; GPT-2 124M, full-parameter; configs from a method-specific pilot grid on validation loss (`Appendix_neurips.tex:4370-4372`; from `L0_read.md`)
- **Concerns:**
  - `weak_statistics`: confirmed. Single seed 2424 (`CTL/run_small_scale_reweight.sbatch:22`), no variance reported, and test-loss margins of 0.006-0.017 nats. (`L0_read.md`, `L1_code.md`)
  - `paper_code_mismatch`: confirmed. Multilingual HG-MS uses 4 branches, not the stated 2 (`CTL/submit_controlled_hg_tuning.sh:30`). (`L1_code.md`)
  - `unequal_tuning`: confirmed. 3 HG-MS configs per task, 1 for HG-baseline, 0 for ScaleBiO (`CTL/submit_controlled_hg_tuning.sh`). (`L1_code.md`)
  - `unstated_cost`: cleared for the HG pair: HG-baseline gets the same 8 inner steps and LRs (`CTL/submit_controlled_hg_tuning.sh:27, :39`). Open for ScaleBiO/Uniform. (`L1_code.md`)
  - `selective_reporting`: open. On denoising ScaleBiO has the best validation loss (2.336 vs 2.403). On multilingual HG-MS has the worst source-ratio recovery (0.172). (`L0_read.md`)
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Denoising test loss, HG-MS / ScaleBiO / HG-baseline | 2.437 / 2.443 / 2.454 | not run | `tab:llm-controlled` (`L0_read.md`) |
  | Multilingual test loss, HG-MS / HG-baseline / ScaleBiO | 2.298 / 2.307 / 2.371 | not run | `tab:llm-controlled` (`L0_read.md`) |
- **Verdict:** not tested, no strength (no L2/L3 run for this claim)
- **Where it holds:** not tested

### C6: Unique optimistic selection gives a C¹ hyper-objective with a pseudoinverse hyper-gradient (theory)
- **Claim:** "Under the local \PLcirc\ condition, we show that if $\selectedminimizerset(\theta)=\{x^\star(\theta)\}$, then $F$ is continuously differentiable, even when $\calS(\theta)$ is non-singleton and non-convex. The resulting hyper-gradient admits an explicit pseudoinverse-based formula that strictly generalizes the classical singleton-minimizer formula." (Introduction, `main.tex:284`; Theorem `thm:F-diff-unique`, `main.tex:645-650`; from `L0_read.md`)
- **Compared against:** classical singleton-minimizer implicit differentiation and convex-lower-level results (`main.tex:267`; from `L0_read.md`)
- **Concerns:**
  - Proof not checked (outside L0-L3 tooling). (`L0_read.md`)
  - The experiments (C1-C5) run a heuristic version of HG-MS: a few SGD/AdamW branches instead of ULA samples (`main.tex:1010`), and one SGD update per branch in the LLM runs (`main.tex:1212`). The empirical claims, including C1's L3 result, do not test the analysed algorithm. (`L0_read.md`)
  - No code for this claim (`L1_code.md`).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Toy instance, eq. `eq:hg_formula` vs finite difference of F | formula holds under assumptions | not run | `L0_read.md` |
- **Verdict:** not tested, no strength (theory; no check run)
- **Where it holds:** not tested

## 3. Paper vs code
Differences that matter, from `L1_code.md` (paths relative to `papers/2605.09209/code/`; `DHC/` = `data_hyper_cleaning/code/`, `RW/` = `LLM_paper_qwen25/real_world/`, `CTL/` = `LLM_paper_qwen25/controlled/`, `T3/` = `LLM_paper_qwen25/table3_handoff/`, `EMR` = `RW/exact_math_reasoning.py`, `EMRD` = `RW/exact_math_reasoning_data.py`).

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C1 | Train / val / test sizes | 5,000 / **500** / 10,000 | `split_data(mnist, 5000, 100, 10000)`: **100** validation points in all five methods (DHC/ITD_baseline.py:228; DHC/ITD_minima_selection.py:605) | **no** |
| C1 | HG-baseline vs HG-MS | HG-baseline as the no-selection comparison | differs in hyper-gradient estimator, lower LR, lower batch, upper LR schedule and number of trajectories (DHC/ITD_baseline.py:318-330 vs DHC/ITD_minima_selection.py:855-905) | **not selection-only** |
| C1 | HG-MS optimiser family | "selected by the validation-loss pilot sweep" | backend default `"adamw"` (DHC/run_all_algorithms.py:341); no pilot-sweep script | sweep **not in code** |
| C1 | HG-MS branch initialisation | "no parameter initialization noise" | each branch starts from its own random init (`seed + 1000 + i`, DHC/ITD_minima_selection.py:708-723), persistent chains | partly |
| C1 | HG-MS selection rule | smallest clean validation loss | argmin gated by ≥ 0.01 and ≥ 1.96·SE improvement (DHC/ITD_minima_selection.py:391-432) | partly |
| C1 | HG-MS upper LR schedule | cosine from 0.1 to 0.01 | cosine over `--outer-iterations` (DHC/ITD_minima_selection.py:453-459); never reaches 0.01 in 60 s | **no** in practice |
| C1 | Launcher for ρ = 0.4/0.6, 60 s | not stated | none in repo (data_hyper_cleaning/run_data_hyper_cleaning_gpu.sbatch:48-62 defaults to ρ = 0.8, no budget) | **missing** |
| C1 | Reported value | accuracy at a fixed budget | last-point file and a best-so-far **test** accuracy file both written (DHC/run_all_algorithms.py:624-640, :656-710) | yes (last-point; confirmed in L2) |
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

The repo tracks no raw outputs or logs (`.gitignore:1-26`), so no reported number can be checked against a saved run
file.

## 4. Reproduction
C1 only. The authors' code was run unchanged on 1× NVIDIA H100 PCIe 80 GB (RunPod), 5 runs per setting, seeds
2424-2428 shared by both methods. The command was rebuilt because no launcher exists. Test accuracy (%) is the mean ±
95% t half-width at the 60 s grid point. "Match" = |ours − paper| smaller than both half-widths. From `L2_reproduce.md`.

| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| C1 | HG-baseline, ρ=0.4, 60 s (outer-it 1000) | 81.22 ± 1.45 | 82.47 ± 1.59 | `results/L2_rho0p4_oi1000/summary_last_time_mean_ci.csv` | yes (+1.25) |
| C1 | HG-baseline, ρ=0.4, 60 s (outer-it 30000) | 81.22 ± 1.45 | 82.27 ± 1.72 | `results/L2_rho0p4_oi30000/summary_last_time_mean_ci.csv` | yes (+1.05) |
| C1 | HG-MS, ρ=0.4, 60 s, outer-it 1000 | 86.98 ± 1.02 | 87.76 ± 1.94 | `results/L2_rho0p4_oi1000/summary_last_time_mean_ci.csv` | yes (+0.78) |
| C1 | HG-MS, ρ=0.4, 60 s, outer-it 30000 | 86.98 ± 1.02 | 86.45 ± 1.94 | `results/L2_rho0p4_oi30000/summary_last_time_mean_ci.csv` | yes (−0.53) |
| C1 | HG-baseline, ρ=0.6, 60 s (outer-it 1000) | 73.09 ± 4.86 | 73.46 ± 1.98 | `results/L2_rho0p6_oi1000/summary_last_time_mean_ci.csv` | yes (+0.37) |
| C1 | HG-baseline, ρ=0.6, 60 s (outer-it 30000) | 73.09 ± 4.86 | 73.85 ± 1.55 | `results/L2_rho0p6_oi30000/summary_last_time_mean_ci.csv` | yes (+0.76) |
| C1 | HG-MS, ρ=0.6, 60 s, outer-it 1000 | 80.08 ± 2.52 | 79.67 ± 3.38 | `results/L2_rho0p6_oi1000/summary_last_time_mean_ci.csv` | yes (−0.41) |
| C1 | HG-MS, ρ=0.6, 60 s, outer-it 30000 | 80.08 ± 2.52 | 80.51 ± 1.26 | `results/L2_rho0p6_oi30000/summary_last_time_mean_ci.csv` | yes (+0.43) |
| C1 | Gap HG-MS − HG-baseline, ρ=0.4 | 5.76 (from table means) | paired 5.28 ± 1.69 (oi 1000); 4.18 ± 0.72 (oi 30000) | `results/L2_summary.csv` | yes; same sign, CI excludes 0 |
| C1 | Gap HG-MS − HG-baseline, ρ=0.6 | 6.99 (from table means) | paired 6.21 ± 3.04 (oi 1000); 6.66 ± 2.66 (oi 30000) | `results/L2_summary.csv` | yes; same sign, CI excludes 0 |
| C1 (context) | Train acc. (clean labels), ρ=0.4: HG-baseline / HG-MS | 79.69 ± 1.78 / 89.00 ± 1.60 | 80.72 ± 1.07 / 89.62 ± 1.96 (oi 1000) | `results/L2_rho0p4_oi1000/summary_last_time_mean_ci.csv` | yes |
| C1 (context) | Train acc., ρ=0.6: HG-baseline / HG-MS | 70.19 ± 7.56 / 81.12 ± 2.71 | 71.09 ± 2.21 / 80.81 ± 3.67 (oi 1000) | `results/L2_rho0p6_oi1000/summary_last_time_mean_ci.csv` | yes |
| C1 (context) | Outer steps in 60 s, ρ=0.4: HG-MS / HG-baseline | 312 (310-313) / 1,191 | 46.6 (46-48) / 273.6 (267-280) (oi 1000) | `results/L2_rho0p4_oi1000/finals_mean_std.csv`, `history_all_runs.csv` | **no** (6.7× / 4.4× fewer) |
| C1 (context) | Outer steps in 60 s, ρ=0.6: HG-MS / HG-baseline | 311 (310-312) / 1,200 | 47.0 (46-48) / 266.8 (257-272) (oi 1000) | `results/L2_rho0p6_oi1000/finals_mean_std.csv` | **no** (6.6× / 4.5× fewer) |

L2 verdict: reproduced, strong for the sign of the gap (HG-MS ahead on 20/20 paired seeds). Caveat: our pod ran 4-7×
fewer outer steps in 60 s than the paper reports, though the accuracies still match (*inferred* cause: CPU and
kernel-launch bound; `L2_reproduce.md` Notes 1). L3 then tested the step-count question directly (Section 2, C1).
No failed runs.

## 5. Not tested
- **C1, parts not tested:** whether the gain comes from the selection step itself. L1 proposed a selection-only
  ablation (`--hgms-m-candidates 1 --no-hgms-include-base-candidate`) and an HG-baseline retuned on the HG-MS grid;
  neither was run, because the L3 scope was one test (`L3_test.md`). Also not run: ρ = 0.8 (120 s), other step
  counts or budgets, a compute-matched comparison (an HG-MS step costs ~6.7× more GPU time), and the other C1
  baselines (V-PBGD, G-PBGD, IAPTT-GM; L2 and L3 used `--only-hg`).
- **C2-C4:** not run. Launchers for the reported settings are missing, the 32B rows may be transferred 7B mixtures,
  and a rerun would cost hundreds of GPU-hours on guessed configurations. L1 recommends asking the authors for the
  exact launchers and saved per-question outputs, which would allow McNemar tests (C2/C3) and a paired bootstrap
  (C4). (`L1_code.md`, `L3_test.md`)
- **C5:** runnable in a few GPU-hours, but a weak, single-seed claim with tiny margins; left out by scope.
  (`L1_code.md`, `L3_test.md`)
- **C6:** theory. A proof check is outside L0-L3 tooling. `L0_read.md` describes a numerical check on a toy
  instance, but it was not run.

## 6. How to rerun
- Audit: `./audit.sh 2605.09209 --level L3` (L0-L3 done)
- Test: `bash papers/2605.09209/work/run.sh quick` (CPU dry run, 3 steps, always inconclusive); the L3 test itself is `bash papers/2605.09209/work/run.sh full` on one CUDA GPU (~14 min on the H100 PCIe pod)
- Environment: uv project in `papers/2605.09209/work/` (`uv.lock` sha256 `cb20c2a6…704e`; Python 3.12.3, torch 2.7.1+cu126, torchvision 0.22.1+cu126); 1× NVIDIA H100 PCIe 80 GB on RunPod Community Cloud, Xeon Platinum 8352Y host (`logs/hardware_runpod_20261213T141448Z.txt`, `logs/hardware_runpod_20261213T191137Z.txt`); MNIST checked by sha256 (`work/data/MNIST_sha256.txt`)

## 7. Provenance
- Paper: LaTeX source in `papers/2605.09209/paper/src/` (`main.tex`, `Section_Convergence_HG_MS_Neurips.tex`, `Appendix_neurips.tex`), arXiv 2605.09209; version and fetch date not recorded in the level files
- Code: https://github.com/msmasiha1997/Experiment_HG_MS_paper, commit dd3e6bde7babc28b6122f7186aad180a019bca8d (2026-05-06)
- Logs: `papers/2605.09209/logs/` (L2 anchors: `L2_rho0p4_oi1000_20261213T141453Z.log`, `L2_rho0p6_oi1000_20261213T142507Z.log`, `L2_rho0p4_oi30000_20261213T143521Z.log`, `L2_rho0p6_oi30000_20261213T144534Z.log`; L3: `L3_full_driver_20261213T191137Z.log`, `L3_full_rho*_s*_*.log`, `L3_full_verdict_20261213T192525Z.log`, timing run `L3_timing_*`)
