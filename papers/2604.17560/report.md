# Audit report: The Multi-Block DC Function Class: Theory, Algorithms, and Applications

**Paper:** Pouria Fatemi, Hoomaan Maskan, Alp Yurtsever, Suvrit Sra, NeurIPS 2026 submission (*inferred* from the style file, L0), arXiv 2604.17560 · **Code:** OpenReview supplementary snapshot in `papers/2604.17560/code/` (not a git repository, no commit; no repository URL in the paper) · **Audited:** 2026-12-12
**Deepest level reached:** L2 reproduce

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: BDC decompositions of monomials can be exponentially smaller than DC ones | not tested | Abstract states more than the theorem proves (monomials, one atom dictionary only); no code | L1 |
| C2: Explicit layer-wise BDC decomposition of deep ReLU networks and MSE/CE losses | not tested | Code matches the paper's formulas; exactness checked by the authors only on a toy net, no convexity check; possible float32 cancellation in training | L1 |
| C3: Non-asymptotic convergence rates for (proximal, stochastic) BDCA | not tested | Theory assumes exact block solves, experiments use a fixed 150 inner steps; ℓ-smoothness evidence has no code | L1 |
| C4: Stochastic proximal BDCA beats SGD on CIFAR10 and matches it on FashionMNIST | not tested | Reproduces (L2), but SBDC uses ~151× the backward passes and 19× the wall-clock of SGD; plain untuned SGD baseline; stated CIFAR10 architecture is wrong; unreported smaller batch sizes show a smaller gap; no FashionMNIST code | L2 |
| C5: ℓ1−ℓQ regularizer gives lower reconstruction error and sparser codes in dictionary learning, and BDCA beats GD | not tested | Synthetic result reproduces (L2), but ℓQ is given the true sparsity (oracle Q); metrics differ from the paper's definitions; sparsity gap is small; no code for BDCA vs GD; BSDS500 not run | L2 |

The paper introduces a "multi-block DC" class of functions, proves that it can describe some models much more
compactly than ordinary DC functions, gives convergence rates for a block algorithm (BDCA), and shows experiments
on neural-network training and sparse dictionary learning. The authors' code reproduces their CIFAR10 and synthetic
dictionary-learning numbers closely, but no claim has been tested beyond reproduction yet. The main warning sign
is that the CIFAR10 win over SGD comes with about 151× more backward passes and an untuned plain-SGD baseline, so
the reproduced numbers should not yet be read as evidence that the method trains better at equal cost.

## 2. Claims
### C1: BDC decompositions of monomials can be exponentially smaller than DC ones
- **Claim:** "we prove that for a specific atom dictionary, \bdc representations can be \textbf{\emph{exponentially smaller}} in complexity than \dc (\Cref{prop:dc_complexity})" (Introduction, contribution (i), `main.tex:264`); worked example: "the monomial $\theta_1\theta_2\theta_3^2\theta_4^4$ requires at least $30$ atoms in a \dc representation ... [trivial blocks] yields a \bdc decomposition with only $4$ atoms ... splitting into two blocks ... results in $2+7=9$ atoms" (`main.tex:397-399`)
- **Compared against:** global DC decompositions with the same power-atom dictionary (`main.tex:321`)
- **Concerns:**
  - Scope (open): the theorem covers monomials with power atoms only, but the abstract says "standard models (e.g., polynomials and tensor factorization) \emph{must have} \dc decompositions of exponential size" (`main.tex:247`). *Inferred* (L0): the abstract claims more than the theorem shows.
  - Atom count (open): counting $\theta_i^{b_i}$ as one atom per block may not be the same measure as the DC count (*inferred*, L0).
  - No code exists; the symbolic check of the identity at `main.tex:401-405` was left for L3 (L1).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Symbolic expansion of `main.tex:401-405` | 2 + 7 = 9 atoms | not run | — |
- **Verdict:** not tested, no strength (no L3 test)
- **Where it holds:** not tested

