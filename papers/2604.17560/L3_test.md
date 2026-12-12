# L3 test: The Multi-Block DC Function Class: Theory, Algorithms, and Applications (2604.17560)

Status: **done.** Rules written 2026-12-12, before any L3 run. Scope narrowed the same day (before any run) to C4, main
rule only, at the user's request relayed from another session. Approved by the user directly on 2026-12-12,
before any run ("approved, build the tests and run full").

## Compute and shared settings
- Target `local`: Apple M1 Pro, 8 CPU cores, 16 GB, CPU only (`logs/hardware_local_20261212T024826Z.txt`). MPS
  crashed in L2 (`logs/L2_probe_cifar_mps_20261212T031724Z.log`), so every run is on the CPU, the same device as the
  authors' run (NN:13). No claim is about speed. Cost $0, no paid machine.
- Environment: the L2 uv project `work/` (torch 2.15.0, numpy 2.4.6).
- The authors' code in `code/` is not edited. New code goes in `work/l3_*.py`; changes are listed in `work/CHANGES.md`.
- Entry point: `bash work/run.sh l3-quick` / `bash work/run.sh l3-full` (the L2 modes stay as they are). Each writes
  `results/<UTC time>_<mode>/VERDICT.txt`, with every log in `logs/`.
- Intervals: two-sided 90% Student-t intervals over seeds, like the paper (`tex:1638`), on **paired** differences.

## Not tested
- **Planned but skipped to keep the example short (scope decision, 2026-12-12):**
  - C1: symbolic check of the worked monomial identity (`tex:401-405`) and of the 30-atom bound.
  - C2: float64 exactness, nonnegativity and block convexity of the ReLU A/B decomposition on the CIFAR network,
    and the float32 `numerics` check.
  - C3: the L-smooth rate bound 2Ln(f(θ⁰)−f*)/K on an ℓ1-regularised quadratic DC problem with exact block solves.
  - C4 secondary arms: SGD + momentum 0.9 (tuned), and tuned plain SGD at 200 epochs (`unstated_cost`).
  - C5: Pareto test of ℓ1 over an α grid vs ℓ1−ℓQ, misspecified Q ∈ {3, 8}, and sparsity cutoffs {0.001, 0.05}.
