# Audit report: Classification of high-dimensional data with spiked covariance matrix structure

**Paper:** Yin-Jen Chen, Minh Tang, TMLR (camera-ready January 2026), arXiv 2110.01950 · **Code:** none found for the proposed method (lda∘pca). The only linked repository is the AdaLDA baseline, https://github.com/linjunz/ADAM at `fd0b125517b815f82da23935e66e3dfcd6c56ee7` (third-party, not the authors') · **Audited:** 2026-12-15
**Deepest level reached:** L1 code audit

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: lda∘pca (and qda∘pca) is asymptotically Bayes-optimal under a spiked covariance model | not tested | Theorem uses a hard threshold and known $d$; the experiments use top-$s$ by CV and a 90%-variance $d$. No experiment in the theorem's regime; none for QDA. Abstract's growing-$s$ wording vs fixed $s_0$ in Assumption 2. | L1 |
| C2: On Model 1 (equal correlation), lda∘pca has the highest accuracy with few features | not tested | Paper's own Table 1 shows it is not best at $\rho=0.8$ and $0.9$. $\rho=0.7$ and $\rho=0.8$ columns identical for Oracle, lda∘pca, SLDA, NSC (likely copy error). No paired tests. AdaLDA tuning unclear. NSC missing from Table 2. | L1 |
| C3: On Model 3 (random correlation), lda∘pca has the lowest error and the fewest features | not tested | Table 6 shows an AdaLDA variant with fewer features in every column. AdaLDA and SLDA near chance; released AdaLDA hides solver failures and does not parse as released. No paired tests. | L1 |
| C4: On real gene-expression data, lda∘pca is as accurate as state-of-the-art methods with fewer features | not tested | One split per dataset, test sets of 34 and 36, test errors tie. 2 datasets, 4 of 9 methods. Possible leakage in the lung-cancer gene filter (unchecked). | L1 |
| C5: Overestimating $d$ does no harm; underestimating it degrades accuracy | not tested | One $(\rho_1,\rho_2)$ setting; overestimation tested only at $d=3$. Model violates the coherence assumption. Small differences within noise. Text/table mismatch (49.46 vs 49.35). | L1 |

The paper proposes lda∘pca, a classifier that whitens high-dimensional data using its top principal components and then picks a few features, and claims it is Bayes-optimal in theory and more accurate with fewer features than other methods in simulations and on two gene-expression datasets. The audit read the paper and looked for code: the authors released no code for their method, so nothing was reproduced or tested (L2 and L3 not run), and every verdict is "not tested". Reading the paper found that the headline wording is stronger than the paper's own tables (C2, C3), that two Model 1 table columns look copied, and that the theory covers a different procedure from the one used in the experiments.

## 2. Claims
### C1: lda∘pca (and qda∘pca) is asymptotically Bayes-optimal under a spiked covariance model
- **Claim:** "we show that the resulting classifier is Bayes optimal whenever $n \rightarrow \infty$ and $s \sqrt{n^{-1} \ln p} \rightarrow 0$. Notably, our theory also guarantees Bayes optimality for the corresponding quadratic discriminant analysis (QDA)." (Abstract; formal statement Theorem 3, §3; QDA version Appendix C, `thm:infty_norm_QDA`)
- **Compared against:** the Bayes error $R_F$ of the oracle Fisher rule (Eq. `eq_RF`); contrasted with Wang & Jiang-type spiked LDA (Remark `rem:spiked_compare`).
- **Concerns:**
  - Theory vs experiments, **confirmed** (paper-internal): the theorem uses a hard threshold $t_n=(n^{-1}\ln p)^\alpha$ and known $d$; the experiments use top-$s$ with $s\le30$ chosen by CV and $d$ from a 90%-variance rule (`main.tex:1225-1231`). No code shows which was actually run (L1_code.md).
  - Claim wording, **open**: the abstract's condition suggests $s$ may grow, but Assumption 2 fixes $s_0\le M$ and Remark `rem:sparsity_discussion` leaves growing $s_0$ "to the interested reader" (L0_read.md).
  - No numerical check, **open**: no simulation is in the theorem's regime (growing $n,p$, sparse $\zeta$, $\lambda=\Theta(p)$); Models 1 and 3 have dense $\zeta$; the QDA claim has no experiment and no code (L0_read.md, L1_code.md).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Theorem 3 regime (growing $n,p$, sparse $\zeta$) | $\hat R-R_F\to0$ a.s. (Theorem 3) | not run | L0_read.md |
