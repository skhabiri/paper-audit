# Audit report: The Multi-Block DC Function Class: Theory, Algorithms, and Applications

**Paper:** Pouria Fatemi, Hoomaan Maskan, Alp Yurtsever, Suvrit Sra, NeurIPS 2026 submission (*inferred* from the style file, L0), arXiv 2604.17560 · **Code:** none found in the paper; the audit used the OpenReview supplementary (not a git repository, no commit; notebook sha256 in §7) · **Audited:** 2026-12-12
**Deepest level reached:** L3 test

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: Block-DC (BDC) decompositions of monomials can be exponentially smaller than DC ones | not tested | The abstract claims more than the theorem shows (theorem covers monomials with power atoms only) | L1 |
| C2: Explicit layer-wise BDC decomposition of deep ReLU networks and of the MSE/CE losses | not tested | Exactness checked by the authors only on a toy (16,8,5,3) net; possible float32 cancellation in training | L1 |
| C3: Non-asymptotic convergence rates for (proximal, stochastic) BDCA | not tested | Theory assumes exact block solves, experiments use a fixed 150 inner steps; ℓ-smoothness evidence has no code | L1 |
| C4: Stochastic BDCA beats plain SGD on CIFAR10 (FashionMNIST part: see §5) | holds | ~151× the backward passes and ~19× the wall-clock of SGD (not tested); SGD has no momentum (not tested); paper states the wrong CIFAR10 architecture; only batch size 4096 reported | L3 |
| C5: Nonconvex ℓ1−ℓQ gives lower reconstruction error and sparser codes in dictionary learning (and BDCA beats GD) | not tested | ℓQ is given the true sparsity (oracle Q); sparsity uses an unstated 0.01 cutoff; error metric differs from the paper; no code for BDCA vs GD; BSDS500 not run | L2 |

The paper introduces a "block" version of difference-of-convex (DC) functions, proves results about it (C1–C3), and
reports experiments on neural networks (C4) and sparse dictionary learning (C5). The audit reran the authors' code:
the CIFAR10 and synthetic dictionary-learning numbers reproduce closely. The one claim tested at L3, that the new
method beats SGD on CIFAR10, holds even after SGD's step size is tuned, but only at equal epochs: the new method
does about 151× more gradient work per epoch, and that, momentum, and the theory claims were not tested.

## 2. Claims
### C1: Block-DC (BDC) decompositions of monomials can be exponentially smaller than DC ones
- **Claim:** "we prove that for a specific atom dictionary, \bdc representations can be \textbf{\emph{exponentially smaller}} in complexity than \dc" (Introduction, `main.tex:264`; Theorem `prop:dc_complexity`, Sec. 3.1, `main.tex:379-392`)
- **Compared against:** global DC decompositions using the same power-atom dictionary (`main.tex:321`)
- **Concerns:**
  - Scope, open: the abstract says "standard models (e.g., polynomials and tensor factorization) \emph{must have} \dc decompositions of exponential size" (`main.tex:247`), but the theorem covers monomials with power atoms only (L0).
  - Atom counting, open: the "4 atoms" for trivial blocks may not use the same measure as the DC count N (*inferred*, L0).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Worked example θ₁θ₂θ₃²θ₄⁴ | ≥30 DC atoms; 4 or 2+7=9 BDC atoms (`main.tex:397-399`) | not run | — |
- **Verdict:** not tested. No code exists (pure theory); the planned symbolic check was dropped from L3 scope.
- **Where it holds:** not tested

