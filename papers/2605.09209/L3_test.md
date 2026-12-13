# L3 test: Select-then-differentiate: Solving Bilevel Optimization with Manifold Lower-level Solution Sets (2605.09209)

Scope (set by the user, 2026-12-13): C1 only, one test. C2-C6 are not tested (see the end of this file).

## C1: MNIST data hyper-cleaning, HG-MS beats HG-baseline (ρ = 0.4, 0.6)
- **Rule (written 2026-12-13, before any run):**
  - **Hypothesis (`hardware_dependence`).** The paper compares the methods at a fixed 60 s wall-clock budget, so
    the result mixes per-step quality with per-step speed. HG-baseline is about 4× (paper) to 6× (L2) faster per
    outer step (`tab:mnist-outer-updates`, `Appendix_neurips.tex:4012-4013`; `results/L2_summary.csv`,
    `sec_per_outer`). If the advantage came from how the budget is spent rather than from the algorithm, it would
    shrink or vanish at an equal number of outer steps. (The reverse is also possible: matching steps takes away
    HG-baseline's speed advantage, so this test checks whether HG-MS is better *per outer step*.)
  - **Test.** HG-MS vs HG-baseline at the same number of outer iterations, with no wall-clock limit. Authors' code
    unchanged (`code/data_hyper_cleaning/code/run_all_algorithms.py`), run through `work/run.sh`.
  - **Settings.** Same flags as L2 (`L2_reproduce.md`, Setup) with two changes: `--time-budget-seconds` is
    removed, and `--outer-iterations 300`. So: `--only-hg --hg-inner-steps 20 --hg-inner-lr 0.005 --hg-lr-x 0.1
    --hgms-lr-x 0.1 --hgms-lr-x-schedule cosine --hgms-lr-x-final 0.01`, HG-MS defaults (8 branches, 20 AdamW steps,
    LR 2e-2, batch 256, CG ridge 1e-2 / tol 1e-3 / 30 iterations). ρ ∈ {0.4, 0.6}. Same MNIST files and sha256 as L2.
  - **Why 300 steps.** In the paper's 60 s runs HG-MS completed 312 (ρ=0.4) and 311 (ρ=0.6) outer steps and
    HG-baseline 1,191 / 1,200 (`tab:mnist-outer-updates`). 300 is the round number just below HG-MS's count, so
    HG-MS runs at about the operating point where the paper measured it, and HG-baseline is held to the same
    count. On the L2 pod (1.28-1.30 s / step for HG-MS) 300 steps also fits the 45 min pod limit when the 10
    seed × ρ jobs run in parallel (see Budget). L2's own 60 s step counts (HG-MS ~47, HG-baseline ~270) are too
    hardware-specific to serve as the match point.
  - **Known side effect of the setting.** `--outer-iterations` is also the cosine horizon of HG-MS's upper LR
    (`ITD_minima_selection.py:445-460`). At 300 steps the HG-MS upper LR decays fully from 0.1 to 0.01, which is
    the paper's stated schedule ("cosine schedule to 0.01", `Appendix_neurips.tex:3776-3782`). In L2 (60 s) it
    stayed at ≈0.1. HG-baseline's upper LR is constant 0.1 in both. This is reported, not corrected.
  - **Per-step cost is not matched.** Per outer step HG-MS does 8 × 20 minibatch (256) AdamW steps plus CG, and
    HG-baseline does a 20-step full-batch (5,000) differentiable unroll (L1). The test matches outer steps only.
  - **Seeds.** 5 paired seeds, 2424-2428, shared by both methods (same split, corruption and init per seed; L1).
    Each (ρ, seed) is one invocation `--runs 1 --seed-offset k`, k = 0..4, so seed = 2424 + k
    (`run_all_algorithms.py:455`). The 10 invocations run in parallel on one GPU; with no wall-clock limit the
    timing does not affect results.
  - **Metric.** Test accuracy (%) after the last outer step (step 300), from each run's `history_all_runs.csv`
    (iteration 299) and `finals_mean_std.csv`. Paired difference d = HG-MS − HG-baseline per seed; mean and
    two-sided 95% t-interval over the 5 seeds (t₄ = 2.776).
  - **Rule.** The claim **does not hold** at matched outer steps if, at **either** ρ, the 95% t-interval of the mean
    paired difference includes 0 or lies below 0. It **holds** if the interval lies above 0 at both ρ.
    - Strength: **strong** if, at both ρ, all 5 per-seed differences are positive and the mean is at least half the
      paper's 60 s gap (≥ 2.88 at ρ=0.4, ≥ 3.50 at ρ=0.6; paper gaps 86.98 − 81.22 = 5.76 and 80.08 − 73.09 = 6.99).
      Otherwise **weak**.
    - If any run fails or a ρ has fewer than 5 completed seed pairs, the verdict for that ρ is **inconclusive**;
      failed runs are reported, not rerun silently.
    - For context only (not part of the rule): the L2 60 s paired gaps (5.28 / 6.21 at outer-it 1000).
  - **Budget and stop.** RunPod H100 80 GB, same pod type as L2 (Community, ~$2.90/h). Pod time at most 45 min
    (≈ $2.18). Auto-stop guard on the pod set to remove it at 2,700 s after start, which keeps the spend under the
    $2.50 cap. Plan: CPU dry run on the Mac first (3 steps), then on the pod a 5-step CUDA smoke test to time the
    parallel jobs, then the 10 jobs. If the smoke test projects past ~30 min for the main run, I stop and ask
    before running. Results and logs are copied back and checked before the pod is removed.
- **Amendments:** none to the rule. Two run-level notes, written before the `full` run (2026-12-13, 19:10 UTC):
  (1) the pod's auto-remove guard was set to 2,580 s after it started (19:09:49 UTC), not 2,700 s, so pod start-up
  also falls inside the 45 min limit; (2) a `timing` mode (the same 10-job layout at 5 steps) was added to
  `work/run.sh` and copied to the pod alone (sha256 `056e5835…cf7014`), because the first timing attempt (sourcing
  the script) failed on paths before any job started. Neither changes the test, the seeds or the rule.
- **Results:** test accuracy (%) after outer step 300, mean ± 95% t half-width over seeds 2424-2428. "Paper" is the
  60 s wall-clock number (`tab:dhc-acc`, `Appendix_neurips.tex:3791-3812`); the paper has no step-matched number.
  All from `results/20261213T191142Z_full/L3_pairs.csv` and `VERDICT.txt` (built from each job's
  `rho*_s*/history_all_runs.csv`, iteration 299).
  | Setting | Paper (60 s) | Ours (300 steps) | Source file |
  |---|---|---|---|
  | HG-baseline, ρ=0.4 | 81.22 ± 1.45 | 82.31 ± 1.75 | `results/20261213T191142Z_full/VERDICT.txt` |
  | HG-MS, ρ=0.4 | 86.98 ± 1.02 | 85.58 ± 2.19 | `results/20261213T191142Z_full/VERDICT.txt` |
  | Paired gap HG-MS − HG-baseline, ρ=0.4 | 5.76 (from means) | **3.28, 95% CI [1.79, 4.76]**; per seed 3.37 3.06 5.09 3.12 1.74 | `results/20261213T191142Z_full/L3_pairs.csv` |
  | HG-baseline, ρ=0.6 | 73.09 ± 4.86 | 73.60 ± 1.68 | `results/20261213T191142Z_full/VERDICT.txt` |
  | HG-MS, ρ=0.6 | 80.08 ± 2.52 | 79.26 ± 2.67 | `results/20261213T191142Z_full/VERDICT.txt` |
  | Paired gap HG-MS − HG-baseline, ρ=0.6 | 6.99 (from means) | **5.66, 95% CI [3.34, 7.98]**; per seed 3.11 4.53 5.83 7.35 7.48 | `results/20261213T191142Z_full/L3_pairs.csv` |
  | (context) L2 paired gap at 60 s, outer-it 1000, ρ=0.4 / 0.6 | — | 5.28 / 6.21 | `results/L2_summary.csv` |
- **Verdict:** **holds, strong by the written rule**, at both ρ (`VERDICT.txt`: "OVERALL: HOLDS (strong)").
  - The 95% intervals exclude 0 with room (lower ends 1.79 and 3.34), and HG-MS wins on all 10 paired seeds.
  - The "strong" label at ρ=0.4 rests on a small margin: the mean gap of 3.28 clears the half-paper-gap bar of 2.88
    by 0.40, less than the interval's half-width (1.49). At ρ=0.6 it clears 3.50 by 2.16.
  - At matched steps the gap is smaller than at 60 s, by about 2.5 points at ρ=0.4 (3.28 vs 5.76 paper, 5.28 L2)
    and about 1.3 points at ρ=0.6 (5.66 vs 6.99 paper). Part of the paper's 60 s gap at ρ=0.4 depends on the
    wall-clock setup (*inferred*: the comparison designs differ, so this is not a clean decomposition).
  - The verdict script uses 6.99 / 2 = 3.495 as the ρ=0.6 bar, where the rule text rounds it to 3.50; the mean
    (5.66) is far from both.
- **Kind of problem:** `hardware_dependence` was the hypothesis, and it does not break the claim. HG-MS is better
  per outer step as well as per 60 s. The test matches outer steps only: an HG-MS step costs about 6.7× more GPU
  time here (2.23-2.33 s vs ~0.34 s per step, 670-700 s vs 101-107 s per 300-step job with 10 jobs sharing the
  GPU; `finals_mean_std.csv` in each job folder), and HG-MS's cosine LR decays to 0.01 at step 300 while
  HG-baseline's stays at 0.1 (rule, "Known side effect"). The test does not separate the selection step from
  HG-MS's other differences (implicit CG hyper-gradient, LR 2e-2, minibatch 256; L1 `unequal_tuning`), which
  remain open.
- **Where the claim holds:** MNIST hyper-cleaning, ρ = 0.4 and 0.6, the authors' configuration: at 60 s on an H100
  (paper; reproduced in L2 on an H100 PCIe at ~47 vs ~270 steps) and at 300 matched outer steps (this test). Not
  tested: ρ = 0.8, other step counts or budgets, a retuned baseline, or HG-MS without selection.
- **Run:** RunPod Community pod `vxy46saumzmbvc`, 1× NVIDIA H100 PCIe 80 GB, Xeon Platinum 8352Y, driver
  595.112.07, torch 2.7.1+cu126 (`logs/hardware_runpod_20261213T191137Z.txt`). Bundle sha256
  `0ed447eb…51ed7` checked on the pod (`OK`). `full` ran 19:11:42-19:25:25 UTC, 10 jobs in parallel, all exit 0
  with `"errors": []`, no download (`logs/L3_full_driver_20261213T191137Z.log`, `logs/L3_full_rho*_s*_*.log`,
  `logs/L3_full_verdict_20261213T192525Z.log`). Timing run: `results/20261213T191048Z_timing/`,
  `logs/L3_timing_*` (5 steps, verdict inconclusive by design). Guard log: `logs/guard_runpod_L3_20261213.log`.
  The `source:` line in `VERDICT.txt` shows the pod path; the file was copied back unchanged.
  Pod removed with `runpodctl remove pod vxy46saumzmbvc` (with the user's OK) at 19:27:46 UTC, after logs and
  results were copied back and checked; SSH refused connections 15 s later; the guard never fired. Cost: first
  login 19:09:28 to removal is ~18.3 min, ≈ $0.89 at $2.90/h; the time between pod start and first login is not
  known here, so the final cost (expected ≈ $1.00, under the $2.50 cap) is to be confirmed in the RunPod console.
- **Rerun:** `bash papers/2605.09209/work/run.sh quick` (CPU dry run, 3 steps, always inconclusive); the test itself is
  `bash papers/2605.09209/work/run.sh full` on one CUDA GPU (~14 min on the H100 PCIe pod).

## Not tested
- **C2** (GSM8K/MATH best in every column, 7-9B), **C3** (Qwen2.5-32B math), **C4** (MT-Bench), **C5** (GPT-2
  two-source reweighting): not tested in L3, by scope. L1 found that the repo lacks the launchers for the reported
  settings, and the runs cost hundreds of GPU-hours (C2-C4) or are single-seed with tiny margins (C5).
- **C6** (theory): not tested; outside L0-L3 tooling.
