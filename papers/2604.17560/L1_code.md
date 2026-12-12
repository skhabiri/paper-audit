# L1 code audit: The Multi-Block DC Function Class: Theory, Algorithms, and Applications (2604.17560)

## Code
- Source: OpenReview supplementary material (no repository URL appears in the paper; see L0). The snapshot is in
  `papers/2604.17560/code/`. It is **not a git repository**, so there is no commit to pin; the snapshot is the
  OpenReview `supplementary.zip`, passed to the audit as a local folder. Found via the supplementary material (`code_elsewhere`).
  *(Corrected by hand after the run: an earlier version of `audit.sh` recorded the audit repository's own commit
  here by mistake.)*
  - Contents: `Neural Network/BDC_final.ipynb` (CIFAR10 SBDC vs SGD; executed, with outputs saved), `SDL/SDL_final.ipynb`
    (sparse dictionary learning; plot outputs only, no text outputs), `BDC_CameraReady.pdf` (a second copy of the paper.
    It was not read: PDF rendering is unavailable in this session, so any differences from `main.tex` are not checked).
  - I could not record file hashes in this session (shell hashing was not approved). L2 should record `shasum -a 256` of
    both notebooks before running them.
  - Citation convention: `NN:<n>` = `code/Neural Network/BDC_final.ipynb` line n, and `SDL:<n>` = `code/SDL/SDL_final.ipynb`
    line n. Both are raw lines of the .ipynb JSON file at this snapshot. `tex:<n>` = `paper/src/main.tex` line n.
  - **No code exists for:** C1 (pure theory); the ℓ-smoothness figure (California Housing, `tex:1588`); the FashionMNIST
    experiment at the paper's settings (see below); and the BDCA-vs-GD SDL comparison (Fig. `fig:sdl-loss-comparison`,
    `tex:1605-1622`). Only the data files `paper/src/Figs/blk_*.csv` and the image `SDL-GD-BDC-loss.png` exist for these.

