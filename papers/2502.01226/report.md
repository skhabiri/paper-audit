# Audit report: Adaptive Prior Selection in Gaussian Process Bandits with Thompson Sampling

**Paper:** Jack Sandberg, Morteza Haghir Chehreghani (Chalmers University of Technology and University of Gothenburg), arXiv preprint, current version v4 2026-06-08 (v1 2025-02-03; `L1_code.md`); L1 notes a NeurIPS 2026 poster page, the source names no venue (`L0_read.md`), arXiv 2502.01226 · **Code:** https://github.com/MachineLearning-DecisionMaking/Adaptive-Prior-Selection-GP-Bandits at `cea169f1dc19b1ba4a06bfd736d5543a3506c606` (not linked from the paper; found by search, attributed to the authors via `README.md:1-3,73-80` and the commit author) · **Audited:** 2026-12-15
**Deepest level reached:** L1 code audit

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: Sublinear Bayesian regret bound for HP-GP-TS in terms of the hyperprior-weighted MIG | not tested | Constants differ between main text and appendix ($\sqrt{12\ldots}$ vs $\sqrt{14\ldots}$ in $\xi_t(p)$; $\eta$ vs $\eta_T$; $3\delta$ vs $6\delta$), open; one bound term is $\O(\lvert P\rvert\sqrt{T})$ | L1 |
| C2: TS-based methods have lower regret than PE-GP-UCB across all experiments | not tested | PE-GP-UCB's $\beta_t$ is the untuned theory-style value and the gap may depend on it (`unequal_tuning`, open); authors' own PE-GP-UCB implementation (`weak_baseline`); code's $\beta_t$ differs from Theorem 4.2 (`paper_code_mismatch`); released code postdates all paper versions (`code_version`) | L1 |
| C3: HP-GP-TS has the lowest regret or is within 1 s.e. of the best, in every experiment | not tested | The code's "within 1 s.e." rule is overlapping intervals, looser than the text; PeMS and the $T=1500$ lengthscale ties pass only under it (`weak_statistics`); no paired test; $T=1500$ seed count unstated; unstated SCoreBO change (minor); `code_version` | L1 |
| C4: HP-GP-TS regret does not increase with the number of priors $\lvert P\rvert$ | not tested | Subspace regret rises monotonically 88.3 → 90.8 (~2.8 s.e.) over $\lvert P\rvert=5..16$ (`weak_statistics`); design cannot go past $\lvert P\rvert=16$; lengthscale family is near-duplicate priors (`selective_reporting`); `code_version` | L1 |
| C5: HP-GP-TS selects the true prior much more often than the elimination methods | not tested | Against MAP GP-TS the gap is 0.3 points (63.2% vs 62.9%) with no interval (`weak_statistics`); accuracy reported for kernel and subspace only; `code_version` | L1 |

The paper proposes HP-GP-TS, a Thompson-sampling method that picks among several candidate Gaussian-process priors, proves a regret bound for it, and reports that it matches or beats other methods on synthetic and real-world tasks. The audit read the paper and the authors' code (found by search, not linked) but ran nothing: L2 reproduce and L3 test were not run, so no claim was tested. The code matches the described setup in most places, but its tie rule for "within 1 standard error" is looser than the paper's wording, the PE-GP-UCB baseline's exploration setting is untuned and differs from the paper's theorem, and the only public commit postdates every paper version.

## 2. Claims
### C1: Sublinear Bayesian regret bound for HP-GP-TS in terms of the hyperprior-weighted MIG
- **Claim:** "Our analysis of HP-GP-TS addresses the issues in the previous work and yields a regret bound of order $\O(\sqrt{T \bar{\gamma}_T(P_1) \log T})$ where $\bar{\gamma}_T(P_1)$ is a sum of maximum information gains with cardinality equal to the horizon $T$ times the hyperprior probability $P_1(\cdot)$ s.t. $\bar{\gamma}_T(P_1) < |P| \hat{\gamma}_T$ generally holds." (Sec. 1; formal statement Theorem 4.4, key step Lemma 4.3; section numbers *inferred* from the LaTeX source, `L0_read.md`)
- **Compared against:** the EGP-TS bound (Lu et al. 2023), which the paper calls invalid (Table 1, Sec. 4.3), and PE-GP-UCB/PE-GP-TS's $\sqrt{|P|\hat\gamma_T}$ (Table 1).
- **Concerns:**
  - Constant inconsistencies (open): $\xi_t(p) = \sigma\sqrt{12 N_{t-1}(p)\log T}$ in Sec. 4.2 vs $\sqrt{14\ldots}$ in App. B.2; $\sqrt{\eta}$ vs $\sqrt{\eta_T}$; for PE-GP-TS, $3\delta$ in Theorem 4.2 vs $6\delta$ in Lemmas B.1/B.2 (`L0_read.md`). The code cannot settle a proof question; HP-GP-TS's logged $\beta_t$ matches Theorem 4.4 (`HyperPrior.py:115`; `L1_code.md`).
  - The last term of the bound is "$\O(|P|\sqrt{T})$" (Sec. 4.2), linear in $|P|$ (`L0_read.md`).
  - Fig. 3 left computes $\bar\gamma$ from a greedy information gain divided by $(1-1/e)$, an upper bound on the MIG (`plot/information_gain.py:103-150`; `L1_code.md`): matches the paper.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Proof (App. B.2) | Theorem 4.4 | not run | `L0_read.md` |
