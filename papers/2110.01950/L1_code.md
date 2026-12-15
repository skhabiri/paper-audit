# L1 code audit: Classification of high-dimensional data with spiked covariance matrix structure (2110.01950)

## Code
- Source: none found for the proposed method (lda∘pca, qda∘pca). The only repository the paper links is the AdaLDA baseline: https://github.com/linjunz/ADAM, commit `fd0b125517b815f82da23935e66e3dfcd6c56ee7`, found via the paper link (`main.tex:1147-1148`; `paper/SOURCE.txt`). This is third-party code by Cai & Zhang, not the authors' code.
- Search for the authors' own code, all negative:
  - The arXiv abstract page (v1 and current) lists no code or supplementary link, only arXiv's generic third-party finders.
  - Papers with Code lists "no code implementations" for the paper (https://paperswithcode.com/author/yin-jen-chen).
  - A web search for a GitHub repository by the authors found nothing.
  - The OpenReview forum (https://openreview.net/forum?id=6bQDtTbaQs) returned a bot-check page and could not be read, so its supplementary material is **unchecked**. This is the one remaining lead (`code_elsewhere`, open).
- The remaining baselines are named but not pinned:
  - DSDA: R package TULIP (`main.tex:1144-1145`)
  - CAT-LDA: R package sda (`main.tex:1146`)
  - Rotation step: Matlab "HDRotation" code from a personal page (`main.tex:1152-1153`)
  - NSC and SLDA: no implementation named.
  - No package versions are given.
- Because no code exists for lda∘pca, the paper-vs-code table below covers the AdaLDA baseline line by line. For lda∘pca, it records what Algorithm 1 and §4 specify, which an L2 reimplementation must follow.

## Code version
- Paper date: 2021-10-05 (arXiv v1, per the arXiv abstract page). Later versions are v2 (2025-07-28) and v3 (2026-01-17, the TMLR camera-ready). The paper gives no date for its experiments. The tables were revised after v1 (*inferred*, from the version history), but the paper-era test is moot because every commit predates v1. Pinned commit date: 2017-11-21.
- Later commits that change code a claim depends on: none. `git log` shows 10 commits, all dated 2017-11-20 or 2017-11-21. None comes after 2021-10-05.
- Paper-era commit: same as pinned.

## Paper vs code
"n/a (no code)" means the setting belongs to lda∘pca or to an unpinned baseline, so there is no line to cite. Those rows record the paper's specification for L2.

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C1-C5 | lda∘pca implementation | Algorithm 1 (`main.tex:630-665`): PCA → $\hat{\mathcal W}=\hat U\hat D\hat U^\top+\hat\sigma^{-1}(I-\hat U\hat U^\top)$ → top-$s$ of $\hat\zeta$ → Fisher rule with threshold $\ln(n_1/n_2)$ | n/a (no code) | cannot check |
| C1 | Feature selection | Theorem: hard threshold $t_n=(n^{-1}\ln p)^\alpha$, known $d$ | n/a; the experiments use top-$s$ by CV (`main.tex:1230-1231`) | paper-internal mismatch (L0 flag) |
| C1 | QDA variant | Algorithm 3 (`alg:PCQDA`, `main.tex:1871-1926`) | n/a; no experiment and no code | cannot check |
| C2, C3, C5 | $p$, $n$, test size | $p=800$, $n_1=n_2=100$ train, 100+100 test (`main.tex:1159-1161`) | n/a | – |
| C2, C3, C5 | Replicates / seeds | 200 Monte Carlo replicates (`main.tex:1162`); new CV folds each replicate (`main.tex:1230`); **no seeds stated** | n/a | cannot check |
| C2, C3 | lda∘pca tuning | $d$ = smallest $k$ with cumulative eigenvalue ratio ≥ 0.9; $s\in\{1..30\}$ by 5-fold CV, ties go to the smallest $s$ (`main.tex:1225-1231`) | n/a | – |
| C2, C3 | AdaLDA estimator | AdaLDA of Cai & Zhang 2019, "based on Matlab codes provided in ADAM" (`main.tex:1147`) | Two-step constrained-$\ell_1$ LP via `linprog` interior-point (`AdaLDA.m:26-44`); pooled $\hat\Sigma=(\mathrm{cov}(x)+\mathrm{cov}(y))/2$ (`AdaLDA.m:25`) | yes, in method |
| C2, C3 | AdaLDA tuning | "requires no tuning parameters" (`main.tex:1142`), **but** "tuning parameters for each classifier are chosen using five-fold CV" (`main.tex:1209`); no grid given | One scalar `lambda0`, default 1 (`AdaLDA.m:18`), which scales the step-1 bound `B` (`AdaLDA.m:29`) and the step-2 bound `lambda` (`AdaLDA.m:39`) | unknown: the paper contradicts itself, and the value or grid used is not stated |
| C2, C3 | AdaLDA runnable as released | Used as provided | `function [error, IDX] = AdaLDA(xt,yt,ztest,label_z,lambda0=1)` (`AdaLDA.m:18`): a default value in the signature is not valid MATLAB syntax (*inferred*: it is not valid Octave either), so the file does not parse as released. The authors must have edited it. Their edited version is not available. | mismatch (an unpublished modification) |
| C3 | AdaLDA solver failure handling | Near-chance error (44.55-47.89%) attributed to "numerical instability when solving the linear programming problem" (`main.tex:1417-1419`) | `linprog` exitflag is never checked (`AdaLDA.m:34`, `AdaLDA.m:43`), and `'Display','none'` hides solver messages (`AdaLDA.m:33`). An infeasible or non-converged LP returns `[]` or a non-optimal point, which is used as `beta` without warning. | consistent with the authors' explanation, but the failure would be silent |
| C3 | AdaLDA(reg) | $\tilde\Sigma=\hat\Sigma+\sqrt{n^{-1}\ln p}\,I$ in place of $\hat\Sigma$ (`main.tex:1424-1427`) | Not in the code; it uses $\hat\Sigma$ directly (`AdaLDA.m:25,31,41`) | an unpublished modification (cannot check) |
| C2, C3 | AdaLDA $n$ | (sample size $n$ in $\sqrt{\ln p/n}$) | `n` = rows of `xt` only, i.e. $n_1$ (`AdaLDA.m:20`) | fine for $n_1=n_2=100$ |
| C4 | AdaLDA(reg) on unbalanced real data | Leukaemia 27/11, lung 120/25 (`main.tex:1658-1672`) | Uses $n=n_1$ (`AdaLDA.m:20`); equal-weight pooling of the two class covariances (`AdaLDA.m:25`); decision threshold `<=1e-06`, i.e. 0, with **no $\ln(n_1/n_2)$ prior term** (`AdaLDA.m:46`). lda∘pca uses $\ln(n_1/n_2)$ (`main.tex:657`). | differs from lda∘pca's rule on unbalanced data (if the authors used it as released) |
| C2, C3 | AdaLDA classification rule | Fisher rule $\hat\beta^\top(z-\bar\mu)$ | `(ztest - mean(mu,2)')*beta <= 1e-06` → class 2, with $\hat\delta=\bar x-\bar y$ (`AdaLDA.m:24,46`) | yes |
| C2, C3 | Rotation baseline | HDRotation Matlab code, $\gamma=0.25$ (`main.tex:1152-1153`) | n/a (not pinned; personal web page) | cannot check |
| C2, C3, C4 | DSDA, CAT-LDA | R TULIP, R sda; grids for DSDA not stated; CAT-LDA top 1-30 (`main.tex:1144-1146`, `1234-1236`) | n/a (no versions, no grids) | cannot check |
| C2, C3 | SLDA | sparsity of $\mu_1-\mu_2$ given as known; threshold grid $\{1,1.5,\dots,5\}\sqrt{n^{-1}\ln p}$ (`main.tex:1210-1217`) | n/a (implementation not named) | cannot check |
| C2, C3 | NSC | five-fold CV (`main.tex:1209`) | n/a (implementation not named) | cannot check |
| C4 | Data and split | Leukaemia (Golub 1999), $p=7128$, train 27 ALL + 11 AML, test 20 + 14; lung (Gordon 2002, the filtered version of Pun & Hadimaja 2021), $p=1577$, train 120 AD + 25 MPM, test 30 + 6 (`main.tex:1654-1672`) | n/a (no data files or preprocessing code) | cannot check |
| C4 | Real-data tuning | leave-one-out CV (`main.tex:1681-1682`); $d$ rule not stated | n/a | cannot check |
| C5 | Sensitivity model | Eq. `eq:model4`, $(\rho_1,\rho_2)=(1.5,0.3)$, $d\in\{1,2,3\}$, same Monte Carlo and CV set-up as §4.1 (`main.tex:2175-2190`) | n/a | – |

## Flags
- **`code_elsewhere`** (C1-C5): open. No code for lda∘pca or qda∘pca is linked in the paper or on arXiv, and Papers with Code lists none. The OpenReview supplementary could not be read (bot check). If it holds code, L2 should use it.
- **`paper_code_mismatch`** (C1): confirmed as a paper-internal mismatch.
  - The theorem's procedure (hard threshold $t_n$, known $d$) is not the one run in the experiments: top-$s$ by CV with $s\le30$, and $d$ from the 90% rule (`main.tex:1225-1231`).
  - There is no code to show which procedure was actually run.
- **`weak_baseline`** (C3): confirmed as plausible, and the cause cannot be checked.
  - The released AdaLDA never checks `linprog`'s exitflag and suppresses its output (`AdaLDA.m:33-34`, `AdaLDA.m:43`). Non-converged solutions would therefore pass silently into `beta`, which fits the near-chance errors in Table 5.
  - The released file does not parse (`AdaLDA.m:18`), so the authors ran an edited copy that was not released.
  - AdaLDA(reg) is the authors' own change (`main.tex:1424-1427`) and is not in the code.
  - Implementations of SLDA and NSC are not identified.
- **`weak_baseline`** (C4, new): open. If AdaLDA.m was used as released apart from the $\tilde\Sigma$ change, AdaLDA(reg) on the unbalanced real data has these differences:
  - It uses $n=n_1$ in its bounds (`AdaLDA.m:20`).
  - It pools the two class covariances with equal weight (`AdaLDA.m:25`).
  - It classifies at threshold 0 with no prior term (`AdaLDA.m:46`), while lda∘pca uses $\ln(n_1/n_2)$ (`main.tex:657`).

  This could only hurt AdaLDA(reg). However, Tables 7-8 show AdaLDA(reg) tying lda∘pca on test error, so the effect on C4's accuracy part is nil. Its effect on model size is unknown.
- **`unequal_tuning`** (C2, C3): open, upgraded from weak.
  - The paper says AdaLDA "requires no tuning parameters" (`main.tex:1142`) and also that every classifier is tuned by five-fold CV (`main.tex:1209`).
  - The code exposes `lambda0` (`AdaLDA.m:18,29,39`).
  - Whether AdaLDA was tuned, and over what grid, is unknown. DSDA's grid is also unstated.
  - lda∘pca's grid is fully stated: $s\in\{1..30\}$ and the 90% rule for $d$.
- **`weak_statistics`** (C2-C5): open, as in L0. The paper states no seeds and gives no per-replicate results, so paired comparisons need a full re-run.
- **Table integrity, $\rho=0.7$ vs $0.8$** (C2): open. There is no code or result files to check whether the $\rho=0.8$ rows for Oracle, lda∘pca, SLDA and NSC are copies. Only a re-run can settle it. The Oracle row needs no tuning, and its Bayes error can be computed exactly from $\Sigma$ and $\mu$, so it is the cheapest check.
- **`selective_reporting`** (C2-C5): open, as in L0. The code does not bear on it.
- **`data_leakage`** (C4): open. There is no preprocessing or tuning code, so it cannot be checked whether the lung cancer variance filter (from Pun & Hadimaja 2021) was fit on all 181 samples, train and test together. If it was, the filtering saw the test set (*inferred* risk). Likewise, LOOCV on the training set only cannot be verified.
- **`code_version`** (all): cleared. All ADAM commits are from 2017, before the paper's v1 (2021-10-05).

## For L2
- **Environment:**
  - Python 3.11+ in a uv project in `work/`: numpy, scipy (`linprog` with HiGHS for an AdaLDA port), scikit-learn.
  - R ≥ 4.x with TULIP (DSDA), sda (CAT-LDA) and pamr (NSC, *inferred*: the paper does not name an NSC implementation).
  - The original AdaLDA is MATLAB with `linprog` interior-point. Either a MATLAB licence plus a one-line signature fix in a `work/` copy (`AdaLDA.m:18`), or a scipy port checked against it on small cases. MATLAB is likely unavailable, so plan the scipy port and note any solver difference.
  - lda∘pca must be reimplemented from Algorithm 1 (`main.tex:630-665`).
- **Hardware:** CPU only. $p=800$ eigendecompositions and LPs with $2p=1600$ variables are laptop-scale.
- **Data:**
  - Simulations: generated from the formulas (`main.tex:1159-1206`, `eq:model4` at `main.tex:2175-2186`).
  - Leukaemia: the Golub et al. 1999 train/test files (38/34). They are public, e.g. the Broad Institute release or Bioconductor `golubEsets`.
  - Lung cancer: the filtered $p=1577$ version from Pun & Hadimaja (2021). Its source must be located. The raw Gordon et al. 2002 data has 12533 genes, so the filter must be reproduced exactly or obtained from those authors.
- **Command for each headline number:** none exists. L2 needs to write:
  - `work/sim.py --model {1,2,3,4} --rho … --reps 200` for Tables 1-6 and 13-14 (lda∘pca, Oracle, and DSDA via an R bridge).
  - `work/realdata.py` for Tables 7-8 (LOOCV).
  - Priority for matching the authors' numbers: (1) the exact Oracle error (needs no tuning, and tests the $\rho=0.7/0.8$ duplication); (2) lda∘pca on Model 1 at $\rho=0.5$ (1.74%) and Model 3 (5.07/12.39/13.72%); (3) DSDA on the same settings; (4) leukaemia 1/34 with 12 features.
- **Estimated cost:**
  - lda∘pca: 200 replicates × 5-fold CV × 30 values of $s$ needs one eigendecomposition per fold, so about minutes per setting and under an hour for all of Tables 1-6 and 13.
  - DSDA via TULIP: a few CPU-hours in total.
  - AdaLDA with CV over `lambda0`: 2 LPs × (5 folds × grid + 1) × 200 replicates × 13 settings, which is about 10⁵ LPs at 1600 variables, roughly 1-2 CPU-days. Run only where a claim needs it (the C3 baseline).
  - Real data: minutes.

## Suggested next step
Before L2, retry the OpenReview page in a browser to check for a supplementary zip. If code is found, it replaces the reimplementation plan.

Otherwise, L2 should go ahead on a reimplementation, labelled as such. Any mismatch could then come from the reimplementation as well as from the paper.

1. **C2 (Model 1).** Start with the exact Oracle Bayes error at each $\rho$, which needs no fitting. It settles the $\rho=0.7/0.8$ table duplication cheaply. Then run lda∘pca and DSDA at $\rho\in\{0.5,\dots,0.9\}$ with fixed seeds and paired comparisons.
2. **C3 (Model 3).** The claim rests on the gap to DSDA, because AdaLDA and SLDA are near chance through a solver failure that is unverified and silent. An L3 test should rerun AdaLDA with the exitflag checked, a robust solver (HiGHS) and CV over `lambda0`, to see whether "best of all" survives a working AdaLDA.
3. **C4 (real data).** The test errors tie, so only model size is informative. Repeated random stratified splits are the natural L3 test. It depends on obtaining the exact lung-cancer feature filter.
4. **C5 (choice of $d$).** This is cheap to extend to $d\in\{1,\dots,10\}$ and to the $d$ picked by the 90% rule.
5. **C1 (theory).** It has no experiment and no code, so it needs a dedicated L3 simulation in the theorem's regime: hard threshold, sparse $\zeta$, $\lambda=\Theta(p)$, growing $n$ and $p$.
