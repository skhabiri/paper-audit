# L1 code audit: Select-then-differentiate: Solving Bilevel Optimization with Manifold Lower-level Solution Sets (2605.09209)

## Code
- Source: https://github.com/msmasiha1997/Experiment_HG_MS_paper, commit dd3e6bde7babc28b6122f7186aad180a019bca8d (2026-05-06, "Add Appendix F LLM audit summaries"), found via paper link (`Appendix_neurips.tex:3668-3670`).
- Paths below are relative to `papers/2605.09209/code/`. Abbreviations: `DHC/` = `data_hyper_cleaning/code/`, `RW/` = `LLM_paper_qwen25/real_world/`, `CTL/` = `LLM_paper_qwen25/controlled/`, `T3/` = `LLM_paper_qwen25/table3_handoff/`, `EMR` = `RW/exact_math_reasoning.py`, `EMRD` = `RW/exact_math_reasoning_data.py`.
- The repo tracks no raw outputs, logs or per-seed result files. `.gitignore:1-26` excludes `outputs/`, `*.out`, `*.log` and `data/`. Both `results_summary.md` files copy the numbers from the paper: "Current paper numbers from `Hyper_grad_paper/Minima_Selection/example_paper.tex`" (`data_hyper_cleaning/results_summary.md:3`). No reported number can be checked against a saved run file.
- C1 (the focus) was read line by line by me. C2-C5 were mapped by a sub-read of the LLM code. I re-checked these against the files myself: `RW/model_presets.sh:9-61`, `RW/submit_large_qwen25_32b_math_table5.sh`, `RW/submit_iterative_longbudget_seed2424.sh:1-45`, `LLM_paper_qwen25/requirements.txt`, EMR:52, and the absence of any 12h/15h budget. The other C2-C5 citations are from that sub-read and were not re-checked one by one.