- **Verdict:** not tested, no strength (no L3 test; a proof check was suggested but not done).
- **Where it holds:** not tested

### C2: TS-based methods have lower regret than PE-GP-UCB across all experiments
- **Claim:** "Across the experiments, the Thompson sampling based methods outperform PE-GP-UCB." (Sec. 1); Table 2 total regret: PE-GP-UCB 121.6 / 114.2 / 389.0 / 173.0 / 2159.2 / 506.2 vs PE-GP-TS 62.0 / 61.8 / 177.1 / 106.5 / 1214.2 / 200.9 and HP-GP-TS 39.2 / 31.4 / 88.3 / 54.1 / 1327.8 / 167.7 (Kernel / Lengthscale / Subspace / Intel / PeMS / PNW) (`L0_read.md`)
- **Compared against:** PE-GP-UCB (Ziomek et al. 2025), δ = 0.05 for all methods including oracles (App. E.1); 500 seeds, $T=500$, same seed for all algorithms.
- **Concerns:**
  - `unequal_tuning` (open, narrowed): PE-GP-UCB and PE-GP-TS share δ = 0.05 and the same untuned $\beta_t$ (`PriorEliminationGP.py:46-50`); $\sqrt{\beta_t}\approx4.6$ at $t=1$ and $\approx6.8$ at $t=500$ (*computed from the formula, not measured*). The paper's oracle argument covers Kernel and Subspace only; for Lengthscale, Oracle GP-UCB 48.3 < PE-GP-TS 61.8 (Table 2) (`L0_read.md`, `L1_code.md`).
  - `weak_baseline` (confirmed): PE-GP-UCB is the authors' own implementation (`PriorEliminationGP.py:158-175`); whether its $\beta$ matches Ziomek et al.'s is open (`L1_code.md`).
  - `paper_code_mismatch` (confirmed): code uses $\sqrt{\beta_t}=\sqrt{2\log(|\mathcal X|\pi^2t^2/3\delta)}$, without Theorem 4.2's $|P|$ and factor 2 (`PriorEliminationGP.py:46-50`); minor PNW preprocessing and test-sampling differences (`pnwrain.py:95-97`, `DataPriorGPBandit.py:95-102`) (`L1_code.md`).
  - `code_version` (confirmed): one squashed commit dated 2026-11-06, after all arXiv versions; the lock file pins packages released after v1–v3 (`uv.lock:88-90`); no paper-era commit (`L1_code.md`).
  - `weak_statistics` (minor): margins are large relative to s.e. except PeMS (`L0_read.md`).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Table 2, six settings | as quoted above | not run | `L0_read.md` |
- **Verdict:** not tested, no strength (L2/L3 not run).
- **Where it holds:** not tested