- **Verdict:** not tested, no strength (no L2 or L3 run).
- **Where it holds:** not tested

### C2: On Model 1 (equal correlation), lda∘pca has the highest accuracy with few features
- **Claim:** "For data generated according to Model 1, Table \ref{tab:err model1} and Table \ref{tab:nonzero model1} show that $\mathrm{lda} \circ \mathrm{pca}$ achieves the highest accuracy while using only a small number of features compared to the other classifiers." (§4.1, Tables 1-2)
- **Compared against:** NSC, SLDA, DSDA (R TULIP), AdaLDA (Matlab, ADAM repo), CAT-LDA (R sda), DSDA(rot), AdaLDA(rot); $p=800$, $n_1=n_2=100$, 200 Monte Carlo replicates, five-fold CV.
- **Concerns:**
  - Wording stronger than tables, **open**: Table 1 shows lda∘pca is not best at $\rho=0.8$ (0.55 vs AdaLDA(rot) 0.13) or $\rho=0.9$ (0.22 vs 0.00 for several methods) (L0_read.md).
  - Table integrity, **open**: the $\rho=0.7$ and $\rho=0.8$ columns are identical for Oracle, lda∘pca, SLDA and NSC in Tables 1, 2, 10 and 11, though the Bayes error should change with $\rho$; *inferred* copy error. No code or result files to check (L0_read.md, L1_code.md).
  - Unequal tuning, **open**: the paper says AdaLDA "requires no tuning parameters" (`main.tex:1142`) and also that every classifier is tuned by five-fold CV (`main.tex:1209`); the code exposes `lambda0` (`AdaLDA.m:18,29,39`); grids for AdaLDA and DSDA unstated; lda∘pca and CAT-LDA capped at 30 features (L1_code.md).
  - Released AdaLDA does not parse as released (`AdaLDA.m:18`), so the authors ran an unpublished edited copy, **confirmed** (L1_code.md).
  - Weak statistics, **open**: mean (SD) only, no paired test, no seeds (L0_read.md, L1_code.md).
  - Selective reporting, **open**: NSC missing from Table 2; AdaLDA(rot) uses fewer features than lda∘pca at $\rho\le0.8$ (5.68 vs 12.04 at $\rho=0.5$), at higher error (L0_read.md).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Model 1, $\rho=0.5$, test error % | lda∘pca 1.74 (1.00), DSDA 3.27 (1.47), AdaLDA 4.15 (1.61), Oracle 1.37 (0.87) (Table 1) | not run | L0_read.md |
  | Model 1, $\rho=0.5$, features | lda∘pca 12.04, DSDA 96.20, AdaLDA 46.54 (Table 2) | not run | L0_read.md |
