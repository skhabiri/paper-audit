# Audit report: The Multi-Block DC Function Class: Theory, Algorithms, and Applications

**Paper:** Pouria Fatemi, Hoomaan Maskan, Alp Yurtsever, Suvrit Sra, NeurIPS 2026 style file (*inferred* submission; no venue stated in the source), arXiv 2604.17560 · **Code:** no repository URL in the paper; OpenReview supplementary snapshot in `papers/2604.17560/code/` (not a git repository, so no commit to pin) · **Audited:** 2026-12-15
**Deepest level reached:** L3 test (only C1 and C2 were tested)

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1a: Monomial θ1θ2θ3²θ4⁴: the explicit identity is correct, uses 2+7 atoms, and the DC count is 30 | **holds**, strong for the exact algebra; the "at least 30" lower bound is not independently confirmed (our own rank bound gives 12, so it rests on the theorem) | Abstract claims more than the theorem covers (L0, open). Cannot show: that the bound is tight, or anything outside monomials with power atoms. "Exponentially smaller" was not tested | L3 |
| C1b: "only 4 atoms" for the BDC form | **does not hold** as stated under the paper's own atom definition (needs 6), moderate: exact count, but it is a counting convention (rule reviewed by an agent, not a person: check the rule before citing) | Holds if each block's one-variable term counts as one atom | L3 |
| C2: ReLU-network BDC structure (A, B nonnegative and convex per block, F = A − B) | **holds**, moderate: no counterexample in random sampling, not a proof | Float32 cancellation: cleared on tested nets. Cannot show: convexity at trained weights, or all inputs | L3 |
| C3: Convergence rates for BDCA | **not tested** | Theory assumes exact block solves, the experiments use fixed inner steps (L0/L1, confirmed); ℓ-smoothness figure has no code | L1 |
| C4: Stochastic BDCA beats SGD on CIFAR10 and matches it on FashionMNIST | **not tested** | ~151× more backward passes than SGD (confirmed); SGD untuned and without momentum (confirmed); text states a different CIFAR10 network than the code (confirmed); bs 1024/2048 runs not reported (confirmed); no FashionMNIST code (confirmed) | L2 |
| C5: ℓ1−ℓQ gives lower error and sparser codes than ℓ1; BDCA beats GD | **not tested** | Q set to the true sparsity (confirmed); sparsity cutoff 0.01 unstated (confirmed); error definition differs from text (confirmed); GD comparison has no code (open); BSDS500 not run | L2 |

The paper builds a "multi-block DC" function class and claims a size advantage over standard DC decompositions, an exact decomposition of ReLU networks, convergence rates, and better training results than SGD and ℓ1. The two theory claims we could test exactly (C1, C2) largely hold, with one counting caveat on the "4 atoms" figure. The authors' CIFAR10 and synthetic dictionary-learning numbers reproduce with their code, but whether the method beats well-tuned baselines at equal compute was not tested. The scope and scale of L2/L3 were chosen under a brief approved by the user on 2026-12-15T02:41:52Z; L2/L3 ran unattended. The L3 rule was approved automatically on 2026-12-15T02:47:55Z after the author settled it with the agents that raised points on it (the reviewer, draft round 2; the data checker), not by a person, and it was drafted after the L2 results were seen, so it is not blind. No review point was ruled over the author's objection; the one point still open (R2.2, C2 reference-check wording, advisory) was read as float32, which matches the authors' number.