- **Not testable here:** C4 FashionMNIST (no authors' code; the claim is only "comparable"; rebuilt in L2), C5
  BSDS500 (skipped in L2), C5 BDCA-vs-GD and the ℓ-smoothness figure (no authors' code), the stochastic rate in C3
  (O(·) only, no constant).

---

## C4: Stochastic proximal BDCA beats SGD on CIFAR10 (test CE lower, test accuracy higher), bs 4096, 50 epochs
- **Rule (written 2026-12-12, before any run):** see the rule bullet below, under the test design. Approved by the
  user on 2026-12-12 before any run.
- **Amendments:** none. (A bug fix that only touched saving results, with no change to the test, is described under Runs.)
- **Hypothesis:** `unequal_tuning` + `weak_baseline`. SBDC has three tuned settings and does ~151× the backward
  passes of SGD (L1, L2); SGD is plain and untuned at lr 0.1, and reaches only 53.9% *train* accuracy (L2). Plain SGD
  with a step size tuned on a validation split will close the gap at equal epochs.
- **SBDC side (not rerun):** the L2 reproduction with the authors' code, seeds 0–9
  (`results/cifar10_bs4096_cpu/*bdc*_seed{0-9}_epoch_logs.csv`, test acc 54.503 ± 0.282, test CE 1.324). Its
  settings stay as the authors chose them; we do not tune SBDC. *This asymmetry favours SBDC.*
- **Test (`work/l3_c4_sgd.py`):** the authors' `set_seed`, `build_model`, `make_loaders`, `evaluate` and data
  transform are loaded read-only from the notebook. The SGD loop is the authors' `full_sgd` branch of
  `train_method_one_run`, without the Clarke diagnostics (they do not touch the SGD training path). Check first:
  lr 0.1, seed 0 must reproduce the L2 SGD seed-0 last-iterate test accuracy
  (`results/cifar10_bs4096_cpu/cifar10_full_sgd_*_seed0_epoch_logs.csv`) to ≤ 0.1 points.
  - **Tuning (validation only, no test data):** hold out 5,000 training images (fixed `torch.randperm` with seed
    12345); train on the other 45,000 for 50 epochs at bs 4096; score = mean last-iterate validation accuracy over
    tuning seeds 100 and 101 (not the test seeds). Plain SGD, lr ∈ {0.1, 0.2, 0.4, 0.8, 1.6}.
    Grid extension, fixed now: if the best lr is the largest (smallest) in the grid, add the next value ×2 (÷2) and
    repeat, at most 2 extensions. A run that diverges (NaN loss) scores 0.
  - **Final runs:** the selected lr, trained on the full 50,000 training images for 50 epochs at bs 4096, seeds 0–9,
    with the authors' `make_loaders(cfg, seed)` and init, so each seed has the **same init and data order** as
    SBDC's seed (paired). Last-iterate test accuracy and test CE.
- **Seeds:** tuning 2 seeds per lr; final 10 paired seeds. (`l3-quick`: 1 tuning seed and 3 final seeds,
  reported as **indicative only**; the verdict uses `l3-full`.)
- **Rule:** let Δ_acc = SBDC − SGD test accuracy and Δ_CE = SGD − SBDC test CE, paired per seed, with 90% t-CI.
  The claim **holds** if both Δ_acc and Δ_CE have CI lower bound > 0. It **does not hold** if either CI includes 0
  or lies below 0. Strength: "strong" if the CI is clear of 0 by more than its half-width, "weak" otherwise; if SGD
  is significantly better (CI upper bound < 0) we say so.
- **Estimated time (written before the run):** about 3 h on this CPU. The real time was 40 min, because a run
  without the Clarke diagnostics and the per-epoch train-set evaluation takes about 90 s, not 4 min.

### Runs
- **Failed run, 2026-12-12T19:14Z:** `logs/L3_c4_full_20261212T191438Z.log`, `results/20261212T191438Z_full/`.
  The check passed (0.5103 vs 0.5103), then the script crashed writing `check.json`: a NumPy bool can't be written
  as JSON. Fix: cast to Python `float`/`bool` before writing. No setting, step or rule changed. The whole test was
  rerun from scratch.
- **Verdict run, 2026-12-12T19:16Z → 19:56Z:** `bash work/run.sh l3-full`. Log
  `logs/L3_c4_full_20261212T191645Z.log`, hardware `logs/hardware_local_20261212T191645Z.txt`, results
  `results/20261212T191645Z_full/` (`VERDICT.txt`, `summary.json`, `tuning.json`, `check.json`,
  `final_paired.csv`, and a per-run `*_epochs.csv` / `*.json` for each run). CPU, 8 threads.

- **Results:**
  | Setting | Paper | Ours | Source file |
  |---|---|---|---|
  | Check: SGD lr 0.1, seed 0, last-iterate test acc (vs L2) | — | 0.5103 vs L2's 0.5103 (diff 0.000 pts, pass) | `results/20261212T191645Z_full/check.json` |
  | Tuning, mean val acc (seeds 100, 101), lr 0.1 / 0.2 / 0.4 / 0.8 / 1.6 | not reported (one lr, 0.1) | 0.5004 / **0.5098** / 0.5022 / 0.5058 / 0.0979 (1.6 stuck at chance) | `results/20261212T191645Z_full/tuning.json` |
  | Selected lr | 0.1 | **0.2**, inside the grid, no extensions | same |
  | SBDC test acc, epoch 50, 10 seeds | 54.182 [53.66, 54.70] | 54.503 ± 0.282 (L2 runs) | `results/cifar10_bs4096_cpu/*bdc*_seed{0-9}_epoch_logs.csv` via `final_paired.csv` |
  | Tuned SGD (lr 0.2) test acc, 10 seeds | (untuned lr 0.1: 50.007 [49.31, 50.70]) | 50.590 ± 0.637 | `results/20261212T191645Z_full/final_paired.csv` |
  | SBDC / tuned SGD test CE | 1.337 / 1.422 (untuned) | 1.3243 ± 0.0064 / 1.4064 ± 0.0175 | `summary.json` |
  | **Δ acc, SBDC − tuned SGD, paired** | +4.18 (unpaired means, untuned SGD) | **+3.91 pts [90% CI +3.10, +4.73], 10/10 seeds positive** (min +1.89, seed 0) | `summary.json` → `delta_acc_pts` |
  | **Δ CE, tuned SGD − SBDC, paired** | +0.085 (untuned) | **+0.082 [90% CI +0.062, +0.103], 10/10 seeds positive** | `summary.json` → `delta_ce` |
  | Reference: Δ acc vs the paper's untuned SGD (L2 runs) | +4.18 | +4.59 [+3.93, +5.26] | `summary.json` → `reference_untuned_delta_acc_pts` |
- **Verdict:** **holds, strong.** Both paired CIs are clear of 0 by more than their half-width (acc: lower bound
  3.10 vs half-width 0.82; CE: 0.062 vs 0.020), and SBDC wins on all 10 seeds on both metrics. Tuning plain SGD's
  step size closes only about 0.7 points of the 4.6-point gap. Two cautions: (1) the validation scores for lr 0.1–0.8
  lie within 1 point of each other, while the two tuning seeds at one lr differ by up to 3 points (lr 0.4: 0.487 vs
  0.517), so which lr wins is decided by seed noise. That does not change the verdict: no plain-SGD step size in the
  grid scored above 51.0% on validation, and SBDC scores 54.5% on test. (2) SBDC's settings were not retuned and
  may themselves have been tuned on the test set (L1 `data_leakage`, open), which favours SBDC.
- **Kind of problem:** the suspected `unequal_tuning` does not explain the result: plain SGD with a tuned step size
  still loses clearly at equal epochs. `unstated_cost` (SBDC does ~151× the backward passes and takes ~19× the
  wall-clock, L2) and `weak_baseline` (no momentum) remain, but **were not tested here**: the momentum and
  200-epoch arms were dropped from scope.
- **Where the claim holds:** CIFAR10, the code's architecture (3072,1024,128,10) (not the one stated in the paper, L1),
  batch size 4096, 50 epochs, last iterate, against plain SGD with any constant step size from 0.1 to 0.8
  (validation accuracy 50.0–51.0%), on 10/10 paired seeds. Not shown: equal compute or wall-clock, SGD with momentum
  or a schedule, smaller batch sizes (the authors' own unreported bs 1024 run has the gap down to ~1 point, L1),
  FashionMNIST.
- **Rerun:** `bash papers/2604.17560/work/run.sh l3-full` (verdict run, ~40 min on an M1 Pro CPU);
  `bash papers/2604.17560/work/run.sh l3-quick` (1 tuning seed, 3 final seeds, indicative only, ~15 min). Both reuse
  the L2 SBDC runs in `results/cifar10_bs4096_cpu/`; to regenerate those first, run `bash papers/2604.17560/work/run.sh cifar`
  (~13 h).