- **Verdict:** not tested, no strength (no L2 or L3 run).
- **Where it holds:** not tested (the paper's own Table 1 supports the accuracy part only at $\rho\in\{0.5,0.6,0.7\}$, per L0_read.md)

### C3: On Model 3 (random correlation), lda∘pca has the lowest error and the fewest features
- **Claim:** "Finally for Model~3, Table~\ref{tab: err model5} and Table~\ref{tab: random correlation} show that $\mathrm{lda} \circ \mathrm{pca}$ has both the highest accuracy as well as the smallest number of selected features among all the considered classifiers; DSDA has a slightly worse accuracy and also selected a much larger number of features" (§4.1, Tables 5-6)
- **Compared against:** the C2 baselines plus AdaLDA(reg) and AdaLDA(reg+rot); $\Sigma=\mathcal L\mathcal L^\top+c_\mathcal{L}I$ with $\mathcal L$ drawn from $\mathcal U(-1,1)$, $\mathcal N(0,1)$ or $t_5$; set-up otherwise as C2.
- **Concerns:**
  - "Fewest features" contradicted by the paper, **open**: in every Table 6 column an AdaLDA variant uses fewer features than lda∘pca (e.g. $\mathcal U(-1,1)$: AdaLDA(reg+rot) 9.86 vs 11.93), though at much higher error (L0_read.md).
  - Weak baseline, **open (plausible)**: AdaLDA is at 44.55-47.89% error and SLDA about 50%; the authors blame LP instability. The released AdaLDA never checks `linprog`'s exitflag and hides solver output (`AdaLDA.m:33-34`, `AdaLDA.m:43`), so failures would pass silently; it does not parse as released (`AdaLDA.m:18`); AdaLDA(reg) is not in the code (`AdaLDA.m:25,31,41`). SLDA and NSC implementations are not named (L1_code.md).
  - Weak statistics, **open**: no paired test; *inferred* that the 2.3-4.5 point gap to DSDA is probably beyond seed noise, unchecked (L0_read.md).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Model 3, test error % ($\mathcal U$ / $\mathcal N$ / $t_5$) | lda∘pca 5.07 / 12.39 / 13.72; DSDA 7.32 / 16.92 / 17.90 (Table 5) | not run | L0_read.md |
  | Model 3, features ($\mathcal U$ / $\mathcal N$ / $t_5$) | lda∘pca 11.93 / 11.48 / 11.37; DSDA 66.00 / 65.63 / 64.91 (Table 6) | not run | L0_read.md |
- **Verdict:** not tested, no strength (no L2 or L3 run).
- **Where it holds:** not tested

### C4: On real gene-expression data, lda∘pca is as accurate as state-of-the-art methods with fewer features
- **Claim:** "Table \ref{tab:leukaemia} and \ref{tab: lung cancer} indicate that the performance of $\mathrm{lda} \circ \mathrm{pca}$ is competitive with existing state-of-the-art classifiers while also operating on a substantially lower-dimensional representation." (§4.2, Tables 7-8)
- **Compared against:** DSDA, AdaLDA(reg), NSC, tuned by leave-one-out CV; one fixed train/test split each of leukaemia ($p=7128$, 38/34) and lung cancer ($p=1577$, 145/36).
- **Concerns:**
  - Weak statistics, **open**: one split, test sets of 34 and 36; test errors tie (1/34 for three methods, 0/36 for all four), so only model size separates the methods (L0_read.md).
  - Selective reporting, **open**: 2 datasets and 4 of 9 methods, selection not explained (L0_read.md).
  - Data leakage, **open**: no preprocessing code; whether the lung-cancer variance filter saw the test samples, and whether LOOCV used training data only, cannot be checked (L1_code.md).
  - Baseline handling, **open**: if AdaLDA.m was used as released, AdaLDA(reg) on unbalanced data uses $n=n_1$ (`AdaLDA.m:20`), equal-weight pooling (`AdaLDA.m:25`) and no prior term (`AdaLDA.m:46`); this could only hurt it, and it ties on error anyway; effect on model size unknown (L1_code.md).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Leukaemia (test errors, features) | lda∘pca 1/34, 12; DSDA 1/34, 36; AdaLDA(reg) 1/34, 18; NSC 3/34, 24 (Table 7) | not run | L0_read.md |
  | Lung cancer (test errors, features) | all 0/36; lda∘pca 20, DSDA 25, AdaLDA(reg) 388, NSC 1206 (Table 8) | not run | L0_read.md |
- **Verdict:** not tested, no strength (no L2 or L3 run).
- **Where it holds:** not tested

### C5: Overestimating $d$ does no harm; underestimating it degrades accuracy
- **Claim:** "Table~\ref{tab:err model4} shows that correct specifying or overestimating $d$ results in classification errors comparable to DSDA whereas underestimating $d$ leads to a notable degradation in performance. Since overestimation does not harm accuracy, we recommend, in practice, selecting $d$ as the smallest integer such that the cumulative eigenvalue ratio ... $\geq 0.9$" (Appendix A.2, Tables 13-14)
- **Compared against:** Oracle and DSDA on Eq. `eq:model4` with $(\rho_1,\rho_2)=(1.5,0.3)$, true $d=2$.
- **Concerns:**
  - Selective reporting, **open**: one $(\rho_1,\rho_2)$ setting; overestimation tested only at $d=3$; $u_2=(e_1-e_2)/\sqrt2$ violates bounded coherence (Assumption 4) (*inferred*, L0_read.md).
  - Text/table mismatch, **open**: text says DSDA selects 49.46 features, Table 14 says 49.35; lda∘pca(d=2) and (d=3) have identical errors but different model sizes (L0_read.md).
  - Weak statistics, **open**: 0.55 vs 0.50 with SDs ≈0.5-0.6 is within noise (L0_read.md).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Eq. `eq:model4`, test error % | Oracle 0.30 (0.36); $d=1$ 24.19 (23.09); $d=2$ 0.55 (0.60); $d=3$ 0.55 (0.60); DSDA 0.50 (0.49) (Table 13) | not run | L0_read.md |
  | Eq. `eq:model4`, features | $d=1$ 1.49; $d=2$ 3.82; $d=3$ 3.71; DSDA 49.35 (Table 14) | not run | L0_read.md |
- **Verdict:** not tested, no strength (no L2 or L3 run).
- **Where it holds:** not tested

## 3. Paper vs code
No code exists for lda∘pca, so only the AdaLDA baseline (ADAM repo at `fd0b125`) could be checked line by line. Rows that matter (from L1_code.md):

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C1-C5 | lda∘pca implementation | Algorithm 1 (`main.tex:630-665`) | n/a (no code) | cannot check |
| C1 | Feature selection | Theorem: hard threshold $t_n$, known $d$ | n/a; experiments use top-$s$ by CV (`main.tex:1230-1231`) | paper-internal mismatch |
| C1 | QDA variant | Algorithm 3 (`main.tex:1871-1926`) | n/a; no experiment and no code | cannot check |
| C2, C3, C5 | Replicates / seeds | 200 replicates (`main.tex:1162`); no seeds stated | n/a | cannot check |
| C2, C3 | AdaLDA estimator | AdaLDA from ADAM Matlab code (`main.tex:1147`) | Two-step constrained-$\ell_1$ LP via `linprog` (`AdaLDA.m:26-44`) | yes, in method |
| C2, C3 | AdaLDA tuning | "requires no tuning parameters" (`main.tex:1142`) but all tuned by five-fold CV (`main.tex:1209`) | `lambda0`, default 1 (`AdaLDA.m:18,29,39`) | unknown |
| C2, C3 | AdaLDA runnable as released | Used as provided | Default value in function signature is invalid MATLAB (`AdaLDA.m:18`) | mismatch (unpublished modification) |
| C3 | AdaLDA solver failure handling | Near-chance error blamed on LP instability (`main.tex:1417-1419`) | exitflag never checked, output hidden (`AdaLDA.m:33-34,43`) | consistent, but failure would be silent |
| C3 | AdaLDA(reg) | $\tilde\Sigma=\hat\Sigma+\sqrt{n^{-1}\ln p}\,I$ (`main.tex:1424-1427`) | Not in code (`AdaLDA.m:25,31,41`) | unpublished modification |
| C4 | AdaLDA(reg) on unbalanced data | lda∘pca uses $\ln(n_1/n_2)$ (`main.tex:657`) | $n=n_1$ (`AdaLDA.m:20`), equal pooling (`AdaLDA.m:25`), threshold 0 (`AdaLDA.m:46`) | differs (if used as released) |
| C2, C3, C4 | DSDA, CAT-LDA, SLDA, NSC, rotation | Named packages or none; no versions or grids | n/a (not pinned) | cannot check |
| C4 | Data and split | Leukaemia 38/34; lung (filtered, $p=1577$) 145/36 (`main.tex:1654-1672`) | n/a (no data or preprocessing code) | cannot check |

## 4. Reproduction
Not run.

## 5. Not tested
All five claims (C1-C5). L2 and L3 were not run. The authors released no code for lda∘pca or qda∘pca (the OpenReview supplementary could not be read and remains an open lead), so any reproduction would need a reimplementation from Algorithm 1, and the paper gives no seeds or per-replicate results (L1_code.md).

## 6. How to rerun
- Audit: `./audit.sh 2110.01950 --level L2` (next level; L0 and L1 done)
- Test: no L3 test
- Environment: none

## 7. Provenance
- Paper: arXiv 2110.01950, current version (v3, 2026-01-17, TMLR camera-ready, per L1_code.md), LaTeX source and PDF in `paper/`, fetched 2026-12-15T18:27Z (`paper/SOURCE.txt`)
- Code: https://github.com/linjunz/ADAM at `fd0b125517b815f82da23935e66e3dfcd6c56ee7` (AdaLDA baseline only; not the authors' code)
- Logs: `papers/2110.01950/logs/`