## 2. Claims
### C1: DC decompositions of monomials need many more atoms than BDC decompositions (worked example)
- **Claim:** "the monomial $\theta_1\theta_2\theta_3^2\theta_4^4$ requires at least $30$ atoms in a \dc representation ... [trivial blocks] yields a \bdc decomposition with only $4$ atoms ... splitting into two blocks ... results in $2+7=9$ atoms" (Sec. 3.1, `main.tex:397-399`; Theorem `prop:dc_complexity`, `main.tex:379-392`)
- **Compared against:** global DC decompositions with the same power-atom dictionary.
- **Concerns:**
  - Abstract says polynomials and tensor factorization "must have" exponential-size DC decompositions (`main.tex:247`), but the theorem covers monomials with power atoms only: open (*inferred*, L0).
  - "4 atoms" uses a different count from the theorem's N: confirmed. Under the paper's own dictionary the one-variable blocks need 2+2+1+1 = 6 (`L3_test.md`, from `c1_log.txt`).
  - Lower bound "at least 30": not independently confirmed. The flattening rank is 12 for this monomial, and below the theorem's lower bound for 82 of 93 monomials (`c1.json`). A rank is only a weaker lower bound, so this does not contradict the theorem.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Identity minus monomial (exact, sympy) | equals θ1θ2θ3²θ4⁴ | zero polynomial | `results/20261215T025834Z_full/c1_log.txt` |
  | Atoms in identity | 2 + 7 | 2 and 7 | same |
  | DC atoms, theorem bounds / exact construction | at least 30 | both bounds 30; construction has 30 | `c1_log.txt`, `c1_table.csv` |
  | Flattening rank (independent lower bound) | – | 12 | `c1_log.txt` |
  | BDC atoms, one term per block / paper's power-atom dictionary | 4 | 4 / 6 | `c1_verdict.txt` |
  | 93 monomials (n≤4, degree≤10), construction within theorem bounds | consistent | 0 violations | `c1_verdict.txt`, `c1.json` |
- **Verdict:** C1a **holds**, strong for the exact algebra (deterministic, not statistical), but covers only this monomial and 93 small ones, and the lower bound rests on the theorem. C1b **does not hold** as stated (moderate; a counting-convention issue, rule reviewed by an agent, not a person: check the rule before citing). Overall rule outcome: PARTLY HOLDS. Size ("exponentially") not judged. Cannot show: that the bound is tight, or anything outside monomials with power atoms.
- **Where it holds:** the identity is exactly correct with 2+7 atoms; a 30-atom DC construction exists; "4" holds if each block's term counts as one atom.

### C2: Layer-wise BDC decomposition of deep ReLU networks
- **Claim:** "each coordinate of $A(\cdot\,;\bar\theta_l)$ and $B(\cdot\,;\bar\theta_l)$ is nonnegative and convex in $\theta_l$, and we have $F_x(\theta)=A(\theta)-B(\theta)$." (Theorem `thm:bdc-struct-Relu`, Sec. 3.4, `main.tex:579-582`)
- **Compared against:** the ordinary forward pass of the same network (exactness), and a plain-logit control that must fail convexity.
- **Concerns:**
  - Float32 cancellation in A − B (L0 `numerics`): cleared on tested nets. The float32 relative error is about 1e-7 even when A and B reach 3.4e+03 (`c2.json`).
  - Float64 lines per block were 600, not the planned 2000 (gate of 500 met): noted deviation (`L3_test.md`).
  - All lines within a model share one weight draw and the same inputs: open.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Exactness e/S, float64, nets (3072,1024,128,10) / (3072,256,128,64,10) / 6 layers | A−B = F | 3.4e-16 / 2.6e-16 / 2.1e-16 | `results/20261215T025834Z_full/c2.json` |
  | Negative entries in A or B (float64, 13 blocks) | none | 0 | `c2_raw.json`, `c2.json` |
  | Midpoint convexity violations, float64, 600 lines per block × 13 blocks | none | 0 (closest slack −2e-2; threshold 1e-6) | `c2.json` |
  | Float32 convexity, 200 lines per block | – | 0 of 2600 lines violate | `c2.json` |
  | Control (plain logits) shows non-convexity | must | max ρ 0.98 to 0.995 | `c2_verdict.txt` |
  | Toy-net check, float32 | authors 7.451e-08 | 2.235e-08 | `c2_verdict.txt` |
- **Verdict:** **holds**, moderate: no counterexample in random sampling at three architectures and one weight draw each, far from the thresholds. Not a proof. Cannot show: convexity at trained weights, or all inputs.
- **Where it holds:** all tested settings (3 architectures, 13 blocks, input scales 1 and 10, N(0,1) biases). The CE parts g, h were checked for convexity only (no violation); their exactness was not computed.