### C2: Explicit layer-wise BDC decomposition of deep ReLU networks and MSE/CE losses
- **Claim:** "For each block $\theta_l = (  W_l,  b_l)$, the construction in \eqref{equ:relu-bdc-dec} gives functions $ A(\bm\theta)$ and $ B(\bm\theta)$ such that each coordinate of $ A(\cdot\; ; \bar{\bm\theta}_l)$ and $B(\cdot\; ; \bar{\bm\theta}_l)$ is nonnegative and convex in $ \theta_l$, and we have $F_{  x}(\bm\theta)= A(\bm\theta)-B(\bm\theta)$." (Theorem `thm:bdc-struct-Relu`, Sec. 3.4, `main.tex:579-582`)
- **Compared against:** existing explicit DC decompositions, "available mainly for \emph{shallow} networks" (`main.tex:583`)
- **Concerns:**
  - Paper vs code (cleared): `relu_bdc_AB` (NN:306-327) and the CE terms (NN:331-341) match the paper term for term (L1).
  - Exactness check (open): the authors check only a toy (16,8,5,3) net, max|logits−(A−B)| = 7.451e-08 (NN:286-287), and do not check convexity (L1).
  - `numerics` (mostly cleared for reported numbers, open for training): evaluation uses the ordinary forward pass (NN:488), but training gradients use A and B separately in float32 (NN:848, 859) (L1).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Toy net (16,8,5,3), max\|logits−(A−B)\| | exact | 7.451e-08 (authors' saved output, not re-run) | `code/Neural Network/BDC_final.ipynb` NN:286-287 (L1) |
- **Verdict:** not tested, no strength (no L3 test)
- **Where it holds:** not tested

### C3: Non-asymptotic convergence rates for (proximal, stochastic) BDCA
- **Claim:** "$\min_{0 \leq k<K} \mathbb E \left[\mathcal{\bm G}^2(\bm\theta^k)\right] \leq \frac{2Ln}{K} \left(f(\bm{\theta}^0) - f^\star\right)$" (Prop. `corr:BDC_lsmooth_convergence`, Sec. 4.1, `main.tex:614-622`); proximal ℓ-smooth and stochastic versions at `main.tex:754-774` and `main.tex:823-836`
- **Compared against:** prior DCA rates $\mathcal O(1/k)$ (`main.tex:344-345`) and the ℓ-smooth GD analysis of Li et al. 2024 (`main.tex:775`)
- **Concerns:**
  - `paper_code_mismatch` (confirmed): the theory assumes "exact solutions to the \bdca subproblems" (`main.tex:586`); the neural-network code runs a fixed 150 GD steps with no stopping test (NN:857-869, 125). The SDL code uses tolerance-based inner loops, closer to the theory (SDL:157, 173, 625, 640) (L1).
  - `selective_reporting` (open): the ℓ-smoothness assumption is supported by one California Housing regression figure (`main.tex:1588`) with no code, only `paper/src/Figs/blk_*.csv` (L1).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Bound check on a small quadratic / CP-tensor problem | $2Ln(f(\theta^0)-f^\star)/K$ | not run | — |
- **Verdict:** not tested, no strength (no L3 test)
- **Where it holds:** not tested

### C4: Stochastic proximal BDCA beats SGD on CIFAR10 and matches it on FashionMNIST
- **Claim:** "On \textsc{FashionMNIST}, \Cref{eqn:stochastic_multi-block_update} and SGD attain comparable test performance. On CIFAR10, \Cref{eqn:stochastic_multi-block_update} attains lower test cross-entropy and higher test accuracy under the reported settings." (Sec. 5, `main.tex:1047-1048`; Fig. `fig:NN`)
- **Compared against:** plain SGD at the same batch size (4096) and number of epochs, one step size per dataset (`main.tex:1636`)
- **Concerns:**
  - `unstated_cost` (confirmed): SBDC 98,150 backward passes vs SGD 650 per CIFAR10 run, 4,459 ± 100 s vs 231 ± 14 s (19× wall-clock) (`results/cifar10_bs4096_cpu/*_epoch_logs.csv`, L2). FashionMNIST: 3.4× time, 51× passes (L2). The paper reports equal epochs only.
  - `unequal_tuning` / `weak_baseline` (confirmed): plain `torch.optim.SGD` with no momentum, weight decay or schedule (NN:1006); SBDC has three batch-specific settings, SGD one (NN:122-124) (L1).
  - `paper_code_mismatch`, CIFAR10 architecture (confirmed): paper says (3072,256,128,64,10) (`tex:1636`); the code and the run behind the figure use (3072,1024,128,10) (NN:145, 4636) (L1).
  - `paper_code_mismatch`, FashionMNIST (confirmed): no FashionMNIST run or paper settings in the code (NN:121-127) (L1).
  - `selective_reporting` (confirmed, does not reverse the result): unreported batch sizes in the authors' output: bs 1024 SBDC 0.537540 vs SGD 0.527930 (gap ~1.0 pt, SBDC wins 8/10 seeds); bs 2048 0.544620 vs 0.515250 (NN:6889-6894) (L1).
  - `weak_statistics` (cleared for CIFAR10): paired gap +4.59 ± 0.66, positive on 10/10 seeds (`results/L2_compare.json`, L2). FashionMNIST: 3 seeds only.
  - Provenance of the CIFAR10 SGD curve (cleared): it matches the same notebook run (NN:6894, 6888) (L1).
  - `hardware_dependence` (cleared): CPU/CUDA fallback only (NN:36) (L1).
  - `data_leakage` (open): no early stopping on test, but how the settings were chosen is not recorded (L1).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | CIFAR10 bs 4096, SBDC test acc, epoch 50, 10 seeds | 54.182 [53.66, 54.70] | 54.503 ± 0.282 | `results/cifar10_bs4096_cpu/cifar10_bs4096_seed{0-9}_epoch_logs.csv`, `results/L2_compare.json` |
  | CIFAR10 bs 4096, SGD test acc | 50.007 [49.31, 50.70] | 49.909 ± 0.597 | same |
  | CIFAR10 paired gap SBDC − SGD | +4.18 (unpaired means) | +4.59 ± 0.66, 10/10 seeds positive | `results/L2_compare.json` |
  | CIFAR10 test CE, SBDC / SGD | 1.337 / 1.422 | 1.324 ± 0.006 / 1.423 ± 0.017 | same |
  | CIFAR10 train acc, SBDC / SGD | 71.02 / 53.91 | 71.05 ± 0.53 / 53.83 ± 0.61 | same |
  | FashionMNIST, paper-text settings, 3 seeds (rebuilt, no authors' code), SBDC / SGD test acc | 86.753 / 86.218 | 87.06 ± 0.76 / 85.79 ± 0.75 | `results/fashion_bs4096_paperText_cpu/fashionmnist_bs4096_seed{0-2}_epoch_logs.csv`, `results/L2_compare.json` |
  | FashionMNIST paired gap | +0.54 | +1.27 ± 1.24, 3/3 seeds positive | `results/L2_compare.json` |
  | Compute-matched or tuned-SGD comparison | — | not run | — |
- **Verdict:** not tested, no strength (no L3 test). The numbers reproduce strongly for CIFAR10 (L2); the comparison at equal cost was not tested.
- **Where it holds:** not tested (reproduced at L2: CIFAR10 at bs 4096 with the code's architecture, equal epochs)

### C5: ℓ1−ℓQ regularizer gives lower reconstruction error and sparser codes in dictionary learning, and BDCA beats GD
- **Claim:** "The nonconvex $\ell_1-\ell_Q$ formulation yields both lower reconstruction error and sparser codes." (Fig. `fig:SDL` caption, `main.tex:1011`); "\bdca converges faster and attains a lower objective value compared to GD." (App. `app:simulation_sdl`, `main.tex:1622`)
- **Compared against:** (a) the convex ℓ1 regularizer with the same alternating scheme (`main.tex:1598`); (b) joint full-batch GD with step $\eta = 1/(\|D\|_2^2 + \|X\|_2^2)$ (`main.tex:1615-1620`)
- **Concerns:**
  - `unequal_tuning`, oracle Q (confirmed): `Q = n_nonzero_coefs` (SDL:132) gives ℓQ the true sparsity (5) used to generate the data; α=0.1 is shared and untuned (SDL:196) (L1).
  - `paper_code_mismatch`, reconstruction error (confirmed): code uses relative, unsquared `norm(Y-D@X)/norm(Y)` (SDL:186, 653), not "‖Y−DX‖_F²" (`tex:1598`); changes scale, not order (L1).
  - `paper_code_mismatch`, sparsity (confirmed): "proportion of zeros" is the fraction with |x| ≤ 0.01 (SDL:187, 654), and the solver never sets exact zeros (SDL:147-152) (L1).
  - `paper_code_mismatch`, BSDS500 α (mostly cleared, open): code sets α=0.2 (SDL:677) as the text says; the `alpha_0_1` file name comes from a commented-out save line, but the plotted CSVs were not written by this code (L1). BSDS500 was not run (L2).
  - `weak_statistics` (confirmed): no seeds, one shared synthetic dataset, band is ±2 std of runs (SDL:80, 274-297) (L1). Synthetic sparsity gap is inside overlapping ranges (L2).
  - BDCA vs GD `unstated_cost` / `unequal_tuning` / `weak_baseline` (open): no code; one BDCA iteration can include up to 100,000 inner steps (SDL:144) vs one GD step (*inferred*, L1).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Synthetic, rec. error iter 699, ℓ1 (data seeds 0/1/2) | 0.0839 [0.0820, 0.0857] | 0.0856 / 0.0862 / 0.0858 | `results/sdl_synthetic/rec_errors_synthetic_alpha_0_1_seed{0,1,2}.csv`, `final_seed*.json` |
  | Synthetic, rec. error, ℓ1−ℓQ | 0.0488 [0.0456, 0.0521] | 0.0504 / 0.0492 / 0.0506 | same |
  | Synthetic, rec.-error gap | ≈ 0.035 | 0.035 / 0.037 / 0.035 | same |
  | Synthetic, sparsity ℓ1 / ℓ1−ℓQ (true 0.84375) | 0.8265 / 0.8352 | 0.8281 / 0.8358; 0.8283 / 0.8354; 0.8291 / 0.8356 | `results/sdl_synthetic/sparsities_synthetic_alpha_0_1_seed{0,1,2}.csv` |
  | BSDS500 | 0.4592 / 0.4109; 0.97470 / 0.97857 | not run | — |
  | BDCA vs GD | BDCA lower objective | not run (no code) | — |
- **Verdict:** not tested, no strength (no L3 test). The synthetic reconstruction-error result reproduces strongly; the sparsity result reproduces only weakly (L2).
- **Where it holds:** not tested (reproduced at L2: synthetic data, α=0.1, Q equal to the true sparsity)

## 3. Paper vs code
Differences that matter, from `L1_code.md` (`NN:` = `code/Neural Network/BDC_final.ipynb`, `SDL:` = `code/SDL/SDL_final.ipynb`, `tex:` = `paper/src/main.tex`):

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C2 | Exactness check | — | Toy net (16,8,5,3) only, max\|logits−(A−B)\|=7.451e-08 (NN:158, 286-287, 360-381) | Partial: toy size only, no convexity check |
| C3 | Subproblem solve | Exact block solves (`tex:586`) | Fixed 150 GD steps, no stopping test (NN:857-869, 125) | No |
| C4 | CIFAR10 architecture | (3072,256,128,64,10) (`tex:1636`) | (3072,1024,128,10) (NN:145, 4636) | **No** |
| C4 | CIFAR10 batch size | 4096 (`tex:1633`) | Sweep [1024, 2048, 4096], all run with 10 seeds (NN:120, 1464, 3049, 4634) | Two runs unreported |
| C4 | FashionMNIST run | bs 4096, 100 epochs, SGD 8e-2, 50 inner steps, step 1e-2, ρ=1e-3 (`tex:1635-1636`) | Not run; none of these values in the code (NN:121-127) | **No** |
| C5 | Reconstruction error | ‖Y − DX‖_F² (`tex:1598`) | Relative, unsquared norm (SDL:186, 653) | **No** |
| C5 | Sparsity | proportion of zeros | fraction with \|x\| ≤ 0.01 (SDL:187, 654) | **No** |
| C5 | Q | Q=5 | `Q = n_nonzero_coefs`, the true sparsity (SDL:132) | Oracle setting |
| C5 | Seeds | — | No seed set anywhere (SDL) | Not reproducible exactly |
| C5 | BSDS500 preprocessing | 200 images, 50 8×8 patches | Images resized before patching (SDL:456-462), unstated | Mostly |
| C5 | Saved files | `*_real_data_alpha_0_1.csv` | Save lines commented out with that name while α=0.2 (SDL:677, 788, 867); column names differ | Plotted files not written by this code |
| C5 | BDCA vs GD | joint GD, 3 runs (`tex:1605-1620`) | No code | Cannot check |
| C3 | ℓ-smoothness figure | California Housing net (`tex:1588`) | No code (data only) | Cannot check |

## 4. Reproduction
From `L2_reproduce.md`. Local Apple M1 Pro CPU, the authors' notebooks run through wrappers in `work/` (changes in `work/CHANGES.md`).

| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| C4 | CIFAR10, SBDC test accuracy, epoch 50, bs 4096, 10 seeds, code's architecture | 54.182 [53.66, 54.70] | 54.503 ± 0.282 | `results/cifar10_bs4096_cpu/cifar10_bs4096_seed{0-9}_epoch_logs.csv`; `results/L2_compare.json` | Yes (+0.32; one seed explains it) |
| C4 | CIFAR10, SGD test accuracy | 50.007 [49.31, 50.70] | 49.909 ± 0.597 | same | Yes (−0.10) |
| C4 | CIFAR10, test CE, SBDC / SGD | 1.337 / 1.422 | 1.324 ± 0.006 / 1.423 ± 0.017 | same | Yes |
| C4 | CIFAR10, train accuracy, SBDC / SGD | 71.02 / 53.91 | 71.05 ± 0.53 / 53.83 ± 0.61 | same | Yes |
| C4 | CIFAR10, train CE, SBDC / SGD | 0.861 / 1.323 | 0.860 ± 0.016 / 1.324 ± 0.018 | same | Yes |
| C4 | CIFAR10, paired test-accuracy gap | +4.18 | +4.59 ± 0.66; positive on 10/10 seeds | `results/L2_compare.json` | Yes. Strong |
| C4 | CIFAR10, per seed vs the authors' log | 20 runs | 19/20 within 0.71 pts; SBDC seed 4: 54.36 vs 51.94 (authors' final-epoch spike) | `results/L2_compare.json` | Yes, 1 explained outlier |
| C4 | CIFAR10, cost per run | not reported | SBDC 98,150 backward passes, 4,459 ± 100 s; SGD 650, 231 ± 14 s | `results/cifar10_bs4096_cpu/*_epoch_logs.csv` | n/a |
| C4 | FashionMNIST, paper-text settings, 3 seeds (rebuilt, no authors' code) | SBDC 86.753; SGD 86.218 | SBDC 87.06 ± 0.76; SGD 85.79 ± 0.75 | `results/fashion_bs4096_paperText_cpu/fashionmnist_bs4096_seed{0-2}_epoch_logs.csv`; `results/L2_compare.json` | Roughly |
| C4 | FashionMNIST, test CE SBDC / SGD | 0.376 / 0.382 | 0.367 ± 0.024 / 0.388 ± 0.014 | same | Roughly |
| C4 | FashionMNIST, paired gap | +0.54 | +1.27 ± 1.24, 3/3 seeds positive | `results/L2_compare.json` | Weak |
| C5 | Synthetic SDL, rec. error ℓ1 | 0.0839 [0.0820, 0.0857] | 0.0856 / 0.0862 / 0.0858 | `results/sdl_synthetic/rec_errors_synthetic_alpha_0_1_seed{0,1,2}.csv` | Near (2–3% higher) |
| C5 | Synthetic SDL, rec. error ℓ1−ℓQ | 0.0488 [0.0456, 0.0521] | 0.0504 / 0.0492 / 0.0506 | same | Yes |
| C5 | Synthetic SDL, ℓ1−ℓQ lower error than ℓ1 | gap ≈ 0.035 | 0.035 / 0.037 / 0.035 | same | Yes. Strong |
| C5 | Synthetic SDL, sparsity ℓ1 / ℓ1−ℓQ | 0.8265 / 0.8352 | 0.8281 / 0.8358; 0.8283 / 0.8354; 0.8291 / 0.8356 | `results/sdl_synthetic/sparsities_synthetic_alpha_0_1_seed{0,1,2}.csv` | Yes in direction; weak |
| C5 | BSDS500 (α=0.2 and α=0.1) | 0.4592 / 0.4109; 0.97470 / 0.97857 | not run | — | Not checked (skipped by the user) |

## 5. Not tested
- **All claims at L3.** No `L3_test.md` exists, so no claim has a pre-registered test; all verdicts are "not tested".
- **C1, C2, C3:** theory with no experiment to reproduce. Planned L3 checks (L1): symbolic expansion of `tex:401-405`; exactness and convexity of A/B on the CIFAR-sized net in float32 and float64; a bound check on a small quadratic or CP-tensor problem.
- **C3 ℓ-smoothness figure and C5 BDCA-vs-GD figure:** no authors' code, so they could not be reproduced (L2).
- **C4 at equal cost:** compute-matched and tuned-SGD (step sweep, momentum) comparisons are planned for L3 but not run.
- **C4 FashionMNIST:** only rebuilt from the paper's text with 3 seeds; the authors' run cannot be reproduced (L2).
- **C5 BSDS500:** skipped at the user's choice; it also needs Kaggle credentials and opencv, which has no Python 3.14 wheel (L2). The α flag stays open.

## 6. How to rerun
- Audit: `./audit.sh 2604.17560 --level L3` (next level; L0–L2 are done)
- Test: no L3 test. L2 entry point: `bash papers/2604.17560/work/run.sh {quick|sdl|cifar [dev] [seeds]|fashion [dev]|full}`
- Environment: uv project `papers/2604.17560/work/` (`uv.lock` sha256 `779c3354…9e54`), Python 3.14.10, torch 2.15.0, torchvision 0.29.2, numpy 2.4.6; local Apple M1 Pro, 16 GB, CPU only (`logs/hardware_local_20261212T024826Z.txt`). About 13.3 h CIFAR, 1.4 h FashionMNIST, 2.4 h SDL.

## 7. Provenance
- Paper: LaTeX source `paper/src/main.tex` and figure data in `paper/src/Data/`; arXiv version and fetch date not recorded in the level files
- Code: OpenReview supplementary (`papers/2604.17560/code/`, no URL, no commit); `BDC_final.ipynb` sha256 `2eac4f8e0af6514547ad4afe7886505aec305227d25e6b137bcc49116033aa41`, `SDL_final.ipynb` sha256 `c29da30ee45205a17180e42c24b0ccd0aa7a50a3932c823cca0faa61fae92fb5`
- Logs: `papers/2604.17560/logs/`