### C3: HP-GP-TS has the lowest regret or is within 1 s.e. of the best, in every experiment
- **Claim:** "We observe that HP-GP-TS either has the lowest regret or is within 1 standard error of the algorithm with the lowest regret across all the experiments." (App. F, Table 2); "With the extended time horizon, HP-GP-TS achieves the lowest regret across all synthetic experiments. Although, EEI is still within 1 standard error on the lengthscale experiment." (App. F, Table 3) (`L0_read.md`)
- **Compared against:** MAP GP-TS, PE-GP-TS, PE-GP-UCB, SCoreBO ($M=16$, $N=12$), EEI, oracle GP-TS/GP-UCB (Sec. 5, App. E.1).
- **Concerns:**
  - `weak_statistics` (confirmed, stronger than L0 said): the code bolds a method if its ±1 s.e. interval overlaps the best method's (`plot/utils.py:159-190`), i.e. gap ≤ se(method)+se(best). Two ties pass only under that rule (arithmetic on paper numbers): PeMS, HP-GP-TS 1327.8 ± 107.9 vs PE-GP-TS 1214.2 ± 81.5, gap 113.6 > both s.e. but ≤ 189.4; Lengthscale at $T=1500$, EEI 45.7 ± 5.0 vs HP-GP-TS 39.7 ± 1.2, gap 6.0 > both but ≤ 6.2. No paired test, though the design is paired (`L1_code.md`). L0 first wrote that the PeMS gap was within HP-GP-TS's own s.e.; L1 corrected this (113.6 > 107.9), noted in both files.
  - `selective_reporting`: Intel outlier seed removal cleared (disclosed, applies to all methods, `plot/utils.py:22-27`); $T=1500$ seed count still unstated (`L1_code.md`).
  - `weak_baseline` / `unequal_tuning` (SCoreBO, minor): a third, unstated library change, Hellinger distance with `clamp_min(0.0)` (`ScoreBO.py:36-79`); does not decide the claim (`L1_code.md`).
  - `code_version` (confirmed), as C2.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | PeMS (Table 2) | HP-GP-TS 1327.8 ± 107.9 vs PE-GP-TS 1214.2 ± 81.5 | not run | `L0_read.md` |
  | Intel (Table 2) | HP-GP-TS 54.1 ± 3.0 vs EEI 51.6 ± 4.8 | not run | `L0_read.md` |
  | Kernel (Table 2) | HP-GP-TS 39.2 ± 1.4 vs EEI 39.0 ± 2.6 | not run | `L0_read.md` |
  | Lengthscale $T=1500$ (Table 3) | HP-GP-TS 39.7 ± 1.2 vs EEI 45.7 ± 5.0 | not run | `L0_read.md` |
- **Verdict:** not tested, no strength (L2/L3 not run).
- **Where it holds:** not tested

### C4: HP-GP-TS regret does not increase with the number of priors |P|
- **Claim:** "Additionally, we find that the regret of HP-GP-TS does not increase with $|P|$ in our scaling experiments." (Sec. 1); Table 4: 31.4 / 31.7 / 30.8 / 30.7 / 31.0 for $|P|=8..128$; Table 5: 88.3 ± 0.9 / 88.8 ± 0.9 / 89.5 ± 0.9 / 90.8 ± 0.9 for $|P|=5,8,12,16$ (`L0_read.md`)
- **Compared against:** PE-GP-TS, PE-GP-UCB, MAP GP-TS, EEI, SCoreBO, oracles (Tables 4, 5).
- **Concerns:**
  - `weak_statistics` (open): subspace regret rises monotonically 88.3 → 90.8 (≈2.8 s.e.) while Oracle GP-TS is flat-to-falling (86.0 → 84.8) (`L0_read.md`); nothing in the code changes this (`L1_code.md`).
  - `selective_reporting` (confirmed): the subspace construction ties active coordinates to $|P|$ (`create_subspace_specs.py:19,28`), so $|P|=16=d$ is the maximum; the lengthscale family adds near-duplicate priors (`create_lengthscale_specs.py:13`), and the paper says more priors there do not affect any algorithm (`L1_code.md`).
  - The theory term is $\O(|P|\sqrt{T})$, so the claim is empirical only (`L0_read.md`).
  - `code_version` (confirmed); `subspace.sh:44` writes to a `-dummy-` path the plot scripts never read (`L1_code.md`).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Subspace, $\lvert P\rvert=5..16$ (Table 5) | 88.3 → 90.8, s.e. 0.9 | not run | `L0_read.md` |
  | Lengthscale, $\lvert P\rvert=8..128$ (Table 4) | 31.4 / 31.7 / 30.8 / 30.7 / 31.0 | not run | `L0_read.md` |
- **Verdict:** not tested, no strength (L2/L3 not run).
- **Where it holds:** not tested

### C5: HP-GP-TS selects the true prior much more often than the elimination methods
- **Claim:** "The overall ``accuracy" of the selected priors ... for the elimination-based methods is around $17\%$ in the kernel experiment compared to $62.9\%$ and $63.2\%$ for MAP and HP-GP-TS respectively." (Sec. 5, Fig. 4); "In the subspace experiment, HP- and MAP GP-TS have an accuracy of around 96\% whereas PE-GP-TS and -UCB have accuracies 30\% and 36\% respectively." (App. F, Fig. 11) (`L0_read.md`)
- **Compared against:** PE-GP-TS, PE-GP-UCB, MAP GP-TS (confusion matrices, Figs. 4, 11).
- **Concerns:**
  - `weak_statistics` (open): HP-GP-TS vs MAP GP-TS differs by 0.3 points with no interval; accuracy is pooled over seeds and steps (`confusion_matrices.py:22-33,75`), which equals the per-seed mean since every run has $T$ rows (`L1_code.md`).
  - `selective_reporting`: accuracy numbers given for kernel and subspace only; lengthscale only as a confusion matrix (Fig. 11b) (`L0_read.md`).
  - `code_version` (confirmed), as C2.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Kernel accuracy (Fig. 4) | HP 63.2%, MAP 62.9%, elimination ~17% | not run | `L0_read.md` |
  | Subspace accuracy (Fig. 11) | HP/MAP ~96%, PE-GP-TS 30%, PE-GP-UCB 36% | not run | `L0_read.md` |
