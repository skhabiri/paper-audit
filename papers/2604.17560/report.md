# Audit report: The Multi-Block DC Function Class: Theory, Algorithms, and Applications

**Paper:** Pouria Fatemi, Hoomaan Maskan (equal contribution), Alp Yurtsever, Suvrit Sra (TU Munich / MCML, Umeå University, Uppsala University), NeurIPS 2026 submission (*inferred* from `neurips_2026.sty`; L0_read.md), arXiv 2604.17560 · **Code:** none found in the paper. The audited code is the OpenReview supplementary (not a git repository, so no commit; L1_code.md) · **Audited:** 2026-12-11
**Deepest level reached:** L1 code audit

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: DC decompositions of monomials need exponentially more atoms than BDC decompositions | not tested | The theorem covers monomials with one atom dictionary (power atoms) only, but the abstract says polynomials and tensor factorization "must have" exponential DC size (L0). The 4-atom "trivial blocks" count may not use the same atom measure as the DC count (*inferred*, L0). No code exists (L1). | L1 |
| C2: Explicit layer-wise BDC decomposition of deep ReLU networks (and of the MSE/CE losses) | not tested | The code matches the paper's recursion term for term (L1). Exactness is checked only on a toy (16,8,5,3) net, and convexity is never checked (L1). Float32 cancellation in A−B cannot affect the reported accuracy, but is open for training (L1). | L1 |
| C3: Non-asymptotic convergence rates for (proximal, stochastic) BDCA | not tested | The theory assumes exact block solves; the CIFAR10 code uses a fixed 150 inner GD steps with no stopping test (confirmed, L1). The ℓ-smoothness assumption is backed by one regression network and has no code (L0, L1). | L1 |
| C4: Stochastic proximal BDCA beats SGD on CIFAR10 and matches it on FashionMNIST | not tested | SBDC uses about 151× more backward passes than SGD at "equal epochs" (confirmed, L1). Baseline is plain SGD with one untuned step size (confirmed). The paper's CIFAR10 architecture is not the one that produced the numbers (confirmed). No FashionMNIST code exists (confirmed). Batch sizes 1024 and 2048 were run but not reported; the gap falls from 4.2 to about 1.0 point at bs 1024 (L1). | L1 |
| C5: BDCA with the nonconvex ℓ1−ℓQ regularizer gives lower reconstruction error and sparser codes (and beats GD) | not tested | ℓ1−ℓQ is given the true sparsity Q=5 on synthetic data (confirmed, L1). Reconstruction error and sparsity are defined differently in the code than in the paper (confirmed). No seeds. The plotted CSVs were not written by the shipped code. No code for the BDCA-vs-GD comparison, which uses 3 runs and counts per iteration (L0, L1). | L1 |

The paper introduces "block DC" functions and claims they can be exponentially more compact than ordinary DC decompositions, that deep ReLU networks have an explicit block DC form, that a block DC algorithm has proven convergence rates, and that it beats SGD on CIFAR10 and improves sparse dictionary learning. The audit read the paper (L0) and the authors' supplementary notebooks (L1); nothing was reproduced (L2) or tested (L3), so no claim is tested. The authors' notebook does contain the exact CIFAR10 numbers in the paper, but the code shows that the CIFAR10 win comes with about 151× more backward passes against an untuned plain-SGD baseline, the stated architecture is wrong, and the FashionMNIST and BDCA-vs-GD results have no code behind them; treat the empirical claims (C4, C5) with caution.