## Paper vs code
| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C2 | ReLU BDC recursion | Box `tex:538-572`: Z₁⁺=σ(W₁x+b₁), Z₁⁻=0; p=σ(W)Z⁺+σ(−W)Z⁻+b; Z⁻'=σ(W)Z⁻+σ(−W)Z⁺; Z⁺'=max(p,Z⁻'); A, B with σ(±b_L) | `relu_bdc_AB`, NN:306-327, term for term the same | Yes |
| C2 | CE decomposition | h = a_y + 1ᵀb; g = LSE(E) + 1ᵀb + b_y (`tex:490-493`) | `bdc_ce_h_from_AB` NN:338-341, `bdc_ce_g_from_AB` NN:331-335 (E = A−B) | Yes |
| C2 | Exactness check | — | Sanity check on a toy net SMOKE_DIMS=(16,8,5,3) (NN:158, 360-381). Saved output: max\|logits−(A−B)\|=7.451e-08, \|CE−(g−h)\|=0 (NN:286-287). It compares against the ordinary `model(x)` forward, so the reference does not use the same formula | Partial: toy size only, no convexity check |
| C3 | Subproblem solve | Theory assumes exact block solves (`tex:586`) | Fixed 150 plain GD steps at a fixed step size, no stopping test (NN:857-869, 125) | No (as L0 says) |
| C4 | Block definition | θ_l = (W_l, b_l) | One `nn.Linear` per block (NN:259-264). One block is drawn uniformly at random per mini-batch (NN:1038) | Yes |
| C4 | SBDC update | Stochastic proximal BDC | u = ∇_i h on the mini-batch once (NN:848-849); inner loop on g − ⟨u,θ_i⟩ + ρ/2‖θ_i−θ_i^k‖² (NN:857-869) | Yes |
| C4 | CIFAR10 architecture | "(3×32×32,256,128,64,10)", four layers (`tex:1636`) | `dims=(3*32*32, 1024, 128, 10)`, three linear layers (NN:145); the run log prints `dims=(3072, 1024, 128, 10)` (NN:4636) | **No** |
| C4 | CIFAR10 batch size | 4096 (`tex:1633`, `tex:1045`) | Sweep `[1024, 2048, 4096]` (NN:120, 6906). All three were run with 10 seeds (NN:1464, 3049, 4634) | 4096 is one of three runs; the other two are not reported |
| C4 | CIFAR10 epochs | 50 | `EPOCHS_BY_BATCH_SIZE` = 50 (NN:121) | Yes |
| C4 | CIFAR10 SGD step | 1e-1 | `SGD_LR_BY_BATCH_SIZE[4096]=1e-1` (NN:122). `torch.optim.SGD(..., lr=...)` with no momentum, weight decay or schedule (NN:1006) | Yes (plain SGD confirmed) |
| C4 | CIFAR10 SBDC inner steps / step / ρ | 150 / 5e-3 / 1e-1 | `FIXED_BDC_INNER_ITERS=150` (NN:125), `BDC_INNER_LR[4096]=5e-3` (NN:123), `RHO[4096]=0.1` (NN:124) | Yes |
| C4 | Seeds | 10 random seeds | seeds `range(10)` (NN:126, 1125, 6934). Same init and the same data order for both methods at each seed (NN:1143-1156, 423-424) | Yes (a paired design is available) |
| C4 | Data / split | standard (*inferred* in L0) | torchvision train/test, normalize to [−1,1], no augmentation (NN:391-409). The test set is evaluated every epoch; the reported value is the last iterate (NN:994, 1055), with no early stopping | Yes |
| C4 | CIs | two-sided 90% Student-t over 10 runs (`tex:1638`) | t table, per method, unpaired (NN:1243-1293) | Yes |
| C4 | CIFAR10 headline numbers | SBDC test acc 54.182, SGD 50.007; test CE 1.337 vs 1.422 (L0, from `Data/*.csv`) | Saved summary table in the notebook: final_test_accuracy mean 0.541820 (bdc_bs4096) and 0.500070 (full_sgd_bs4096) (NN:6891, 6894); final_test_loss 1.336695 and 1.422005 (NN:6885, 6888) | **Yes, exactly.** The paper's CIFAR10 curves come from this notebook run |
| C4 | FashionMNIST architecture | (784,512,64,10) | `dims=(28*28, 512, 64, 10)` (NN:133) | Yes |
| C4 | FashionMNIST run | bs 4096, 100 epochs, SGD 8e-2, 50 inner steps, inner step 1e-2, ρ=1e-3 (`tex:1635-1636`) | Not run: `REQUESTED_DATASETS=["cifar10"]` (NN:127). If enabled, the config gives 50 epochs (NN:121, 175), 150 inner steps (NN:125), and for bs 4096: SGD 0.1, inner step 5e-3, ρ 0.1 (NN:122-124). None of the paper's FashionMNIST values except the architecture is in the code | **No** |
| C4 | Hardware | Apple M5 Pro, 48 GB (`tex:844`) | `cuda if available else cpu` (NN:36). Output "Using device: cpu" (NN:13); a macOS venv path appears in a warning (NN:1477) | Consistent (CPU on a Mac) |
| C5 | Synthetic data | m=10, l=32, n=100, 5 nonzeros, Y=D*X*, α=0.1, Q=5 (`tex:1601`) | SDL:75-81 (10, 32, 100, 5, no noise); α=0.1 (SDL:196); `Q = n_nonzero_coefs` (SDL:132); 700 iterations (SDL:101) | Yes. Q is set equal to the true sparsity (see flags) |
| C5 | X update | ℓ1: GD; ℓ1−ℓQ: DCA linearization then GD (`tex:1598`) | Subgradient descent with random sign at 0, step 1/(√(k+1)L), up to 100,000 steps until \|Δloss\|<tol (SDL:144-160, 611-629). s_Q is linearized once per outer iteration (SDL:131-141, 598-605) | Yes |
| C5 | D update | Frank–Wolfe with line search on unit-ℓ2 columns | FW with exact line search, gap < tol (SDL:164-183, 632-651) | Yes |
| C5 | Reconstruction error | "‖Y − DX‖_F²" (`tex:1598`) | `norm(Y-D@X)/norm(Y)`, relative and **not squared** (SDL:186, 653) | **No** (explains the 0.05–0.08 scale in L0) |
| C5 | Sparsity | "proportion of zeros in X" | fraction of entries with \|x\| ≤ 0.01 (SDL:187, 654) | **No** (threshold not stated) |
| C5 | Runs / band | 10 runs, "95% probabilistic bound" | 10 runs (SDL:209, 680); band = mean ± 2·std with np.std ddof=0 (SDL:274-297, 732-755): a ±2σ spread of runs, not a CI of the mean | Roughly (wording) |
| C5 | Seeds | — | No seed is set anywhere in SDL (SDL:21-27 and on). The synthetic Y is drawn once and shared by all 20 runs (SDL:80); runs differ only by random init; ℓ1 and ℓ1−ℓQ do not share inits | Not reproducible exactly |
| C5 | BSDS500 data | 200 train images, 50 patches 8×8, demean, unit-norm, drop zero patches | kagglehub download (SDL:443). The hard-coded path `/kaggle/input/...` ignores the returned path (SDL:477). Images are **resized** to 1024×1024 or 672×512 before patching (SDL:456-462, unstated). 200×50 patches (SDL:512-514); demean and normalize (SDL:534-543) | Mostly; resize unstated |
| C5 | BSDS500 α, l, Q, iters | α=0.2, l=256, Q=5 (`tex:1625`) | `alpha=0.2`, `n_components=256` (SDL:677-678); Q=5 default (SDL:572); 200 iterations (SDL:568); float32 on GPU if available (SDL:563, 577) | Yes (see α flag) |
| C5 | Saved file names | plotted `*_real_data_alpha_0_1.csv` | `to_csv` is commented out with the name `..._real_data_alpha_0_1.csv` (SDL:788, 867) while α=0.2 (SDL:677). The rec-error frames use column names `sparsities_L1/LQ` (SDL:403-411, 857-865), but the paper's CSVs have `rec_errors_L1/LQ` (`Data/rec_errors_*_alpha_0_1.csv` header) | The plotted files were not written by this exact code |
| C5 | BDCA vs GD | joint GD, η = 1/(‖D‖²+‖X‖²), projection, 3 runs (`tex:1605-1620`) | **No code** in the supplementary | Cannot check |
| C3 | ℓ-smoothness figure | 8×64×32×1 net, California Housing, 30 epochs, lr 0.5e-3, 10 oracle calls, δ=0.25 (`tex:1588`) | **No code** (data only: `paper/src/Figs/blk_*.csv`) | Cannot check |

## Flags
- **`paper_code_mismatch`: CIFAR10 architecture** (C4): confirmed, new. The paper states (3072,256,128,64,10) (`tex:1636`).
  The code and the run that produced the paper's numbers use (3072,1024,128,10) (NN:145, 4636; numbers match at NN:6891, 6894).
  The model is about 3.3M parameters instead of about 0.83M (*inferred* from the layer sizes). The figure itself is
  consistent with the code; the text describes a different model.
- **`paper_code_mismatch`: FashionMNIST settings** (C4): confirmed, new. No FashionMNIST run exists in the supplementary.
  The code as shipped cannot produce the stated 100 epochs, 50 inner steps, 1e-2 inner step, ρ=1e-3 or SGD 8e-2
  (NN:121-127). The FashionMNIST "comparable" result rests only on `Data/fashion_*_rebuttal.csv` with no code behind it.
- **`paper_code_mismatch`: exact vs approximate subproblems** (C3/C4): confirmed. Fixed 150 inner GD steps with no
  convergence test (NN:857-869). The SDL solver uses tolerance-based inner loops (SDL:157, 173, 625, 640), which is closer
  to the analysed algorithm.
- **`unstated_cost`** (C4): confirmed. The code counts it itself: `approx_backward_passes_per_update` = 1 + inner_iters
  for BDC (NN:112-116). At bs 4096 the log shows `approx_bwd=98150` for SBDC vs `650` for SGD after 50 epochs (NN:6213,
  6136), about 151× more backward passes. Each BDC pass also runs the A/B forward, which has about twice the matmuls of a
  plain forward (NN:310-327). The paper reports equal epochs only. This counter is not in the paper's figure CSVs.
- **`unequal_tuning`** (C4): confirmed. Both methods get one value per batch size with no sweep in the code (NN:122-124).
  SBDC has three batch-specific settings (inner step, ρ, and inner iterations fixed at 150); SGD has one. How the values
  were chosen is not in the code. The unreported batch-size runs suggest SGD at bs 4096 is under-trained (650 updates):
  SGD reaches 0.527930 test accuracy at bs 1024 (NN:6892) vs 0.500070 at bs 4096 (NN:6894).
- **`weak_baseline`** (C4): confirmed. Plain `torch.optim.SGD` with no momentum, weight decay or schedule (NN:1006).
- **`weak_statistics`** (C4): open, but largely cleared for CIFAR10 at bs 4096. The paper uses unpaired per-method t-intervals
  (NN:1258-1293), but the design is paired (same init and data order per seed, NN:1143-1156). The per-seed final test
  accuracies in the log give the paired differences (SBDC − SGD), which I computed by hand from NN:4714/4791, 4872/4949,
  5030/5107, 5188/5265, 5346/5423, 5504/5581, 5662/5739, 5820/5897, 5978/6055, 6136/6213. All 10 are positive (smallest
  +2.6 points, seed 4: 0.5194 vs 0.4933). L2 should recompute these from the CSVs with a script. FashionMNIST cannot be
  checked (no code, no per-seed data).
- **`selective_reporting`** (C4): confirmed, but the omitted runs do not reverse the result. The notebook ran bs 1024, 2048 and
  4096 (NN:1464, 3049, 4634); the paper reports only 4096 and gives a theory-based reason for the large batch (`tex:1045-1046`).
  Unreported means (NN:6889-6894): bs 1024 SBDC 0.537540 vs SGD 0.527930 (gap about 1.0 point); bs 2048 0.544620 vs 0.515250
  (2.9); bs 4096 0.541820 vs 0.500070 (4.2). By hand from the per-seed logs, at bs 1024 SBDC wins on 8 of 10 seeds (it
  loses on seed 3: 0.5361 vs 0.5380, NN:2095/2018; and seed 8: 0.5358 vs 0.5457, NN:2885/2808). The gap shrinks as the batch
  gets smaller, which is where SGD gets more updates.
- **Provenance of the CIFAR10 SGD curve** (`selective_reporting` / provenance, C4): cleared. The differently named
  `cifar10_mc_results_sgd_*_pct.csv` has the same epoch-50 mean test accuracy (50.007) and CE (1.422) as the notebook's
  `full_sgd_bs4096_lr0p1` row (NN:6894, 6888). The SBDC file matches `bdc_bs4096` (NN:6891, 6885). Both come from the same
  sweep with shared seeds and inits.
- **`hardware_dependence`** (C4): cleared. No device-specific code: CPU/CUDA fallback (NN:36, SDL:563). No wall-clock
  claims. Minor: the SDL notebook's metadata says Colab with a T4 GPU (SDL:872-877) and it uses Kaggle paths (SDL:477),
  which contradicts "All numerical experiments were conducted on a Mac" (`tex:844`) (*inferred*: SDL was run on Colab).
- **`numerics`** (C2): mostly cleared for the reported numbers, open for training. Evaluation uses the ordinary forward
  `model(x)` (NN:488), so A−B cancellation cannot affect the reported accuracy or CE. Training gradients go through
  g and h built from A and B separately (NN:848, 859), in float32 (torch default; no dtype set in NN). Cancellation is only
  checked on the toy (16,8,5,3) net (NN:286). L2 can log max|A|, max|B| and |A−B−logits| on the CIFAR net during training.
- **`paper_code_mismatch`: BSDS500 α** (C5): mostly cleared. The code sets `alpha=0.2` (SDL:677), as the text says
  (`tex:1625`). The `alpha_0_1` in the file name comes from a commented-out save line (SDL:788, 867) and is *inferred* to
  be a stale label. It is still open in the strict sense: the plotted CSVs were not written by this code (different column
  names, see table), and with no seeds and no saved text output, the α of the plotted run cannot be proven.
- **`paper_code_mismatch`: reconstruction-error definition** (C5): confirmed. Relative, unsquared Frobenius norm (SDL:186, 653)
  vs "‖Y−DX‖_F²" (`tex:1598`). This changes the scale, not the order of the two methods.
- **`paper_code_mismatch`: sparsity metric** (C5): confirmed, new. "Proportion of zeros" is really the fraction with
  |x| ≤ 0.01 (SDL:187, 654). The X update is a subgradient method that never sets entries exactly to zero (SDL:147-152), so
  the threshold drives the metric. The sparsity claim (0.9747 vs 0.9786 on BSDS500) depends on this unstated cutoff.
- **`unequal_tuning`: oracle Q** (C5, synthetic): new, confirmed. `Q = n_nonzero_coefs` (SDL:132) sets the ℓQ term to the
  true number of nonzeros per column (5) used to generate the data (SDL:78). The ℓ1 baseline gets no comparable
  information, and α=0.1 is shared and not tuned for either method (SDL:196). *Inferred:* the ℓ1−ℓQ term removes the
  shrinkage on the top-Q entries, which lowers reconstruction error by design when Q matches the truth.
- **`weak_statistics`** (C5): confirmed. No seeds (SDL, whole file). One synthetic dataset shared by all runs (SDL:80).
  The band is ±2 population std of 10 runs (SDL:276, 288), not a CI of the difference. The BDCA-vs-GD figure (3 runs) has
  no code.
- **`unstated_cost` / `unequal_tuning` / `weak_baseline` (BDCA vs GD)** (C5): open. There is no code for the GD comparison,
  so these cannot be checked. By construction, one BDCA "iteration" includes up to 100,000 inner X steps and an FW loop
  (SDL:144, 164), so a per-iteration comparison with one joint GD step is very unequal in compute (*inferred*).
- **`selective_reporting`** (C3, ℓ-smoothness evidence): open. No code; only `Figs/blk_*.csv`.
- **`data_leakage`** (C4): open, no evidence either way. The test set is evaluated every epoch (NN:1055) and the last
  iterate is reported (NN:994), so there is no early stopping on test. How the batch-specific ρ, inner step and SGD step
  (NN:122-124) were chosen is not recorded.
- **C1 scope (abstract over-claims the theorem)**: not a code question. No code exists; this stays for L2/L3 symbolic checks.

## For L2
- Environment: the authors used Python 3.14.4 (NN:7040) in a venv. A warning mentions NumPy 2.4 (NN:1477). The torch and
  torchvision versions are not recorded. Packages: torch, torchvision, numpy, pandas, matplotlib, plus IPython (`display`,
  NN:1449, 7016). For SDL: numpy, pandas, matplotlib, torch, opencv-python (`cv2`), kagglehub (SDL:21-27). Use a uv project in
  `papers/2604.17560/work/` with jupyter/nbconvert to execute copies of the notebooks. Pin and record the torch version.
- Hardware: CPU is enough for correctness (the authors ran on CPU, NN:13), but CIFAR10 SBDC is costly (see cost). One GPU
  is advised for the CIFAR10 bs-4096 run. SDL synthetic runs on CPU; BSDS500 runs on CPU or GPU (the authors used a Colab T4).
- Data: CIFAR10 (~170 MB) and FashionMNIST (~30 MB) download automatically through torchvision into `./data` (NN:86, 398-406).
  BSDS500 comes from Kaggle `balraj98/berkeley-segmentation-dataset-500-bsds500` through kagglehub (SDL:443) and needs Kaggle
  credentials. The copy must replace the hard-coded `/kaggle/input/...` (SDL:477) with the returned `path`.
- Command for each headline number (all in `work/` copies, never editing `code/`; every change noted):
  - **C4 CIFAR10 (54.182 vs 50.007):** a copy of `BDC_final.ipynb` with `RUN_BATCH_SIZES=[4096]` (NN:6906), run with
    `uv run jupyter nbconvert --to notebook --execute work/BDC_cifar_bs4096.ipynb 2>&1 | tee papers/2604.17560/logs/L2_cifar_bs4096_<UTC>.log`.
    Output: `results_bdc_ce_variant_sweep_clarke/cifar10_bs4096_sgd_bdc_batch_sweep_{epoch_logs,last_iterate_clarke_summary}.csv`
    (NN:1222-1228). Compare the epoch-50 mean `test_accuracy` and `test_loss` per method with NN:6891/6894 and the paper CSVs.
    Optional savings: set `track_weak_clarke_during_training=False` and `clarke_compute_full=False`. These diagnostics use
    their own generators (NN:556-562, 942) and *should not* change the training path (*inferred*; check on one seed first).
    The full 3-batch-size sweep (as shipped) reproduces the unreported runs.
  - **C4 FashionMNIST (86.753 vs 86.218):** no authors' code exists. The closest option is a copy with
    `REQUESTED_DATASETS=["fashionmnist"]`, bs 4096, `epochs=100`, inner iterations 50, inner step 1e-2, ρ=1e-3, SGD 8e-2
    (all from `tex:1635-1636`, none in the code). This is a reconstruction from the paper's text, not a reproduction; a mismatch would be weak evidence.
  - **C5 synthetic SDL (rec. error 0.0839 vs 0.0488; sparsity 0.8265 vs 0.8352):** a copy of `SDL_final.ipynb` (synthetic
    cells only) with a fixed `np.random.seed`, the `to_csv` lines enabled (SDL:334, 414), and the column names fixed.
    Compare iteration 699 with `Data/rec_errors_3_alpha_0_1.csv` and `Data/sparsities_3_alpha_0_1.csv`. Without the original
    seeds, expect a match within the ±2σ band only, not to the digit.
  - **C5 BSDS500 (0.4592 vs 0.4109; 0.97470 vs 0.97857):** the same notebook's BSDS cells with the path fix, α=0.2 as shipped.
    Compare iteration 199 with `Data/*_real_data_alpha_0_1.csv`. Also run α=0.1 once to settle the α flag.
  - **C5 BDCA vs GD, C3 ℓ-smoothness figure:** no authors' code. These cannot be reproduced; they can only be reimplemented
    in L3.
  - **C1, C2:** no experiment to reproduce. C2 is a numeric exactness and convexity check of `relu_bdc_AB` (NN:292-328) on the
    CIFAR-sized net (L3). C1 is a symbolic expansion of `tex:401-405` (L3).
- Estimated cost (*inferred*, order of magnitude): the CIFAR10 net has about 3.3M parameters (NN:145). One SBDC run at bs 4096
  is 98,150 block backward passes on 4096 samples (NN:6213). That is about 4e8 sample-passes at roughly 4e7 FLOP each with
  the doubled A/B forward, or about 1.6e16 FLOP. Roughly 0.5–1 GPU-hour per seed, so 5–10 GPU-hours for 10 seeds. On a laptop CPU
  (the authors' setup) it would take days. SGD is under 1% of that. The full 3-batch-size sweep costs about 3×. FashionMNIST
  (0.44M parameters, 100 epochs, 50 inner steps) costs about one third of a CIFAR run per seed. SDL synthetic: CPU minutes.
  BSDS500: up to 100,000 inner steps per outer iteration × 200 iterations × 20 runs on a 64×10,000 matrix, so 1–several hours
  on CPU.

## Suggested next step
- **C4 CIFAR10 deserves L2, then L3.** The authors' notebook reproduces the paper's exact numbers (NN:6891, 6894), so L2 is
  a direct reproduction (one seed first, then all 10). The real question is for L3: (a) the 151× backward-pass gap
  (NN:6213 vs 6136) calls for a compute-matched comparison; (b) SGD needs a step-size sweep (and momentum) at bs 4096; and (c)
  the paper should report the bs 1024/2048 results, where the gap falls to about 1 point at bs 1024. Note for the report: the
  stated CIFAR10 architecture is wrong (the result is for (3072,1024,128,10)).
- **C4 FashionMNIST:** only a reconstruction is possible (no code). The paper's claim is only "comparable", so the
  stakes are low. Run it once at the paper's settings if budget allows; otherwise report it as "no code, not checked".
- **C5:** L2 on synthetic data (cheap) and BSDS500 (moderate), then L3 tests that (i) give ℓ1 a tuned α and/or give ℓ1−ℓQ a
  wrong Q (Q≠5), (ii) vary the sparsity threshold 0.01, and (iii) for BDCA vs GD, compare objective against gradient
  evaluations with a tuned GD step (our own implementation, since no code exists).
- **C1, C2:** cheap L3 checks with no reproduction needed: symbolic expansion of the identity at `tex:401-405`, and exactness
  plus midpoint convexity of each A/B coordinate per block on the CIFAR-sized net in float32 and float64.
- **C3:** a small quadratic or CP-tensor bound check (L3). The ℓ-smoothness figure has no code and is reported as unverified.