## Paper vs code
| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C1 | Model | "2-layer sigmoid MLP … 784→300→10" | `sigmoid(X @ W1.t() + b1)` → linear, hidden=300 (DHC/ITD_baseline.py:99-103, :36; DHC/ITD_minima_selection.py:162-166) | yes |
| C1 | Data source | train, val and test all from the MNIST *training* split | `MNIST(..., train=True, ...)` (DHC/ITD_baseline.py:227; DHC/ITD_minima_selection.py:604) | yes |
| C1 | Train / val / test sizes | 5,000 / **500** / 10,000 | `split_data(mnist, 5000, 100, 10000)`: **100** validation points, in all five methods (DHC/ITD_baseline.py:228; DHC/ITD_minima_selection.py:605; DHC/V-PBGD.py:112; DHC/G-PBGD.py:102; DHC/IAPTT-GM.py:90) | **no** (val 100 vs 500) |
| C1 | Split overlap | not stated | one shuffled permutation cut into consecutive non-overlapping slices (DHC/ITD_baseline.py:78-86) | n/a (no overlap) |
| C1 | Label corruption | fraction ρ "uniformly at random" | `int(rho*n)` training points get a random *wrong* label (true label removed from choices) (DHC/ITD_baseline.py:57-66). Val/test keep clean labels | yes |
| C1 | Lower regularisation ω_dhc | 1e-4 | `itd_reg: 1e-4`, `itdms_reg: 1e-4` (DHC/run_all_algorithms.py:318, :362) | yes |
| C1 | "Train" column | not defined | accuracy on the 5,000 training points against their **clean** labels (`tr.clean_target`, DHC/ITD_baseline.py:252) | n/a (defines it) |
| C1 | HG-baseline lower solver | differentiable AdamW unroll, 20 steps, LR 5e-3, default betas, wd 0 | `inner_unroll_adamw(..., D_inner_gd=20, lr=0.005)`, betas 0.9/0.999, wd 0, full batch of 5,000, Adam moments reset every outer step (DHC/ITD_baseline.py:108-163, :318-326; DHC/run_all_algorithms.py:307-308, :843-844). Eps is applied *inside* the sqrt (`sqrt(v_hat + eps)`, :148), not standard AdamW | yes (minor eps variant) |
| C1 | HG-baseline warm start | not stated | lower parameters carried across outer steps (`y = y_final`, DHC/ITD_baseline.py:345-346) | n/a |
| C1 | HG-baseline upper optimiser | AdamW, LR 0.1, wd 0, no schedule stated | `torch.optim.AdamW([x], lr=0.1, weight_decay=0.0)`, constant (DHC/ITD_baseline.py:307; DHC/run_all_algorithms.py:315, :845) | yes |
| C1 | HG-baseline hyper-gradient | "differentiable AdamW unroll" | backprop through the 20-step unroll (`create_graph=True`, DHC/ITD_baseline.py:133, :330) | yes |
| C1 | HG-MS branches | 8 branches, 20 updates each, LR 2e-2, minibatch 256, wd 0 | `M_candidates=8`, `D_inner_sgld=20`, `lr_inner_sgld=0.02`, `sgld_batch_size=256`, `branch_weight_decay=0.0` (DHC/run_all_algorithms.py:333-342, :856-860, :889) | yes |
| C1 | HG-MS optimiser family | AdamW/SGD "selected by the validation-loss pilot sweep" | backend default `"adamw"` (DHC/run_all_algorithms.py:341, :880-884). No pilot-sweep script exists in `data_hyper_cleaning/` | sweep **not in code** |
| C1 | HG-MS branch initialisation | "no parameter initialization noise" | `branch_init_noise_std=0.0` (DHC/run_all_algorithms.py:342), but each branch starts from its **own random init** (`seed + 1000 + i`, DHC/ITD_minima_selection.py:708-723) and runs as a persistent chain. Branch 0 is reset to the selected state each step (:830-832) | partly (not stated: branches are independently initialised models) |
| C1 | HG-MS selection rule | "select the candidate with the smallest clean validation loss" | argmin over base + 8 branches, **gated**: a non-base candidate must improve mean val loss by ≥ 0.01 *and* by ≥ 1.96·SE of the paired difference on the 100 val points (DHC/ITD_minima_selection.py:391-432; DHC/run_all_algorithms.py:346-348) | partly (gate not described) |
| C1 | HG-MS hyper-gradient | CG with ridge 1e-2, tol 1e-3, ≤30 iterations, full-batch HVP | `cg_ridge=1e-2`, `cg_tol=1e-3`, `cg_max_it=30`, `cg_batch_size=0` (DHC/run_all_algorithms.py:356-359); implicit formula `hypergrad_x = -cross` (DHC/ITD_minima_selection.py:855-905) | yes |
| C1 | HG-MS upper LR schedule | "starts at 0.1 and uses the default cosine schedule to 0.01" | cosine over `outer_itr` = `--outer-iterations` (DHC/ITD_minima_selection.py:453-459; DHC/run_all_algorithms.py:352-354, :822). With a 60 s budget only ~312 steps run (`tab:mnist-outer-updates`). At step 311 the LR is ≈0.080 if `--outer-iterations` is 1000 (the CLI default) and ≈0.100 if it is 30000 (as in the ρ=0.8 script) (*inferred*, my arithmetic from :459). It never reaches 0.01 | **no** in practice (schedule truncated; horizon unknown) |
| C1 | ρ=0.8 schedule | "inverse schedule with decay steps 50" | `--hgms-lr-x-schedule inv --hgms-lr-x-decay-steps 50` (data_hyper_cleaning/run_data_hyper_cleaning_rho0p8_time120_inv50_all_gpu_r5.sbatch:39-40) | yes |
| C1 | Budget | 60 s per algorithm for ρ=0.4/0.6 on one H100 | budget check at the top of each outer loop, from `time.perf_counter()` (DHC/ITD_baseline.py:310-315; DHC/ITD_minima_selection.py:696, :733-734). Train/val/test metrics (incl. 10,000-point test forward) are computed **every** outer step inside the timed loop (`log_every=1`, DHC/run_all_algorithms.py:527, :591; DHC/ITD_baseline.py:351-354) | yes (eval cost counts against budget) |
| C1 | Launcher for ρ=0.4/0.6, 60 s | not stated | **none in repo**. Only the ρ=0.8/120 s script and a generic one whose defaults are `POLLUTE_RATE=0.8`, `OUTER_ITERS=1000`, `RUNS=1`, no time budget (data_hyper_cleaning/run_data_hyper_cleaning_gpu.sbatch:48-62) | **missing** |
| C1 | Runs and seeds | "5 runs", seeds not stated | `seed = 2424 + run_idx` for every method (DHC/run_all_algorithms.py:455, :520, :563). CLI default `--runs 10` (:825). Same seed gives the same split, corruption and init for HG-baseline and HG-MS (DHC/ITD_baseline.py:220-229, :298-305), so runs are **paired** | yes (seeds 2424-2428 *inferred* for runs=5) |
| C1 | CI | two-sided t-interval | `t_{n-1} · std/√n` (DHC/run_all_algorithms.py:112-157) | yes |
| C1 | Reported value | "accuracies at a fixed wall-clock budget" | two summaries are written. `summary_last_time_mean_ci.csv` = value at the last 1 s grid point after linear interpolation (:656-666, :696-699). `summary_best_time_mean_ci.csv` = **best-so-far (cummax) test accuracy** (:624-640, :706-710). The paper's figure names (`plot_*_vs_time_mean_ci_rho0p4.png`, `Appendix_neurips.tex` figure block) match the last-point files, not the `_best_` ones | likely yes (*inferred*) |
| C2 | Backbones | Llama-3-8B, Qwen-2-7B, Gemma-2-9B | Instruct/-it checkpoints: `Meta-Llama-3-8B-Instruct`, `Qwen2-7B-Instruct`, `gemma-2-9b-it` (RW/model_presets.sh:9, :25, :41) | partly (Instruct variants) |
| C2 | LoRA rank / scaling / max length | 16 / 32 / 512 | `LORA_R:=4`, `LORA_ALPHA:=8`, `MAX_LENGTH:=256` for all three 7-9B presets (RW/model_presets.sh:11-13, :27-29, :43-45). The authors' own checklist notes the same (`FAITHFUL_SCALEBIO_TABLE4_CHECKLIST.md:22`) | **no** |
| C2 | LoRA dropout / targets | 0.05, q/k/v/o | match (RW/model_presets.sh:14; EMR:122) | yes |
| C2 | Cached examples per source | 500 | `REWEIGHT_TRAIN_PER_SOURCE=500` (RW/submit_qwen2_hgms_branch_ablation.sh:47) | yes |
| C2 | Final SFT | 20K, 1 epoch, LR 8e-6, micro-batch 1, grad-accum 32 | match (RW/run_exact_math_reasoning.sbatch:70-73; RW/model_presets.sh:15-16) | yes |
| C2 | HG-baseline = HG-MS without selection | N=1, same implementation | `branch_count = 1 if args.method == "hg_single" else args.m_branches` (EMR:1416) | yes |
| C2 | HG-MS N, outer/lower LR | N=4; Adam 0.05; lower 1e-5 (Qwen) | the only launcher with these values (`REWEIGHT_OUTER_LR=0.05`, `BRANCH_NOISE_STD=0.001`) is the N∈{2,8} ablation (RW/submit_qwen2_hgms_branch_ablation.sh:8, :43-46). No launcher with N=4 at these settings found. The "long-budget" launcher uses HG-MS outer LR **10.0**, N=**2** and HG-baseline outer LR 5.0 (RW/submit_iterative_longbudget_seed2424.sh:33-42) | **launcher missing**; nearest one differs |
| C2 | ScaleBiO outer LR | SGD 1.0 (Qwen), 0.1 (Llama/Gemma) | `outer_lr="1.0"` for all three models (RW/submit_iterative_longbudget_seed2424.sh:29-30) | **no** for Llama/Gemma |
| C2 | Branch noise Llama/Gemma | 1e-5 | every Llama sweep uses `BRANCH_NOISE_STD=0` (RW/submit_llama3_hgms_tuning.sh:48); 1e-5 not found | not found |
| C2 | Budgets | 9 h Qwen, 12 h Llama, 15 h Gemma | only 9 h (`32400`) appears in a launcher. No `43200` or `54000` anywhere in the repo. Defaults are 3 h (`10800`, RW/submit_iterative_longbudget_seed2424.sh:9). "12h"/"15h" appear only in `RW/results_summary.md:7, :159-161` | **12 h / 15 h launchers missing** |
| C2 | Seed / decoding | 2424; greedy | `SEED:-2424` (RW/run_exact_math_reasoning.sbatch:29); `do_sample=False` (EMR:931) | yes |
| C2 | Test sets | full GSM8K 1,319 / MATH 4,989 | test splits loaded only for evaluation (EMRD:506-515); prompts over `max_length` are skipped (EMR:1002); 4,989 = 5,000 − 11 (*inferred*) | yes |
| C2 | Validation path | "GSM8K-only" | `VAL_KINDS_SPEC=gsm8k` in 7B sweeps/ablation (RW/submit_qwen2_hgms_branch_ablation.sh:38); validation pool from train splits only: `openai/gsm8k … "split": "train"`, `EleutherAI/hendrycks_math … "split": "train"` (EMRD:50-51) | yes |
| C2 | Baselines | adapted reproductions | LESS = one cosine score per source (EMR:1072-1109); RHO-LOSS reference model is the target model itself (`REFERENCE_MODEL_NAME:=${MODEL_NAME}`, RW/model_presets.sh:10, :26, :42); ScaleBiO = functional surrogate (EMR:1352-1413). Checklist calls LESS/RHO-LOSS "simplified internal approximations" (`FAITHFUL_SCALEBIO_TABLE4_CHECKLIST.md:78`) | yes (as disclosed) |
| C3 | Model | Qwen2.5-32B | `Qwen/Qwen2.5-32B-Instruct` (RW/submit_large_qwen25_32b_math_table5.sh:12) | partly (Instruct) |
| C3 | Budget | 15 h | `REWEIGHT_WALL_CLOCK_SECONDS:-32400` = 9 h in `MODE=full` (RW/submit_large_qwen25_32b_math_table5.sh:41) | **no** |
| C3 | Outer / lower LR | HG 0.03 / 8e-6; ScaleBiO 0.05 / 5e-5 | `REWEIGHT_MODEL_LR=1e-5`, `REWEIGHT_OUTER_LR=0.05` for every method (RW/submit_large_qwen25_32b_math_table5.sh:128-129) | **no** |
| C3 | scalebio_alpha | 100 | `SCALEBIO_ALPHA=10.0` (RW/submit_large_qwen25_32b_math_table5.sh:83) | **no** |
| C3 | Validation | "GSM8K-only validation path" | `VAL_KINDS_SPEC=gsm8k+math` (train splits) (RW/submit_large_qwen25_32b_math_table5.sh:114) | **no** |
| C3 | LoRA / max length | rank 16, max length 512 (shared protocol) | `LORA_R:-8`, `LORA_ALPHA:-16`, `MAX_LENGTH:-768` (RW/submit_large_qwen25_32b_math_table5.sh:37, :46-47). The 32B preset in `RW/model_presets.sh:59-61` has 512/16/32 but this launcher overrides it | **no** |
| C3 | N, noise | 4, 5e-4 | `M_BRANCHES=4` (:89); noise left at default | yes |
| C3 | "HG-MS" row origin | 32B reweighting for 15 h | option `hg_ms_transfer` re-uses the **Qwen-2-7B 9 h** HG-MS mixture (`HGMS_TRANSFER_METRICS_PATH=…hg_ms_seed2424_qwen2_7b_gsm8k_math_nonuniform_9h/metrics.json`, :14, :73-77) as `method="fixed_lambda"`, which is not an accepted `--method` choice (EMR:52). The T3 final-table launcher defaults to `uniform scalebio_transfer hg_ms_transfer` built from 7B 9 h metrics (`T3/submit_large_qwen25_32b_fsdp_final_table5.sh:7, :12-13`) | **unclear**; transfer path suggested |
| C3 | Hardware | "one H100" | T3 FSDP launchers: 4 GPUs per node (`T3/submit_large_qwen25_32b_fsdp_final_table5.sh:49, :52`); faithful ScaleBiO and HG-MS-direct sbatch files use `--nodes=2`, `--gres=gpu:4` (`T3/run_faithful_scalebio_math_fsdp.sbatch:5, :12`; `T3/run_faithful_hgms_direct_math_fsdp.sbatch:5, :12`) and stop by epochs/steps, not time (`T3/faithful_scalebio_math_fsdp.py:69`; `T3/faithful_hgms_direct_math_fsdp.py:62`) | **no** (4-8 GPUs) |
| C3 | Mixture table | paper `tab` lists 32B mixtures incl. "MathInteract" | `RW/results_summary.md:100, :102` gives 32B ScaleBiO/HG-MS mixtures identical to the 7B 9 h ones (:78, :80). "MathInteract" is not a source name in the code (EMRD:26-37) | **no** |
| C4 | Budget | 9 / 12 / 15 h | `INSTRUCTION_BUDGET_SECONDS:-1004` (RW/submit_instruction_mtbench_table2.sh:31) | **no** |
| C4 | LoRA / max length | rank 4, scaling 8, 256 | baselines r4/256; iterative methods on Llama/Gemma `ITERATIVE_LARGE_*`: r2/a8/**128** (RW/submit_instruction_mtbench_table2.sh:54-56, :308-311) | partly |
| C4 | Cache, sources, SFT | ~3,000/source, 18 sources, 10K SFT, grad-accum 64 | match (RW/submit_instruction_mtbench_table2.sh:32-33, :190; RW/real_world_instruction_data.py:15-34) | yes |
| C4 | N, noise, outer LRs, lower LRs | N=8, 5e-4; outer 0.05 / 10.0 / 0.01; lower 2e-4 / 1e-5 | match (RW/submit_instruction_mtbench_table2.sh:60-65, :77-78) | yes |
| C4 | Judge temperature | GPT-4o, temperature 0 | primary `/responses` call sends no temperature; `temperature: 0` only in the fallback path (RW/mt_bench_eval.py:375-379 vs :402) | **no** (primary path) |
| C4 | Tuning split | separate MT-Bench-style tuning split | `ScaleBiO/ScaleBiO-Validation-MTBench`, `pxyyy/ScaleBio-MTBench-val`, `ScaleBiO/ScaleBiO-Test-MTBench` (RW/real_world_instruction_data.py:36-38); overlap with the 80 FastChat questions not checkable without download | open |
| C5 | Data splits | 1K clean + 9K corrupted; 40K+40K; val/test as stated | `rows[:1000]`, `rows[1000:10000]`, `zh_rows[40000:40600]` … (CTL/small_scale_data.py:53-61, :75-80) | yes |
| C5 | Default config | SGD, batch 64, 1 inner step, 2 branches, LR 1e-5, outer 1e-2 | sbatch defaults only (CTL/run_small_scale_reweight.sbatch:31-48); the grid launcher overrides them (batch 16, LR 5e-4, outer 0.1, HG inner 4) (CTL/submit_small_scale_tasks.sh:15-24, :37-41) | partly |
| C5 | Multilingual HG-MS config | batch 8, LR 1e-3, outer 1.5, 8 inner steps, **2** branches | same but `M_BRANCHES=4` (CTL/submit_controlled_hg_tuning.sh:30) | **no** (4 vs 2) |
| C5 | Budget | not stated | fixed outer steps (`REWEIGHT_STEPS=469` denoising, 400 multilingual), no time limit (CTL/submit_controlled_hg_tuning.sh:18, :30) | n/a |
| C5 | Seeds / selection | not stated | single seed 2424 (CTL/run_small_scale_reweight.sbatch:22); checkpoint chosen by best validation loss, test evaluated once (CTL/small_scale_reweight.py:1079-1115) | n/a |
| C6 | Theory | Theorem `thm:F-diff-unique` | no code (theory claim) | n/a |

## Flags
- **paper_code_mismatch** (C1): confirmed. The validation set has 100 points, not 500, for every method (DHC/ITD_baseline.py:228; DHC/ITD_minima_selection.py:605; DHC/V-PBGD.py:112; DHC/G-PBGD.py:102; DHC/IAPTT-GM.py:90). A code comment says val is "tiny (here: 50)" (DHC/ITD_minima_selection.py:67), so the size changed during development.
  - This matters for HG-MS, which picks among 9 candidates on that set at every outer step, behind a 0.01 / 1.96·SE gate (:391-432) that the paper does not describe.
  - The "cosine schedule to 0.01" never reaches 0.01 inside a 60 s run. The schedule length is `--outer-iterations` (:453-459), and no launcher for ρ=0.4/0.6 records it.
  - Test points come from the MNIST training split, as the paper says (cleared).
  - The "Train" column is accuracy on the training points against clean labels (DHC/ITD_baseline.py:252).
- **paper_code_mismatch** (C2, C3, C4, C5): confirmed. 7-9B LoRA is r4/a8/len 256 in code vs r16/32/512 in the paper (RW/model_presets.sh:11-13).
  - ScaleBiO outer LR is 1.0 for Llama/Gemma vs the stated 0.1 (RW/submit_iterative_longbudget_seed2424.sh:30).
  - The 32B launcher sets 9 h, LR 1e-5/0.05 for all methods, alpha 10, GSM8K+MATH validation and r8/len 768, against the paper's 15 h, 0.03/8e-6 vs 0.05/5e-5, alpha 100, GSM8K-only and r16/512 (RW/submit_large_qwen25_32b_math_table5.sh:37-47, :83, :114, :128-129).
  - The MT-Bench default budget is 1,004 s (RW/submit_instruction_mtbench_table2.sh:31).
  - Controlled multilingual HG-MS uses 4 branches, not 2 (CTL/submit_controlled_hg_tuning.sh:30).
  - The paper is written against settings that no launcher in the repo produces.
- **selective_reporting / missing launchers** (C1-C4): confirmed.
  - No launcher exists for the C1 focus runs (ρ=0.4/0.6, 60 s).
  - None exists for the 12 h (Llama) or 15 h (Gemma, 32B) budgets: no `43200`/`54000` anywhere.
  - No launcher has the main-table HG-MS N=4 math configuration.
  - Multi-seed math launchers exist (seeds 2424/2525/2626, `RW/submit_math_gsm8k_multiseed.sh:7-8`, `RW/submit_math_wallclock_2h_multiseed.sh:17-18`, with `RW/summarize_math_*multiseed.py`), but the paper reports only seed 2424.
  - The branch-ablation launcher defaults to `"2 8"` (RW/submit_qwen2_hgms_branch_ablation.sh:8). This implies N=4 was already fixed when the ablation ran (*inferred*), but nothing shows N=4 was chosen before test evaluation.
  - The authors' faithful 8-GPU track reports Llama ScaleBiO 68.92 vs the 66.19 in the paper (`T3/README.md:28-31`, from the sub-read).
- **unequal_tuning** (C1): confirmed in part, open on the size of the effect.
  - HG-baseline is not "HG-MS minus selection". It differs in five ways:
    - hyper-gradient estimator: unrolled AdamW backprop (DHC/ITD_baseline.py:318-330) vs implicit CG/HVP (DHC/ITD_minima_selection.py:855-905);
    - lower LR: 5e-3 vs 2e-2;
    - lower batch: full 5,000 vs minibatch 256;
    - upper LR: constant vs cosine;
    - lower trajectories: 1 warm-started vs 8 persistent, independently initialised.
  - So the C1 gap cannot be attributed to selection alone.
  - The "validation-loss pilot sweep" has no script, grid or result in the repo.
  - The code can run the clean ablation directly: HG-MS machinery with one branch and no base candidate (`--hgms-m-candidates 1 --no-hgms-include-base-candidate`, DHC/run_all_algorithms.py:856, :873-878; with one candidate the selection is a no-op, DHC/ITD_minima_selection.py:813-814).
- **unequal_tuning** (C2, C4, C5): confirmed. From the sub-read:
  - Instruction sweeps: about 42 HG-MS configs plus 8 focus profiles, vs 2 for HG-baseline, 1 for LESS and 0 for ScaleBiO/RHO-LOSS (`RW/submit_instruction_hg_sweep.sh:68-78`, `RW/submit_instruction_hg_refine*.sh`, `RW/submit_instruction_hgms_focus_sweep.sh:45-128`).
  - Controlled tuning: 3 HG-MS configs per task, 1 HG-baseline, 0 ScaleBiO (CTL/submit_controlled_hg_tuning.sh).
  - Math: four HG sweep scripts vs one fixed ScaleBiO config.
- **weak_statistics** (C1): confirmed, but the code makes a paired test possible.
  - Both methods use seed `2424 + run_idx` with identical split, corruption and init per seed (DHC/run_all_algorithms.py:455, :520, :563), and `history_all_runs.csv` keeps the run index (:1003-1004).
  - The paper uses only unpaired per-method t-intervals (:126-157). L2 can compute a paired difference.
- **weak_statistics** (C2-C5): confirmed. Single seed 2424 (RW/run_exact_math_reasoning.sbatch:29; CTL/run_small_scale_reweight.sbatch:22).
  - The MT-Bench judge's primary call sets no temperature (RW/mt_bench_eval.py:375-379), so re-judging may not reproduce the scores exactly.
- **hardware_dependence** (C1): confirmed. The budget is wall-clock (`time.perf_counter()`, DHC/ITD_baseline.py:310-315).
  - Per-step test/train evaluation runs inside the timed loop for every method (`log_every=1`, DHC/run_all_algorithms.py:527, :591). That overhead is a larger share for cheap methods like HG-baseline and V-PBGD.
  - HG-MS's AdamW branch step calls `.item()` per parameter per step (DHC/ITD_minima_selection.py:262), a GPU sync that slows HG-MS.
  - Results on other hardware need either the same H100 or an outer-step-matched run.
- **hardware_dependence** (C3): confirmed. The 32B FSDP paths use 4-8 GPUs and stop by epochs/steps, not by the stated 15 h (T3 files above), against "one H100" in the paper.
- **weak_baseline** (C2, C3, C4): confirmed, as the paper discloses. LESS/RHO-LOSS are simplified internal approximations, and the RHO-LOSS reference model is the target model (RW/model_presets.sh:10).
  - At 32B, the "HG-MS" and "ScaleBiO" rows appear to come from 7B mixtures transferred to 32B (RW/submit_large_qwen25_32b_math_table5.sh:14, :73-77; `T3/submit_large_qwen25_32b_fsdp_final_table5.sh:7`) (*inferred*). The repo `results_summary.md:100-102` and the paper's 32B mixture table disagree.
- **data_leakage** (C1): cleared for the partition: train/val/test are disjoint slices of one permutation (DHC/ITD_baseline.py:78-86).
  - Open on which summary file fed the table. `summary_best_time_mean_ci.csv` holds best-so-far **test** accuracy (DHC/run_all_algorithms.py:624-640), which would be selection on test. The figure filenames point to the last-point file (*inferred*). L2 can tell by matching both files to the table.
- **data_leakage** (C2, C3): cleared for MATH/GSM8K test items. The validation pool uses only the GSM8K and hendrycks_math *train* splits (EMRD:50-51), "Competition Math" in code is MATH train only (EMRD:39-47), and test splits are loaded only for final evaluation (EMRD:506-515).
  - Open: whether third-party sources (DART-Math, MathInstruct) contain GSM8K/MATH test items. Needs downloads.
- **unstated_cost** (C5): cleared for the HG pair. HG-baseline gets the same 8 inner steps / LR / outer LR as multilingual HG-MS (CTL/submit_controlled_hg_tuning.sh:27, :39).
  - Open for ScaleBiO/Uniform, which were not in the tuning script.
- **code_elsewhere** (C3): open. The large-run path lives in `LLM_paper_qwen25/table3_handoff/` and refers to `/scratch/...` metrics files that are not in the repo.
- **numerics** (C1): no issue found. The modified AdamW in the HG-baseline unroll puts eps inside the sqrt (DHC/ITD_baseline.py:145-148), presumably for second-order stability. This slightly changes the stated "AdamW default" (minor).

## For L2
- Environment:
  - **C1:** no requirements file for the MNIST code. Imports are torch, torchvision, numpy, pandas, matplotlib (DHC/run_all_algorithms.py:39-41; DHC/ITD_baseline.py:9-13). No Python or torch version pinned; the authors' venv path is `/home/masiha/venvs/hypergrad_env` (run_data_hyper_cleaning_gpu.sbatch:27). Plan: a `uv` project in `papers/2605.09209/work/` with a current torch and torchvision, logging versions with `print_device_info` (DHC/gpu_utils.py).
  - **C2-C5:** `LLM_paper_qwen25/requirements.txt:1-10` pins transformers 4.46.3, datasets 3.1.0, peft 0.13.2, accelerate 1.1.1, numpy 2.0.2, but no torch.
  - **Security note:** every MNIST script disables TLS certificate verification globally (`ssl._create_default_https_context = ssl._create_unverified_context`, DHC/ITD_baseline.py:1-2; DHC/ITD_minima_selection.py:1-2). Download MNIST beforehand into `./data/MNIST/raw` from a verified source, so the scripts take the no-download branch (`download = not os.path.isdir(...)`, DHC/ITD_baseline.py:225-226).
- Hardware:
  - **C1:** one NVIDIA H100 to match the wall-clock budget. Set `HYPERGRAD_REQUIRE_CUDA=1` (DHC/gpu_utils.py:30-47). This Mac has no CUDA. On other hardware the 60 s budget gives different step counts, so also run an outer-step-matched check: 312 HG-MS / 1,191 HG-baseline steps (ρ=0.4) and 311 / 1,200 (ρ=0.6), from `tab:mnist-outer-updates`. Note: a step-matched run without `--time-budget-seconds` changes the HG-MS cosine horizon unless `--outer-iterations` stays the same.
  - **C2/C4:** 1 H100 80 GB per job.
  - **C3:** 4-8 H100 (FSDP).
- Data:
  - **C1:** MNIST training split (~10 MB).
  - **C2/C3:** the ten math sources on Hugging Face (EMRD:26-51), GSM8K/MATH test sets, and gated Llama-3/Gemma-2 weights.
  - **C4:** 18 instruction sources, ScaleBiO MT-Bench sets (RW/real_world_instruction_data.py:15-38), and an OpenAI API key for the GPT-4o judge.
  - **C5:** Alpaca and the ZH/EN corpora (CTL/small_scale_data.py).
- Command for each headline number:
  - **C1, ρ=0.4 and ρ=0.6** (reconstructed; no launcher exists). Run from `data_hyper_cleaning/`, once with `--pollute-rate 0.4` and once with `0.6`:

    ```
    HYPERGRAD_REQUIRE_CUDA=1 uv run python -I code/run_all_algorithms.py --pollute-rate 0.4 --time-budget-seconds 60 --time-grid-seconds 1.0 --runs 5 --outer-iterations 1000 --hg-inner-steps 20 --hg-inner-lr 0.005 --hg-lr-x 0.1 --hgms-lr-x 0.1 --hgms-lr-x-schedule cosine --hgms-lr-x-final 0.01 --only-hg --plots-dir <out>
    ```

    - Read the HG rows of `summary_last_time_mean_ci.csv` and `summary_best_time_mean_ci.csv`.
    - `--outer-iterations` is unknown: run 1000 (CLI default) and 30000 (ρ=0.8 script value) and report both.
    - Drop `--only-hg` to also get the V-PBGD/G-PBGD/IAPTT-GM rows.
  - **C1, ρ=0.8:** `data_hyper_cleaning/run_data_hyper_cleaning_rho0p8_time120_inv50_all_gpu_r5.sbatch` (run its `python` line directly).
  - **C2:** no exact launcher. Nearest is `RW/submit_iterative_longbudget_seed2424.sh` with `REWEIGHT_WALL_CLOCK_SECONDS=32400`, but its HG settings (outer LR 10.0, N=2) differ from the paper's (0.05, N=4).
  - **C3:** `RW/submit_large_qwen25_32b_math_table5.sh MODE=full` or `T3/submit_large_qwen25_32b_fsdp_final_table5.sh`. Both disagree with the paper's settings.
  - **C4:** `RW/submit_instruction_mtbench_table2.sh` with the budget raised from 1,004 s to the stated hours.
  - **C5:** `CTL/submit_controlled_hg_tuning.sh` and `CTL/submit_small_scale_tasks.sh`.
- Estimated cost:
  - **C1:** HG-only is 2 methods × 5 runs × 60 s ≈ 10 min per ρ, so ~20 min for ρ=0.4/0.6, doubled for the two `--outer-iterations` values: ~40 min H100. With all five methods ~2 h. An H100 costs ~$2-4/h, so ~$5-10.
  - **C2:** per backbone, 6 methods × (9-15 h reweighting + SFT + eval) ≈ 70-120 H100-h; ~300+ H100-h for all three.
  - **C3:** 2 methods × 15 h × 4-8 GPUs ≈ 120-240 GPU-h.
  - **C4:** similar to C2, plus GPT-4o judge calls (~80 × 6 × 3).
  - **C5:** a few GPU-hours.

## Suggested next step
Take **C1 (focus)** to L2 now. It is cheap (~40 min of one H100) and fully runnable from the authors' code. The code shows four things to settle:
1. whether the table matches the last-point or the best-so-far-test summary;
2. which `--outer-iterations` (cosine horizon) reproduces 86.98 / 80.08;
3. the paired HG-MS − HG-baseline difference per seed (the runs share seeds);
4. whether the reported numbers come from the 100-point validation set in the code (the paper says 500).

L3 for C1 should pre-register two tests:
- the clean selection ablation (`--hgms-m-candidates 1 --no-hgms-include-base-candidate`), which separates selection from the change of hyper-gradient estimator and learning rates;
- an HG-baseline retuned on the same grid (lower LR 2e-2, minibatch, cosine upper LR), plus an outer-step-matched run.

For C2-C4, L1 already finds that the repo does not contain the launchers for the reported settings: LoRA rank/length, ScaleBiO LRs, the 12 h/15 h budgets, the 32B configuration and GPU count, and the MT-Bench budget. The 32B rows may be transferred 7B mixtures. Reproducing them would cost hundreds of GPU-hours against configurations we would have to guess. I recommend recording these as paper-code mismatches and asking the authors for the exact launchers and output files rather than running them. A cheap partial check is possible if the authors share their saved per-question outputs: McNemar tests (C2/C3) and a paired bootstrap (C4). C5 is runnable at a few GPU-hours but is a weak claim (0.006-0.017 nats, single seed); a 3-seed L2 is optional. C6 is theory and outside L0-L3 tooling.

## Corrections from L2 (2026-12-13)
- C1 `data_leakage` (open in L1): resolved. The paper's table matches `summary_last_time_mean_ci.csv` (value at 60 s), not the best-so-far-test file, so the reported numbers are not selected on test (`L2_reproduce.md`, Notes 2).
- "For L2" suggested `python -I`; that breaks the authors' sibling imports, so L2 ran without it (`L2_reproduce.md`, Notes 5).