### C2: Explicit layer-wise BDC decomposition of deep ReLU networks and of the MSE/CE losses
- **Claim:** "the construction in \eqref{equ:relu-bdc-dec} gives functions $ A(\bm\theta)$ and $ B(\bm\theta)$ such that each coordinate ... is nonnegative and convex in $ \theta_l$, and we have $F_{  x}(\bm\theta)= A(\bm\theta)-B(\bm\theta)$" (Theorem `thm:bdc-struct-Relu`, Sec. 3.4, `main.tex:579-582`)
- **Compared against:** existing explicit DC decompositions, "available mainly for \emph{shallow} networks" (`main.tex:583`)
- **Concerns:**
  - Code matches the paper's recursion and CE decomposition term for term: cleared (`relu_bdc_AB` NN:306-327; NN:331-341).
  - Exactness checked only on a toy (16,8,5,3) net (max error 7.451e-08, NN:286-287), with no convexity check: open.
  - `numerics` (float32 cancellation of A−B): cleared for the reported numbers, since evaluation uses the ordinary forward (NN:488); open for training, which uses g and h built from A and B in float32 (NN:848, 859).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Toy net (16,8,5,3), max\|logits−(A−B)\| | — | 7.451e-08 (authors' saved output) | `code/Neural Network/BDC_final.ipynb` NN:286 (L1) |
- **Verdict:** not tested. The planned float64 exactness, nonnegativity and convexity check was dropped from L3 scope.
- **Where it holds:** not tested

### C3: Non-asymptotic convergence rates for (proximal, stochastic) BDCA
- **Claim:** "$\min_{0 \leq k<K} \mathbb E \left[\mathcal{\bm G}^2(\bm\theta^k)\right] \leq \frac{2Ln}{K} \left(f(\bm{\theta}^0) - f^\star\right)$" (Prop. `corr:BDC_lsmooth_convergence`, Sec. 4.1, `main.tex:614-622`), with ℓ-smooth and stochastic versions (`main.tex:754-774`, `main.tex:823-840`)
- **Compared against:** prior DCA rates O(1/k) (`main.tex:344-345`) and Li et al. 2024 for ℓ-smooth GD (`main.tex:775`)
- **Concerns:**
  - Exact vs approximate subproblems, confirmed: theory assumes exact block solves (`main.tex:586`); the CIFAR code runs a fixed 150 GD steps with no stopping test (NN:857-869, 125). The SDL code uses tolerance-based loops, closer to the theory (SDL:157, 173).
  - ℓ-smoothness evidence, open: one regression network on California Housing (`main.tex:1588`), no code (only `paper/src/Figs/blk_*.csv`), not checked on the CE networks of C4.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | L-smooth rate bound on a small DC problem | ≤ 2Ln(f(θ⁰)−f*)/K | not run | — |
- **Verdict:** not tested. The planned bound check was dropped from L3 scope; the stochastic rate has no constant to test.
- **Where it holds:** not tested

### C4: Stochastic BDCA beats plain SGD on CIFAR10 (FashionMNIST part: see §5)
- **Claim:** "On \textsc{FashionMNIST}, \Cref{eqn:stochastic_multi-block_update} and SGD attain comparable test performance. On CIFAR10, \Cref{eqn:stochastic_multi-block_update} attains lower test cross-entropy and higher test accuracy under the reported settings." (Sec. 5, `main.tex:1047-1048`; Fig. `fig:NN`)
- **Compared against:** plain SGD (no momentum, weight decay or schedule; NN:1006), step size 1e-1 on CIFAR10, batch size 4096, 50 epochs, 10 seeds, compared at equal epochs (`main.tex:1633-1636`)
- **Concerns:**
  - `unequal_tuning`: tested at L3, does not explain the result. SGD with a step size tuned on a validation split still loses by 3.9 points (L3).
  - `unstated_cost`: confirmed, not tested. SBDC does 98,150 backward passes vs 650 for SGD (~151×), and takes 4,459 s vs 231 s per run (~19×) (L2, `results/cifar10_bs4096_cpu/*_epoch_logs.csv`). The paper reports equal epochs only.
  - `weak_baseline`: confirmed, not tested. Plain SGD only; the momentum arm was dropped from L3 scope.
  - `paper_code_mismatch`, architecture: confirmed. Paper says (3072,256,128,64,10) (`main.tex:1636`); the code and the run behind the paper's numbers use (3072,1024,128,10) (NN:145, 4636).
  - `selective_reporting`: confirmed. The authors also ran batch sizes 1024 and 2048; the gap shrinks to ~1.0 point at bs 1024 (SBDC 0.5375 vs SGD 0.5279, NN:6889-6894), where SBDC wins on 8 of 10 seeds (L1).
  - `data_leakage`: open. How SBDC's ρ, inner step and SGD's step were chosen is not recorded (NN:122-124); SBDC was not retuned in L3.
  - Provenance of the CIFAR10 SGD curve: cleared (same sweep and seeds as SBDC, NN:6888, 6894). `hardware_dependence`: cleared.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | SBDC test acc, CIFAR10, epoch 50, 10 seeds | 54.182 [53.66, 54.70] | 54.503 ± 0.282 | `results/cifar10_bs4096_cpu/*_epoch_logs.csv`, `results/L2_compare.json` |
  | Plain SGD lr 0.1 test acc (paper's baseline) | 50.007 [49.31, 50.70] | 49.909 ± 0.597 | same |
  | SGD tuned on validation (lr 0.2 chosen from 0.1–1.6) test acc | — | 50.590 ± 0.637 | `results/20261212T191645Z_full/final_paired.csv` |
  | Δ test acc, SBDC − tuned SGD, paired | +4.18 (vs untuned, unpaired) | +3.91 pts [90% CI +3.10, +4.73], 10/10 seeds | `results/20261212T191645Z_full/summary.json` |
  | Δ test CE, tuned SGD − SBDC, paired | +0.085 (vs untuned) | +0.082 [90% CI +0.062, +0.103], 10/10 seeds | same |
  | Backward passes per run, SBDC / SGD | not reported | 98,150 / 650 | `results/cifar10_bs4096_cpu/*_epoch_logs.csv` |
- **Verdict:** holds, strong for the CIFAR10 part at equal epochs. Both paired intervals clear 0 by more than their half-width, and SBDC wins on all 10 seeds. Caveats: the SGD step-size choice was decided by seed noise (validation scores for lr 0.1–0.8 within 1 point), though no step size reached 51.0% validation accuracy; SBDC's own settings were not retuned and may favour it.
- **Where it holds:** CIFAR10, the code's architecture (3072,1024,128,10), batch size 4096, 50 epochs, last iterate, against plain SGD with any constant step size from 0.1 to 0.8, on 10/10 paired seeds. Not shown: equal compute or wall-clock, SGD with momentum or a schedule, smaller batch sizes, FashionMNIST.

### C5: Nonconvex ℓ1−ℓQ gives lower reconstruction error and sparser codes in dictionary learning (and BDCA beats GD)
- **Claim:** "The nonconvex $\ell_1-\ell_Q$ formulation yields both lower reconstruction error and sparser codes." (Fig. `fig:SDL` caption, `main.tex:1011`); "\bdca converges faster and attains a lower objective value compared to GD." (App. `app:simulation_sdl`, `main.tex:1622`)
- **Compared against:** the convex ℓ1 regularizer with the same alternating solver (`main.tex:1598`); for the second sentence, joint full-batch GD with a heuristic step (`main.tex:1615-1620`)
- **Concerns:**
  - `unequal_tuning`, oracle Q: confirmed. Q is set to the true number of nonzeros used to generate the data (SDL:132, 78); α is shared and untuned.
  - Sparsity metric: confirmed. "Proportion of zeros" is the fraction with |x| ≤ 0.01 (SDL:187, 654); the solver never sets entries exactly to zero.
  - Reconstruction error: confirmed. Code uses relative, unsquared ‖Y−DX‖_F/‖Y‖_F (SDL:186, 653), not "‖Y−DX‖_F²". Changes scale, not order.
  - `weak_statistics`: confirmed. No seeds; one synthetic dataset per run set; the band is ±2 std of runs, not a CI.
  - BSDS500 α (0.2 in text and code, `alpha_0_1` in file names): mostly cleared, *inferred* stale label (SDL:677, 788); BSDS500 not rerun.
  - BDCA vs GD (`unstated_cost`, `unequal_tuning`, 3 runs): open; no code in the supplementary.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Synthetic, rec. error at iter 699, ℓ1 | 0.0839 [0.0820, 0.0857] | 0.0856 / 0.0862 / 0.0858 (data seeds 0/1/2) | `results/sdl_synthetic/rec_errors_synthetic_alpha_0_1_seed{0,1,2}.csv` |
  | Synthetic, rec. error, ℓ1−ℓQ | 0.0488 [0.0456, 0.0521] | 0.0504 / 0.0492 / 0.0506 | same |
  | Synthetic, sparsity ℓ1 / ℓ1−ℓQ (true 0.84375) | 0.8265 / 0.8352 | 0.8281 / 0.8358; 0.8283 / 0.8354; 0.8291 / 0.8356 | `results/sdl_synthetic/sparsities_synthetic_alpha_0_1_seed{0,1,2}.csv` |
  | BSDS500 rec. error / sparsity | 0.4592 vs 0.4109; 0.97470 vs 0.97857 | not run | — |
- **Verdict:** not tested. L2 reproduced the synthetic numbers (error gap strong; sparsity gap small and within overlapping ranges), but the planned L3 tests (α grid for ℓ1, wrong Q, other sparsity cutoffs) were dropped from scope.
- **Where it holds:** not tested

## 3. Paper vs code
| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C3/C4 | Subproblem solve | Exact block solves (`tex:586`) | Fixed 150 GD steps, no stopping test (NN:857-869, 125) | No |
| C4 | CIFAR10 architecture | (3072,256,128,64,10) (`tex:1636`) | (3072,1024,128,10) (NN:145, 4636) | **No** |
| C4 | CIFAR10 batch size | 4096 | Sweep [1024, 2048, 4096], all run with 10 seeds (NN:120, 1464, 3049, 4634) | Only 4096 reported |
| C4 | CIFAR10 headline numbers | 54.182 vs 50.007 | 0.541820 vs 0.500070 (NN:6891, 6894) | Yes, exactly |
| C4 | Cost per run | not reported | `approx_bwd` 98150 (SBDC) vs 650 (SGD) (NN:6213, 6136) | Not in paper |
| C4 | FashionMNIST run | bs 4096, 100 epochs, 50 inner steps, step 1e-2, ρ=1e-3, SGD 8e-2 (`tex:1635-1636`) | Not run (`REQUESTED_DATASETS=["cifar10"]`, NN:127); none of these values in the code | **No** |
| C5 | Reconstruction error | ‖Y−DX‖_F² (`tex:1598`) | ‖Y−DX‖_F/‖Y‖_F (SDL:186, 653) | **No** |
| C5 | Sparsity | proportion of zeros | fraction with \|x\| ≤ 0.01 (SDL:187, 654) | **No** |
| C5 | Q in ℓ1−ℓQ | Q=5 | `Q = n_nonzero_coefs`, the true sparsity (SDL:132) | Yes, but oracle |
| C5 | Seeds | — | none set (SDL, whole file) | Not reproducible exactly |
| C5 | BSDS500 preprocessing | 200 images, 50 8×8 patches | images resized before patching (SDL:456-462) | Resize unstated |
| C5 | BDCA vs GD | joint GD, 3 runs (`tex:1605-1620`) | no code | Cannot check |
| C3 | ℓ-smoothness figure | California Housing net (`tex:1588`) | no code | Cannot check |

## 4. Reproduction
| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| C4 | CIFAR10, SBDC test acc, epoch 50, bs 4096, 10 seeds | 54.182 [53.66, 54.70] | 54.503 ± 0.282 | `results/cifar10_bs4096_cpu/cifar10_bs4096_seed{0-9}_epoch_logs.csv`; `results/L2_compare.json` | Yes (+0.32; one authors' seed has a last-epoch spike) |
| C4 | CIFAR10, SGD test acc | 50.007 [49.31, 50.70] | 49.909 ± 0.597 | same | Yes |
| C4 | CIFAR10, test CE SBDC / SGD | 1.337 / 1.422 | 1.324 ± 0.006 / 1.423 ± 0.017 | same | Yes |
| C4 | CIFAR10, train acc SBDC / SGD | 71.02 / 53.91 | 71.05 ± 0.53 / 53.83 ± 0.61 | same | Yes |
| C4 | CIFAR10, paired test-acc gap | +4.18 (unpaired) | +4.59 ± 0.66, 10/10 seeds | `results/L2_compare.json` | Yes |
| C4 | FashionMNIST, rebuilt from paper text (no authors' code), 3 seeds | SBDC 86.753, SGD 86.218 | SBDC 87.06 ± 0.76, SGD 85.79 ± 0.75 | `results/fashion_bs4096_paperText_cpu/*_epoch_logs.csv`; `results/L2_compare.json` | Roughly (weak: 3 seeds, rebuilt) |
| C5 | Synthetic SDL rec. error ℓ1 / ℓ1−ℓQ | 0.0839 / 0.0488 | 0.0856–0.0862 / 0.0492–0.0506 (3 data seeds) | `results/sdl_synthetic/rec_errors_synthetic_alpha_0_1_seed{0,1,2}.csv` | Near (ℓ1 2–3% above paper) / Yes |
| C5 | Synthetic SDL sparsity ℓ1 / ℓ1−ℓQ | 0.8265 / 0.8352 | 0.8281–0.8291 / 0.8354–0.8358 | `results/sdl_synthetic/sparsities_synthetic_alpha_0_1_seed{0,1,2}.csv` | Yes (gap small) |
| C5 | BSDS500 | 0.4592 / 0.4109; 0.97470 / 0.97857 | not run | — | Not checked (skipped by the user) |

## 5. Not tested
- **C1, C2, C3:** the planned L3 checks (symbolic check of the monomial identity, float64 exactness and convexity of the ReLU decomposition, the L-smooth rate bound) were dropped to keep the audit short. The stochastic rate in C3 is O(·) only and has no constant to test.
- **C4 FashionMNIST ("comparable"):** no authors' code exists. L2 rebuilt it from the paper's text with 3 seeds (SBDC ahead by +1.27 ± 1.24 points), which is weak evidence and not a test.
- **C4 secondary arms:** SGD with momentum and tuned plain SGD at 200 epochs (the compute question) were dropped from scope. So the claim was not tested at equal compute or wall-clock, nor at smaller batch sizes.
- **C5:** the α grid for ℓ1, misspecified Q and other sparsity cutoffs were dropped from scope. BSDS500 was skipped in L2 (user's choice; needs Kaggle credentials and opencv). BDCA vs GD and the ℓ-smoothness figure have no authors' code.

## 6. How to rerun
- Audit: `./audit.sh 2604.17560 --level L3`
- Test: `bash papers/2604.17560/work/run.sh l3-quick` (indicative, ~15 min); verdict run `bash papers/2604.17560/work/run.sh l3-full` (~40 min). Both reuse the L2 SBDC runs; regenerate them with `bash papers/2604.17560/work/run.sh cifar` (~13 h).
- Environment: uv lock in `papers/2604.17560/work/` (Python 3.14.10, torch 2.15.0, numpy 2.4.6); Apple M1 Pro, 8 CPU cores, 16 GB, CPU only (`logs/hardware_local_20261212T024826Z.txt`)

## 7. Provenance
- Paper: LaTeX source `paper/src/main.tex` and figure data in `paper/src/Data/`; the level files do not record the arXiv version or fetch date
- Code: OpenReview supplementary snapshot in `code/` (no URL, not a git repository, no commit); `BDC_final.ipynb` sha256 `2eac4f8e0af6514547ad4afe7886505aec305227d25e6b137bcc49116033aa41`, `SDL_final.ipynb` sha256 `c29da30ee45205a17180e42c24b0ccd0aa7a50a3932c823cca0faa61fae92fb5`
- Logs: `papers/2604.17560/logs/`