### C3: Non-asymptotic convergence rates for (proximal, stochastic) BDCA
- **Claim:** "$\min_{0 \leq k<K} \mathbb E [\mathcal G^2(\theta^k)] \leq \frac{2Ln}{K} (f(\theta^0) - f^\star)$" (Prop. `corr:BDC_lsmooth_convergence`, Sec. 4.1, `main.tex:614-622`); further rates in Theorem `thm_bdc_gen_smooth_convergence` and `thm:sbdc_convergence`.
- **Compared against:** prior DCA rates and the ℓ-smooth GD analysis of Li et al. 2024 (`main.tex:344-345`, `775`).
- **Concerns:**
  - Theory assumes exact block solves (`main.tex:586`); experiments use fixed inner gradient steps (NN:857-869, 150 steps, no stopping test): confirmed.
  - ℓ-smoothness evidence is one regression network on California Housing (`main.tex:1588`), and no code exists for it: open.
  - Not checked numerically (the planned quadratic test was left out of the L3 run).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | none | – | – | – |
- **Verdict:** not tested.
- **Where it holds:** not tested.

### C4: Stochastic proximal BDCA beats SGD on CIFAR10 and matches it on FashionMNIST
- **Claim:** "On \textsc{FashionMNIST}, [the update] and SGD attain comparable test performance. On CIFAR10, [it] attains lower test cross-entropy and higher test accuracy under the reported settings." (Sec. 5, `main.tex:1047-1048`; Fig. `fig:NN`)
- **Compared against:** plain SGD (no momentum, weight decay or schedule; NN:1006), same batch size 4096 and same epochs, 10 seeds.
- **Concerns:**
  - Cost: SBDC uses 98,150 backward passes vs 650 for SGD (about 151×) and 19× the wall-clock time (L2, `results/cifar10_bs4096_cpu/*_epoch_logs.csv`): confirmed. The paper compares at equal epochs only.
  - SBDC has method-specific settings and SGD has one step size with no stated search; SGD at bs 1024 reaches 52.8% vs 50.0% at bs 4096 (NN:6892, 6894): confirmed.
  - Plain SGD is the only baseline; the paper says comparison with state-of-the-art "is left for future work" (`main.tex:1244`): confirmed.
  - Text states the CIFAR10 network as (3072,256,128,64,10); the code that produced the figure uses (3072,1024,128,10) (NN:145, 4636): confirmed.
  - Batch sizes 1024 and 2048 were run but not reported; the gap shrinks to about 1 point at bs 1024 (NN:6889-6894): confirmed.
  - FashionMNIST: no authors' code at the paper's settings (NN:121-127); L2 rebuilt it from the text with 3 seeds: confirmed.
  - Different file naming for the CIFAR10 SGD curves: cleared (same means as the notebook, NN:6894, 6888).
  - Hardware dependence: cleared.
  - Test-set selection of settings: open, no evidence either way.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | CIFAR10 test acc, SBDC (reproduction with authors' code, 10 seeds) | 54.182 | 54.503 ± 0.282 | `results/L2_compare.json` |
  | CIFAR10 test acc, SGD | 50.007 | 49.909 ± 0.597 | same |
  | CIFAR10 paired gap SBDC − SGD | +4.18 (unpaired means) | +4.59 ± 0.66; positive on 10/10 seeds | same |
  | FashionMNIST test acc, SBDC / SGD (rebuilt from text, 3 seeds) | 86.753 / 86.218 | 87.06 ± 0.76 / 85.79 ± 0.75 | same |
- **Verdict:** not tested. The result reproduces with the authors' code at equal epochs (L2); tuned SGD or compute-matched comparisons were not run, so whether the advantage survives them is unknown.
- **Where it holds:** reproduced (not tested) at CIFAR10, bs 4096, the code's network, equal epochs, against untuned plain SGD. Brief limit (the planned test would not have shown) : full compute-matched equality, a re-run SBDC on 10 seeds, or FashionMNIST.

### C5: ℓ1−ℓQ gives lower reconstruction error and sparser codes; BDCA beats GD
- **Claim:** "The nonconvex $\ell_1-\ell_Q$ formulation yields both lower reconstruction error and sparser codes." (Fig. `fig:SDL` caption, `main.tex:1011`); "\bdca converges faster and attains a lower objective value compared to GD." (`main.tex:1622`)
- **Compared against:** convex ℓ1 with the same alternating scheme; for the GD claim, joint full-batch GD with one heuristic step size (`main.tex:1615-1620`).
- **Concerns:**
  - Q is set to the true number of nonzeros (SDL:132, 78), and ℓ1 gets no matching information; α untuned: confirmed.
  - "Proportion of zeros" is the fraction with |x| ≤ 0.01 (SDL:187), unstated: confirmed.
  - Reconstruction error is relative and unsquared (SDL:186), not "‖Y − DX‖_F²" as in the text: confirmed (changes scale, not order).
  - Band is ±2 std of 10 runs, not a CI of the mean (SDL:274-297); no seeds set: confirmed.
  - BSDS500 α (file names say 0.1, text and code say 0.2): open; BSDS500 not run in L2.
  - BDCA vs GD: no code; per-iteration comparison with one BDCA iteration containing many inner steps; 3 runs: open.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Synthetic, rec. error iter. 699, ℓ1 | 0.0839 | 0.0856 / 0.0862 / 0.0858 (data seeds 0/1/2) | `results/sdl_synthetic/rec_errors_synthetic_alpha_0_1_seed{0,1,2}.csv` |
  | Synthetic, rec. error, ℓ1−ℓQ | 0.0488 | 0.0504 / 0.0492 / 0.0506 | same |
  | Synthetic, sparsity ℓ1 / ℓ1−ℓQ | 0.8265 / 0.8352 | 0.8281 / 0.8358; 0.8283 / 0.8354; 0.8291 / 0.8356 | `results/sdl_synthetic/sparsities_synthetic_alpha_0_1_seed{0,1,2}.csv` |
- **Verdict:** not tested. The synthetic direction reproduced on 3 datasets (error gap strong; sparsity gap weak, about 0.006 to 0.008 with overlapping ranges), but the Q and α dependence and the GD claim were not tested.
- **Where it holds:** reproduced (not tested) on synthetic data with α=0.1 and Q equal to the true sparsity. Brief limit: BSDS500 behaviour and the paper's exact GD baseline cannot be shown.

## 3. Paper vs code
Citation: `NN:` = `code/Neural Network/BDC_final.ipynb`, `SDL:` = `code/SDL/SDL_final.ipynb` (raw file lines); `tex:` = `paper/src/main.tex`. Source: `L1_code.md`.

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C2 | ReLU BDC recursion and CE g, h | `tex:538-572`, `490-493` | `relu_bdc_AB` NN:306-327, g/h NN:331-341, term for term | Yes |
| C3/C4 | Block subproblem | exact solve (`tex:586`) | fixed 150 GD steps, no stopping test (NN:857-869, 125) | No |
| C4 | CIFAR10 network | (3072,256,128,64,10) (`tex:1636`) | (3072,1024,128,10) (NN:145, 4636) | **No** |
| C4 | CIFAR10 batch size | 4096 | sweep over 1024, 2048, 4096, all run (NN:120, 6906) | 4096 only reported |
| C4 | CIFAR10 SGD | step 1e-1 | plain SGD, no momentum/decay/schedule (NN:122, 1006) | Yes |
| C4 | CIFAR10 headline numbers | 54.182 vs 50.007 | same in notebook summary (NN:6891, 6894) | Yes |
| C4 | FashionMNIST run | 100 epochs, 50 inner steps, SGD 8e-2, etc. | not run; code gives other values (NN:121-127) | **No** |
| C5 | Reconstruction error | "‖Y − DX‖_F²" | relative, unsquared (SDL:186, 653) | **No** |
| C5 | Sparsity | proportion of zeros | fraction with abs(x) ≤ 0.01 (SDL:187, 654) | **No** |
| C5 | Q | Q=5 | `Q = n_nonzero_coefs`, the true sparsity (SDL:132) | Yes (oracle value) |
| C5 | Seeds | – | none set; one synthetic Y shared by all runs (SDL:80) | Not exactly reproducible |
| C5 | Plotted BSDS500 files | `*_alpha_0_1.csv` | code uses α=0.2 (SDL:677); save lines commented out with the 0_1 name (SDL:788, 867) | Plotted files not written by this code |
| C5 | BDCA vs GD, and ℓ-smoothness figure | `tex:1605-1622`, `1588` | no code | Cannot check |

## 4. Reproduction
Source: `L2_reproduce.md`. CPU runs, Python 3.14.10, torch 2.15.0. Intervals: 90% t over seeds (neural nets), mean ± 2 std (SDL), as in the paper.

| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| C4 | CIFAR10 SBDC test acc, ep. 50, bs 4096, 10 seeds | 54.182 [53.66, 54.70] | 54.503 ± 0.282 | `results/L2_compare.json` | Yes (+0.32; one seed's last-step spike in the authors' own log explains most of it) |
| C4 | CIFAR10 SGD test acc | 50.007 [49.31, 50.70] | 49.909 ± 0.597 | same | Yes |
| C4 | CIFAR10 test CE SBDC / SGD | 1.337 / 1.422 | 1.324 / 1.423 | same | Yes |
| C4 | CIFAR10 train acc SBDC / SGD | 71.02 / 53.91 | 71.05 / 53.83 | same | Yes |
| C4 | CIFAR10 paired gap | +4.18 | +4.59 ± 0.66, 10/10 seeds positive | same | Yes, strong |
| C4 | CIFAR10 per seed vs authors' log | – | 19/20 within 0.71 pts | same | Yes, 1 outlier |
| C4 | FashionMNIST (rebuilt from text, 3 seeds, no authors' code) SBDC / SGD | 86.753 / 86.218 | 87.06 ± 0.76 / 85.79 ± 0.75 | same | Roughly; weak (3 seeds) |
| C5 | Synthetic ℓ1 rec. error, iter. 699 | 0.0839 | 0.0856 / 0.0862 / 0.0858 | `results/sdl_synthetic/` | Near (2–3% above) |
| C5 | Synthetic ℓ1−ℓQ rec. error | 0.0488 | 0.0504 / 0.0492 / 0.0506 | same | Yes |
| C5 | Synthetic sparsity ℓ1 / ℓ1−ℓQ | 0.8265 / 0.8352 | 0.828–0.829 / 0.835–0.836 | same | Yes; weak gap |
| C5 | BSDS500 | 0.4592 / 0.4109 | not run | – | Not checked |

## 5. Not tested
- **C3:** no L3 test. The planned exact-solve quadratic check and the ℓ-smoothness figure (no authors' code) were left out.
- **C4:** the L3 tests (tuned SGD with momentum, compute-matched SGD, paired analysis of the unreported batch sizes) were not run. FashionMNIST rests on a 3-seed rebuild with no authors' code.
- **C5:** the Q, α and sparsity-cutoff tests and the BDCA-vs-GD test were not run. BSDS500 was skipped (Kaggle credentials, cost).
- **C1:** "exponentially smaller" and the abstract's broader claim about polynomials and tensor factorization were not tested; the lower bound "at least 30" is not independently confirmed.
- **C2:** trained weights, adversarial lines, and CE g/h exactness were not tested.
- The second copy of the paper (`BDC_CameraReady.pdf`) was not read; differences from `main.tex` are unchecked. PDF page numbers were not available, so locations are given as `main.tex` lines.

## 6. How to rerun
- Audit: `./audit.sh 2604.17560 --level <level>`
- Test: `bash papers/2604.17560/work/run_l3.sh quick` (C1 and C2; `full` for the reported numbers)
- Environment: uv project in `papers/2604.17560/work/` (`uv.lock`). L2: local Apple M1 Pro CPU, 16 GB (`logs/hardware_local_20261212T024826Z.txt`). L3: container CPU, 8 threads, no GPU, torch 2.15.0, Python 3.14.10 (`logs/env_20261215T024755Z_L3_test.txt`).

## 7. Provenance
- Paper: LaTeX source `paper/src/main.tex` with figure data in `paper/src/Data/` (arXiv 2604.17560; version and fetch date not recorded in the level files)
- Code: OpenReview supplementary snapshot (no URL, no commit). `BDC_final.ipynb` sha256 `2eac4f8e0af6514547ad4afe7886505aec305227d25e6b137bcc49116033aa41`; `SDL_final.ipynb` sha256 `c29da30ee45205a17180e42c24b0ccd0aa7a50a3932c823cca0faa61fae92fb5`
- Logs: `papers/2604.17560/logs/`