## 2. Claims
### C1: DC decompositions of monomials need exponentially more atoms than BDC decompositions
- **Claim:** "we prove that for a specific atom dictionary, \bdc representations can be \textbf{\emph{exponentially smaller}} in complexity than \dc (\Cref{prop:dc_complexity})" (Introduction, contribution (i), `main.tex:264`); Theorem `prop:dc_complexity`: "If \(s\) is even and atoms are of the form \((u^\top \bm\theta)^s\), then $\prod_{i=2}^n (b_i+1)\le N \le \Big\lfloor \tfrac12 \prod_{i=1}^n (b_i+1)\Big\rfloor.$ If \(s\) is odd and atoms are of the form \((u^\top \bm\theta+\kappa)^{s+1}\), then $N=\prod_{i=1}^n (b_i+1).$" (Sec. 3.1, `main.tex:379-392`)
- **Compared against:** global DC decompositions with the same atom dictionary (power atoms, linked to Waring rank), "for a fixed atom dictionary" (`main.tex:321`). Pure theory; proof in App. `app:proof_dc_complexity` (`main.tex:1696-1871`).
- **Concerns:**
  - Scope (abstract over-claims the theorem): **open.** The abstract says "standard models (e.g., polynomials and tensor factorization) \emph{must have} \dc decompositions of exponential size" (`main.tex:247`); the theorem covers monomials with power atoms only (L0_read.md). Not a code question (L1_code.md).
  - Atom measure: **open.** *Inferred:* counting $\theta_i^{b_i}$ as one atom per block for the 4-atom BDC example is not the same measure as the DC count $N$ (L0_read.md).
  - No code exists for C1 (L1_code.md).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | $\theta_1\theta_2\theta_3^2\theta_4^4$, DC atoms (lower bound) | at least 30 | not run | L0_read.md (`main.tex:397-399`) |
  | Same monomial, BDC with trivial blocks | 4 atoms | not run | L0_read.md (`main.tex:397-399`) |
  | Same monomial, BDC with two blocks | 2 + 7 = 9 atoms | not run | L0_read.md (`main.tex:397-405`) |
- **Verdict:** not tested, no strength (L2 and L3 not run).
- **Where it holds:** not tested