- **Verdict:** not tested, no strength (L2/L3 not run).
- **Where it holds:** not tested

## 3. Paper vs code
Differences that matter, from `L1_code.md` (all other settings checked there match):

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C2 | $\beta_t$ for PE-GP-UCB/-TS | not stated for experiments; Theorem 4.2: $\beta_t=2\log(2\lvert\mathcal X\rvert\lvert P\rvert\pi^2t^2/3\delta)$ | $\sqrt{\beta_t}=\sqrt{2\log(\lvert\mathcal X\rvert\pi^2t^2/3\delta)}$, no $\lvert P\rvert$, no factor 2 (`PriorEliminationGP.py:46-50`), used for UCB (`:171`) and elimination (`:107-109,117-119`) | **no** vs Theorem 4.2 |
| C2 | PE-GP-UCB implementation | Ziomek et al. 2025; implementation not stated | authors' own `PriorEliminationGPUCB` (`PriorEliminationGP.py:158-175`) | own implementation |
| C3 | "within 1 s.e." / bold rule | "within 1 standard error of the algorithm with the lowest regret" | bold if $[m\pm\mathrm{se}]$ intervals overlap (`plot/utils.py:159-190`), i.e. gap ≤ se(method)+se(best) | **no**: looser than the text |
| C3 | SCoreBO | two library changes (App. E.1) | also a third, unstated: Hellinger distance with `clamp_min(0.0)` (`ScoreBO.py:36-79`) | partly |
| C2–C3 | PNW split | 167 regions, train < 1980, log transform, monthly buckets | also drops days where all regions have the same value (`pnwrain.py:95-97`) | partly |
| C2–C3 | Test instance | measurement drawn uniformly at random | uniform over bucket files, then row (`DataPriorGPBandit.py:95-102`) | minor mismatch |
| C2 | Kernel formulas | App. D RBF / periodic constants | GPyTorch kernels with other constants (`BaseGPModels.py:107-114`; *inferred*) | description differs |
| C4 | Subspace output path | — | `subspace.sh:44` writes `-dummy-$num_priors`; plots read `-<P>` (`plot/scaling.py:133`) | script edited after the runs |
| C2–C5 | Code version | experiments for v1–v4 (2025-02-03 to 2026-06-08) | one squashed commit 2026-11-06; lock file packages postdate v1–v3 (`uv.lock:88-90,542-544`); no paper-era commit | cannot be checked |

## 4. Reproduction
Not run.

## 5. Not tested
All five claims. L2 (reproduce) and L3 (test) were not run, so no number from the paper was checked against a run.
- C1 is a proof claim; L1 suggested checking the proof separately, which was not done.
- C2–C5 need the authors' experiments re-run. L1 estimates ~42 GPU-h per setting at 500 seeds and 250 GPU-h for Table 2 (from the paper's ~5 GPU-min per seed); the saved compute is local with no GPU (`compute.txt`). PeMS needs a Caltrans PeMS account and ~11 GB of data. L1 suggested a feasible local scope (Kernel, Lengthscale $\lvert P\rvert=8$, Subspace $\lvert P\rvert=5$, PNW, without SCoreBO) and three L3 tests: a paired per-seed comparison for C3, PE-GP-UCB with scaled-down $\beta$ for C2, and a pre-registered slope rule for C4 (`L1_code.md`).

## 6. How to rerun
- Audit: `./audit.sh 2502.01226 --level L2`
- Test: no L3 test
- Environment: none (no `work/` project was created; L1 lists the locked versions: Python 3.11, torch 2.12.0, gpytorch 1.15.2, botorch 0.18.1, `uv.lock`)

## 7. Provenance
- Paper: LaTeX source `paper/src/main.tex` and `paper/paper.pdf`, fetched 2026-12-15T18:27Z from arXiv 2502.01226 (`paper/SOURCE.txt`); current version per L1 is v4, 2026-06-08
- Code: https://github.com/MachineLearning-DecisionMaking/Adaptive-Prior-Selection-GP-Bandits at `cea169f1dc19b1ba4a06bfd736d5543a3506c606`
- Logs: `papers/2502.01226/logs/`