### C2: Explicit layer-wise BDC decomposition of deep ReLU networks (and of the MSE/CE losses)
- **Claim:** "For each block $\theta_l = (  W_l,  b_l)$, the construction in \eqref{equ:relu-bdc-dec} gives functions $ A(\bm\theta)$ and $ B(\bm\theta)$ such that each coordinate of $ A(\cdot\; ; \bar{\bm\theta}_l)$ and $B(\cdot\; ; \bar{\bm\theta}_l)$ is nonnegative and convex in $ \theta_l$, and we have $F_{  x}(\bm\theta)= A(\bm\theta)-B(\bm\theta)$." (Theorem `thm:bdc-struct-Relu`, Sec. 3.4, `main.tex:579-582`); "a result with no known equivalent in the \dc class" (Abstract, `main.tex:248`)
- **Compared against:** existing explicit DC decompositions, "available mainly for \emph{shallow} networks" (`main.tex:583`). Theory; CE corollary at `main.tex:484-495`, MSE form at `main.tex:415-419` (needs $y\ge 0$).
- **Concerns:**
  - Code fidelity: **cleared.** `relu_bdc_AB` (NN:306-327) matches the box at `tex:538-572` term for term; the CE parts match `tex:490-493` (NN:331-341) (L1_code.md).
  - Exactness/convexity check: **open.** The only check is on a toy (16,8,5,3) net: max|logits−(A−B)|=7.451e-08, |CE−(g−h)|=0 (NN:286-287, authors' saved output). No convexity check exists (L1_code.md).
  - `numerics`: **cleared for reported numbers, open for training.** Evaluation uses the ordinary forward (NN:488), so cancellation cannot affect reported accuracy or CE; training gradients go through A and B separately in float32 (NN:848, 859) (L1_code.md).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Toy (16,8,5,3) net, max\|logits−(A−B)\| | not stated | not run (authors' saved output: 7.451e-08) | L1_code.md (NN:286-287) |
- **Verdict:** not tested, no strength (L2 and L3 not run).
- **Where it holds:** not tested

### C3: Non-asymptotic convergence rates for (proximal, stochastic) BDCA
- **Claim:** "$\min_{0 \leq k<K} \mathbb E \left[\mathcal{\bm G}^2(\bm\theta^k)\right] \leq \frac{2Ln}{K} \left(f(\bm{\theta}^0) - f^\star\right)$" (Prop. `corr:BDC_lsmooth_convergence`, Sec. 4.1, `main.tex:614-622`); under ℓ-smoothness "$\min_{0 \leq k < K} \mathbb E\!\left[\mathcal G^2(\bm\theta^k)\right] \leq \frac{2n(L+\rho)}{K} \bigl(f(\bm\theta^0)-f^\star\bigr)$" (Theorem `thm_bdc_gen_smooth_convergence`, `main.tex:754-774`); stochastic: "requires $K=\mathcal O(n^2/\epsilon^4)$ iterations" (Theorem `thm:sbdc_convergence`, `main.tex:823-836`)
- **Compared against:** prior DCA rates $\mathcal O(1/k)$ (`main.tex:344-345`) and the ℓ-smooth GD analysis of Li et al. 2024 (`main.tex:775`). Assumes exact subproblem solutions (`main.tex:586`), R-Lipschitz $h_i$, ℓ-smooth $g_i$ with subquadratic ℓ, and a bound $H$ on $h$ (`main.tex:759-762`).
- **Concerns:**
  - `paper_code_mismatch` (exact vs approximate subproblems): **confirmed.** CIFAR10 code runs a fixed 150 inner GD steps with no convergence test (NN:857-869, 125). The SDL solver uses tolerance-based inner loops (SDL:157, 173, 625, 640), closer to the analysed algorithm (L1_code.md).
  - `selective_reporting` (ℓ-smoothness evidence): **open.** Supported only by one 8×64×32×1 network on California Housing (`main.tex:1588`); not tested on the CE networks of C4 (L0_read.md). No code, only `paper/src/Figs/blk_*.csv` (L1_code.md).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | L-smooth BDCA bound | $2Ln(f(\theta^0)-f^\star)/K$ | not run | L0_read.md (`main.tex:614-622`) |
  | Stochastic BDCA iteration complexity | $\mathcal O(n^2/\epsilon^4)$ | not run | L0_read.md (`main.tex:823-836`) |
- **Verdict:** not tested, no strength (L2 and L3 not run).
- **Where it holds:** not tested

### C4: Stochastic proximal BDCA beats SGD on CIFAR10 and matches it on FashionMNIST
- **Claim:** "On \textsc{FashionMNIST}, \Cref{eqn:stochastic_multi-block_update} and SGD attain comparable test performance. On CIFAR10, \Cref{eqn:stochastic_multi-block_update} attains lower test cross-entropy and higher test accuracy under the reported settings." (Sec. 5, `main.tex:1047-1048`; Fig. `fig:NN`)
- **Compared against:** plain SGD at the same batch size (4096) and epochs; SGD step 8e-2 (FashionMNIST) and 1e-1 (CIFAR10) (`main.tex:1636`). 10 seeds, unpaired two-sided 90% t-intervals (`main.tex:1633-1639`).
- **Concerns:**
  - `unstated_cost`: **confirmed.** The code's own counter shows `approx_bwd=98150` for SBDC vs `650` for SGD after 50 epochs at bs 4096, about 151× (NN:6213, 6136). Each BDC pass also runs the A/B forward, about twice the matmuls (NN:310-327). The paper reports equal epochs only (L1_code.md).
  - `unequal_tuning`: **confirmed.** SBDC has three batch-specific settings, SGD one; no sweep in the code and no record of how values were chosen (NN:122-124). SGD reaches 52.79% at bs 1024 vs 50.01% at bs 4096 (NN:6892, 6894), suggesting it is under-trained at 650 updates (L1_code.md).
  - `weak_baseline`: **confirmed.** `torch.optim.SGD` with no momentum, weight decay or schedule (NN:1006) (L1_code.md).
  - `paper_code_mismatch` (CIFAR10 architecture): **confirmed.** Paper states (3072,256,128,64,10) (`tex:1636`); the run that produced the paper's numbers used (3072,1024,128,10) (NN:145, 4636), about 3.3M vs 0.83M parameters (*inferred*) (L1_code.md).
  - `paper_code_mismatch` (FashionMNIST): **confirmed.** No FashionMNIST run exists; the shipped config cannot produce the stated 100 epochs, 50 inner steps, 1e-2 inner step, ρ=1e-3 or SGD 8e-2 (NN:121-127). The result rests only on `Data/fashion_*_rebuttal.csv` (L1_code.md).
  - `selective_reporting` (batch sizes): **confirmed, does not reverse the result.** bs 1024, 2048 and 4096 were all run (NN:1464, 3049, 4634); only 4096 is reported. Gap: 1.0 / 2.9 / 4.2 points; at bs 1024 SBDC wins on 8 of 10 seeds (NN:6889-6894, by hand) (L1_code.md).
  - `weak_statistics`: **largely cleared for CIFAR10 bs 4096.** Same init and data order per seed (NN:1143-1156); all 10 paired differences are positive, smallest +2.6 points (seed 4), computed by hand from the log (L1_code.md). FashionMNIST cannot be checked; its 0.5-point gap lies inside SBDC's interval, consistent with "comparable" (L0_read.md).
  - Provenance of the CIFAR10 SGD curve: **cleared.** The `*_pct.csv` file matches the notebook's `full_sgd_bs4096_lr0p1` row (NN:6894, 6888) (L1_code.md).
  - `hardware_dependence`: **cleared.** CPU/CUDA fallback, no wall-clock claims (NN:36) (L1_code.md).
  - `data_leakage`: **open, no evidence either way.** Last iterate is reported, no early stopping on test (NN:994, 1055); how ρ, inner step and SGD step were chosen is not recorded (L1_code.md).
  - Train/test gap: *inferred*, CIFAR10 train accuracy 71.02 vs 53.91 suggests much of the test gain may be faster per-epoch fitting from extra compute (L0_read.md).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | CIFAR10, bs 4096, epoch 50, test accuracy (SBDC vs SGD) | 54.182 vs 50.007 | not run (authors' saved notebook: 0.541820 vs 0.500070, exact match) | L0_read.md (`Data/cifar10_results_test_by_epoch_rebuttal.csv`, `Data/cifar10_mc_results_sgd_test_by_epoch_pct.csv`); L1_code.md (NN:6891, 6894) |
  | CIFAR10, bs 4096, epoch 50, test CE | 1.337 vs 1.422 | not run (authors' saved notebook: 1.336695 vs 1.422005) | L0_read.md; L1_code.md (NN:6885, 6888) |
  | CIFAR10, bs 4096, epoch 50, train accuracy | 71.02 vs 53.91 | not run | L0_read.md (`Data/cifar10_results_train_by_epoch_rebuttal.csv`, `Data/cifar10_mc_results_sgd_train_by_epoch_pct.csv`) |
  | CIFAR10, bs 2048, test accuracy (unreported) | — | not run (authors' saved notebook: 0.544620 vs 0.515250) | L1_code.md (NN:6889-6894) |
  | CIFAR10, bs 1024, test accuracy (unreported) | — | not run (authors' saved notebook: 0.537540 vs 0.527930) | L1_code.md (NN:6889-6894) |
  | FashionMNIST, bs 4096, epoch 100, test accuracy | 86.753 vs 86.218 | not run (no code) | L0_read.md (`Data/fashion_test_ce_acc_with_ci_rebuttal.csv`, `Data/fashion_test_ce_acc_with_ci_sgd_rebuttal.csv`) |
  | FashionMNIST, test CE | 0.376 vs 0.382 | not run (no code) | L0_read.md (same files) |
- **Verdict:** not tested, no strength (L2 and L3 not run).
- **Where it holds:** not tested

### C5: BDCA with the nonconvex ℓ1−ℓQ regularizer gives lower reconstruction error and sparser codes (and beats GD)
- **Claim:** "The nonconvex $\ell_1-\ell_Q$ formulation yields both lower reconstruction error and sparser codes." (Fig. `fig:SDL` caption, `main.tex:1011`); "\bdca converges faster and attains a lower objective value compared to GD." (App. `app:simulation_sdl`, `main.tex:1622`, Fig. `fig:sdl-loss-comparison`)
- **Compared against:** (a) the convex ℓ1 regularizer with the same alternating scheme (`main.tex:1598`); (b) joint full-batch GD with step $1/(\|D\|_2^2 + \|X\|_2^2)$ and column projection, 3 runs (`main.tex:1609-1620`). Synthetic: m=10, l=32, n=100, 5 nonzeros, α=0.1, Q=5 (`main.tex:1601`); BSDS500: α=0.2, Q=5, l=256 (`main.tex:1625`).
- **Concerns:**
  - `unequal_tuning` (oracle Q): **confirmed.** `Q = n_nonzero_coefs` (SDL:132) sets the ℓQ term to the true sparsity used to make the data (SDL:78); α=0.1 is shared and not tuned for either method (SDL:196) (L1_code.md).
  - `paper_code_mismatch` (reconstruction error): **confirmed.** Code uses relative, unsquared `norm(Y-D@X)/norm(Y)` (SDL:186, 653), not "‖Y−DX‖_F²". Changes the scale, not the order (L1_code.md).
  - `paper_code_mismatch` (sparsity): **confirmed.** "Proportion of zeros" is the fraction with |x| ≤ 0.01 (SDL:187, 654); the subgradient X update never sets entries exactly to zero (SDL:147-152), so the unstated threshold drives the metric (L1_code.md).
  - `paper_code_mismatch` (BSDS500 α): **mostly cleared, open strictly.** Code sets `alpha=0.2` (SDL:677); `alpha_0_1` in the file name comes from a commented-out save line (SDL:788, 867), *inferred* stale. The plotted CSVs have different column names from what the code writes (SDL:403-411, 857-865), so they were not written by this code (L1_code.md).
  - `weak_statistics`: **confirmed.** No seeds anywhere (SDL:21-27 on); one synthetic dataset shared by all runs (SDL:80); band is ±2 population std of 10 runs (SDL:276, 288), not a CI. BSDS500 sparsity gap is small (0.9747 vs 0.9786) (L0_read.md, L1_code.md).
  - `unstated_cost` / `unequal_tuning` / `weak_baseline` (BDCA vs GD): **open.** No code for the GD comparison. *Inferred:* one BDCA iteration includes up to 100,000 inner X steps and an FW loop (SDL:144, 164), against one joint GD step (L1_code.md).
  - `selective_reporting`: the GD comparison is only in the appendix and only on synthetic data (`main.tex:1607`) (L0_read.md).
  - Minor: BSDS500 images are resized before patching, which is not stated (SDL:456-462) (L1_code.md).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Synthetic, iter 699, reconstruction error (ℓ1 vs ℓ1−ℓQ) | 0.0839 vs 0.0488 | not run | L0_read.md (`Data/rec_errors_3_alpha_0_1.csv`) |
  | Synthetic, iter 699, sparsity (true 0.84375) | 0.8265 vs 0.8352 | not run | L0_read.md (`Data/sparsities_3_alpha_0_1.csv`) |
  | BSDS500, iter 199, reconstruction error | 0.4592 vs 0.4109 | not run | L0_read.md (`Data/rec_errors_real_data_alpha_0_1.csv`) |
  | BSDS500, iter 199, sparsity | 0.97470 vs 0.97857 | not run | L0_read.md (`Data/sparsities_real_data_alpha_0_1.csv`) |
  | BDCA vs GD, synthetic, objective | "converges faster and attains a lower objective value" | not run (no code) | L0_read.md (`main.tex:1622`) |
- **Verdict:** not tested, no strength (L2 and L3 not run).
- **Where it holds:** not tested

## 3. Paper vs code
Differences that matter, from L1_code.md. `NN:<n>` = `code/Neural Network/BDC_final.ipynb` line n, `SDL:<n>` = `code/SDL/SDL_final.ipynb` line n (raw .ipynb JSON lines), `tex:<n>` = `paper/src/main.tex` line n.

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C2 | Exactness check | — | Toy SMOKE_DIMS=(16,8,5,3) only (NN:158, 360-381); max\|logits−(A−B)\|=7.451e-08 (NN:286-287) | Partial: toy size only, no convexity check |
| C3 | Subproblem solve | Exact block solves (`tex:586`) | Fixed 150 plain GD steps, fixed step, no stopping test (NN:857-869, 125) | No |
| C4 | CIFAR10 architecture | (3072,256,128,64,10), four layers (`tex:1636`) | `dims=(3*32*32, 1024, 128, 10)`, three layers (NN:145, 4636) | **No** |
| C4 | CIFAR10 batch size | 4096 (`tex:1633`, `tex:1045`) | Sweep `[1024, 2048, 4096]`, all run with 10 seeds (NN:120, 1464, 3049, 4634, 6906) | 4096 is one of three runs; the other two are not reported |
| C4 | CIFAR10 headline numbers | 54.182 vs 50.007; CE 1.337 vs 1.422 | 0.541820 vs 0.500070 (NN:6891, 6894); 1.336695 vs 1.422005 (NN:6885, 6888) | **Yes, exactly** |
| C4 | FashionMNIST run | bs 4096, 100 epochs, SGD 8e-2, 50 inner steps, inner step 1e-2, ρ=1e-3 (`tex:1635-1636`) | Not run: `REQUESTED_DATASETS=["cifar10"]` (NN:127); config gives 50 epochs, 150 inner steps, SGD 0.1, inner step 5e-3, ρ 0.1 (NN:121-125) | **No** |
| C4 | SGD baseline | step 1e-1 | `torch.optim.SGD(..., lr=...)`, no momentum, weight decay or schedule (NN:1006) | Yes (plain SGD confirmed) |
| C5 | Q in ℓ1−ℓQ | Q=5 | `Q = n_nonzero_coefs` (SDL:132), the true sparsity | Yes (oracle value) |
| C5 | Reconstruction error | "‖Y − DX‖_F²" (`tex:1598`) | `norm(Y-D@X)/norm(Y)`, relative, not squared (SDL:186, 653) | **No** |
| C5 | Sparsity | "proportion of zeros in X" | fraction with \|x\| ≤ 0.01 (SDL:187, 654) | **No** |
| C5 | Runs / band | 10 runs, "95% probabilistic bound" | mean ± 2·std, ddof=0 (SDL:274-297, 732-755) | Roughly (wording) |
| C5 | Seeds | — | None set (SDL:21-27 on); one shared synthetic Y (SDL:80) | Not reproducible exactly |
| C5 | BSDS500 data | 200 images, 50 8×8 patches | Images resized to 1024×1024 or 672×512 first (SDL:456-462); hard-coded `/kaggle/input/...` path (SDL:477) | Mostly; resize unstated |
| C5 | Saved file names | plotted `*_real_data_alpha_0_1.csv` | `to_csv` commented out (SDL:788, 867) while α=0.2 (SDL:677); column names differ from the paper's CSVs (SDL:403-411, 857-865) | The plotted files were not written by this exact code |
| C5 | BDCA vs GD | joint GD, 3 runs (`tex:1605-1620`) | **No code** | Cannot check |
| C3 | ℓ-smoothness figure | California Housing net (`tex:1588`) | **No code** (data only: `paper/src/Figs/blk_*.csv`) | Cannot check |

The code snapshot is not a git repository and file hashes were not recorded (L1_code.md).

## 4. Reproduction
Not run.

## 5. Not tested
All five claims. Only L0 (read) and L1 (code audit) were run; L2 reproduction and L3 tests were not. L1 suggests (L1_code.md):
- C4 CIFAR10: reproduce with the authors' notebook at bs 4096 (one seed, then 10; about 5–10 GPU-hours, *inferred*), then test at matched compute, with a tuned SGD (step-size sweep, momentum), and report bs 1024/2048.
- C4 FashionMNIST: no authors' code; only a reconstruction from the paper's text is possible, and a mismatch would be weak evidence.
- C5: reproduce synthetic (CPU minutes) and BSDS500 (needs Kaggle credentials; hours on CPU), then test ℓ1 with a tuned α, ℓ1−ℓQ with a wrong Q, other sparsity thresholds, and BDCA vs a tuned GD per gradient evaluation (own implementation; no code).
- C1, C2: cheap checks with no reproduction needed: symbolic expansion of the identity at `tex:401-405`; exactness and midpoint convexity of each A/B coordinate on the CIFAR-sized net in float32 and float64.
- C3: a small quadratic or CP-tensor bound check. The ℓ-smoothness figure has no code and stays unverified.

## 6. How to rerun
- Audit: `./audit.sh 2604.17560 --level L1`
- Test: no L3 test
- Environment: none (no runs). L1 notes the authors used Python 3.14.4 (NN:7040) with NumPy 2.4 (NN:1477), torch/torchvision versions unrecorded; one GPU advised for CIFAR10 (L1_code.md).

## 7. Provenance
- Paper: arXiv 2604.17560, LaTeX source `paper/src/main.tex` and figure data in `paper/src/Data/`; fetch date not recorded in the level files (L0_read.md)
- Code: OpenReview supplementary (`supplementary.zip`, passed as a local folder); not a git repository, so no commit (L1_code.md)
- Logs: `papers/2604.17560/logs/` (none: nothing was run)
