# Audit report: Adaptive Prior Selection in Gaussian Process Bandits with Thompson Sampling

**Paper:** Jack Sandberg, Morteza Haghir Chehreghani, arXiv preprint (v1 2025-02-03; current v4 2026-06-08, `L1_code.md`), arXiv 2502.01226 · **Code:** https://github.com/MachineLearning-DecisionMaking/Adaptive-Prior-Selection-GP-Bandits at `cea169f1dc19b1ba4a06bfd736d5543a3506c606` (found by search, not linked from the paper) · **Audited:** 2026-12-15 to 2026-12-16 (UTC)
**Deepest level reached:** L3 test

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: Sublinear Bayesian regret bound for HP-GP-TS | not tested | Constants differ between main text and appendix ($\sqrt{12\ldots}$ vs $\sqrt{14\ldots}$ in $\xi_t(p)$; $\eta$ vs $\eta_T$; $3\delta$ vs $6\delta$); the bound has an $\O(\|P\|\sqrt{T})$ term (`L0_read.md`). Proof question, open. | L1 |
| C2: TS methods beat PE-GP-UCB in every experiment | not tested | PE-GP-UCB is the authors' own implementation with an untuned theory-style $\beta_t$ that differs from Theorem 4.2 (`PriorEliminationGP.py:46-50`); the paper's "even if tuned" argument covers only Kernel and Subspace; code released after all paper versions (`code_version`). | L1 |
| C3: HP-GP-TS lowest or within 1 s.e. of the best everywhere | not tested | The code's tie rule is "±1 s.e. intervals overlap" (`plot/utils.py:159-190`), looser than the text; PeMS and the T=1500 lengthscale tie pass only under it; no paired test; an unstated third change to SCoreBO (`ScoreBO.py:36-79`); T=1500 seed count unstated; `code_version`. | L1 |
| C4: HP-GP-TS regret does not increase with \|P\| | **inconclusive** (—; pinned code, no paper-era commit available; subspace \|P\|=5 vs 16 only; lengthscale family and \|P\|=8,12 not tested by L3), on the CUDA path of one Lor 8x H100 node, 300 seeds. *Brief's "cannot show":* a rise smaller than about 2 s.e. (≈ 2.5 points at N = 500; this run's s.e. is 1.89); anything beyond \|P\|=16, the lengthscale family or T = 1500; the paper's per-seed values. | Table 5 rises 88.3 → 90.8, read by the paper as no increase (`weak_statistics`); lengthscale family has near-duplicate priors and the subspace design stops at \|P\|=16 (`selective_reporting`); `code_version`. | L3 |
| C5: HP-GP-TS picks the true prior more often | not tested | HP-GP-TS vs MAP GP-TS accuracy 63.2% vs 62.9% with no interval (`weak_statistics`); accuracy given for kernel and subspace only; `code_version`. | L1 |

The paper proposes HP-GP-TS, a Thompson-sampling method that picks among several candidate Gaussian-process priors
while it optimises, proves a regret bound for it, and reports that it matches or beats other methods and that its
regret does not grow with the number of candidate priors |P|. The audit found the authors' code (released after every
paper version, with no earlier history), reproduced the |P|-scaling numbers of Table 5 within noise on 59 seeds (L2
was stopped early), and tested only the "does not increase with |P|" claim (C4): with 300 new seeds the result is
**inconclusive**, since the data neither show an increase nor rule out one as large as the paper's own +2.5. The
other four claims were not tested; their concerns are warning signs only. How the run was approved: L2/L3 ran
unattended; the brief was approved by the user on 2026-12-15T19:39:45Z; the L3 rule was drafted before L2 ran and was
approved automatically on 2026-12-15T23:56:28Z after a reviewer agent and a data-checker agent raised points and the
author settled them, not by a person. No point was ruled over the author's objection; two advisory points on the
retry wording (D2.1, D2.2) stayed open, and no run was retried or resumed (`L3_test.md`).

## 2. Claims
### C1: Sublinear Bayesian regret bound for HP-GP-TS
- **Claim:** "Our analysis of HP-GP-TS addresses the issues in the previous work and yields a regret bound of order
  $\O(\sqrt{T \bar{\gamma}_T(P_1) \log T})$ where $\bar{\gamma}_T(P_1)$ is a sum of maximum information gains with
  cardinality equal to the horizon $T$ times the hyperprior probability $P_1(\cdot)$ s.t.
  $\bar{\gamma}_T(P_1) < |P| \hat{\gamma}_T$ generally holds." (Sec. 1; formal statement Theorem 4.4, Lemma 4.3)
- **Compared against:** the EGP-TS bound of Lu et al. 2023, which the paper calls invalid (Table 1, Sec. 4.3), and
  PE-GP-UCB/PE-GP-TS's $\sqrt{|P|\hat\gamma_T}$ (Table 1).
- **Concerns:**
  - Constant mismatches, open: $\xi_t(p) = \sigma \sqrt{12 N_{t-1}(p) \log(T)}$ (Sec. 4.2) vs $\sqrt{14\ldots}$
    (App. B.2); $\sqrt{\eta}$ vs $\sqrt{\eta_T}$; $3\delta$ vs $6\delta$ in Theorem 4.2 vs Lemmas B.1/B.2 (`L0_read.md`).
    The code cannot settle a proof question; HP-GP-TS's logged $\beta_t$ matches Theorem 4.4 (`HyperPrior.py:115`).
  - The bound's last term is "$\O(|P| \sqrt{T}$)" (Sec. 4.2), linear in |P|.
  - Fig. 3's $\bar\gamma_T$ is computed from a greedy upper bound on the MIG (`plot/information_gain.py:103-150`),
    consistent with the text.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | — | Theorem 4.4 | not run (proof claim) | — |
- **Verdict:** not tested. No strength: no proof check was done.
- **Where it holds:** not tested

### C2: TS-based methods have lower regret than PE-GP-UCB across all experiments
- **Claim:** "Across the experiments, the Thompson sampling based methods outperform PE-GP-UCB." (Sec. 1); Table 2:
  PE-GP-UCB 121.6 / 114.2 / 389.0 / 173.0 / 2159.2 / 506.2 vs PE-GP-TS 62.0 / 61.8 / 177.1 / 106.5 / 1214.2 / 200.9 and
  HP-GP-TS 39.2 / 31.4 / 88.3 / 54.1 / 1327.8 / 167.7 (Kernel / Lengthscale / Subspace / Intel / PeMS / PNW).
- **Compared against:** PE-GP-UCB (Ziomek et al. 2025), $\delta = 0.05$ "across all experiments, including the oracle
  methods" (App. E.1).
- **Concerns:**
  - `unequal_tuning`: open, narrowed. PE-GP-UCB and PE-GP-TS share δ = 0.05 and the same untuned $\beta_t$
    (`PriorEliminationGP.py:46-50`); $\sqrt{\beta_t}$ ≈ 4.6 → 6.8 (*computed from the formula*). The paper's "even if
    PE-GP-UCB was optimized" argument holds for Kernel and Subspace only; for Lengthscale, Oracle GP-UCB 48.3 < PE-GP-TS
    61.8 (Table 2).
  - `weak_baseline`: confirmed. PE-GP-UCB is the authors' own class (`PriorEliminationGP.py:158-175`); no reference
    implementation cited.
  - `paper_code_mismatch`: confirmed. Code $\beta_t$ has no |P| and no factor 2, unlike Theorem 4.2
    (`PriorEliminationGP.py:46-50`).
  - `code_version`: confirmed. One squashed commit dated after every arXiv version (`L1_code.md`).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | — | Table 2 | not run | — |
- **Verdict:** not tested. No strength.
- **Where it holds:** not tested

### C3: HP-GP-TS has the lowest regret or is within 1 s.e. of the best, in every experiment
- **Claim:** "We observe that HP-GP-TS either has the lowest regret or is within 1 standard error of the algorithm with
  the lowest regret across all the experiments." (App. F, Table 2); "Although, EEI is still within 1 standard error on
  the lengthscale experiment." (App. F, Table 3)
- **Compared against:** MAP GP-TS, PE-GP-TS, PE-GP-UCB, SCoreBO ($M = 16$, $N = 12$), EEI, oracle GP-TS/GP-UCB
  (Sec. 5, App. E.1).
- **Concerns:**
  - `weak_statistics`: confirmed. The code bolds a method if its ±1 s.e. interval overlaps the best one's
    (`plot/utils.py:159-190`), i.e. gap ≤ se(method) + se(best). PeMS: HP-GP-TS 1327.8 ± 107.9 vs PE-GP-TS 1214.2 ± 81.5,
    gap 113.6 > both s.e.s but ≤ 189.4. T=1500 Lengthscale: EEI 45.7 ± 5.0 vs HP-GP-TS 39.7 ± 1.2, gap 6.0 > 5.0 but
    ≤ 6.2. No paired test, although the design is paired by seed. (L0 first said the PeMS gap was within HP-GP-TS's own
    s.e.; L1 corrected this, and `L0_read.md` carries a dated note.)
  - `selective_reporting`: cleared for the removed Intel seed (disclosed, applied to all methods,
    `plot/utils.py:22-27`); open for the unstated T=1500 seed count.
  - `weak_baseline` / `unequal_tuning` (SCoreBO): confirmed, minor. A third, unstated library change replaces the
    Hellinger distance (`ScoreBO.py:36-79`); SCoreBO does not decide the claim.
  - `code_version`: confirmed (as C2).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | — | Tables 2, 3 | not run | — |
- **Verdict:** not tested. No strength.
- **Where it holds:** not tested

### C4: HP-GP-TS regret does not increase with the number of priors |P|
- **Claim:** "Additionally, we find that the regret of HP-GP-TS does not increase with $|P|$ in our scaling
  experiments." (Sec. 1, `main.tex:325`); "the regret of HP-GP-TS does not empirically increase with $|P|$" (Sec. 1,
  `main.tex:334`); Table 5 HP-GP-TS "88.3 ± 0.9 & 88.8 ± 0.9 & 89.5 ± 0.9 & 90.8 ± 0.9" for |P| = 5, 8, 12, 16
  (`main.tex:1469`).
- **Compared against:** HP-GP-TS against itself at smaller |P|; Oracle GP-TS "86.0 & 84.1 & 84.6 & 84.8"
  (`main.tex:1472`) as the constant-difficulty reference.
- **Concerns:**
  - `weak_statistics`: open. Table 5 rises monotonically by +2.5 (about 2 unpaired s.e.s), while the oracle falls; the
    paper reads this rise as no increase. L3 could not resolve it either (below).
  - `selective_reporting`: confirmed. The lengthscale family adds near-duplicate priors
    (`create_lengthscale_specs.py:13`), and the subspace design cannot go past |P| = 16
    (`create_subspace_specs.py:19,28`).
  - `code_version`: confirmed. Tested on the pinned `cea169f`; no paper-era commit exists.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | L3: Δ = mean_s [R_HP(16,s) − R_HP(5,s)], paired, 300 seeds | +2.5 (unpaired) | +1.360 ± 1.893 | `results/20261216T003742Z_full/VERDICT.txt` |
  | L3: 95% t interval for Δ | — | [−2.366, +5.086] | same |
  | L3: 95% bootstrap interval for Δ | — | [−2.373, +5.020] | same |
  | L3: margin m for "holds" | 2.5 | 2.523 | same |
  | L3: HP-GP-TS, \|P\| = 5 / 16 | 88.3 ± 0.9 / 90.8 ± 0.9 | 89.103 ± 1.316 / 90.463 ± 1.467 | `results/20261216T003742Z_full/summary.json` |
  | L3: Oracle GP-TS, \|P\| = 5 / 16 | 86.0 ± 1.0 / 84.8 ± 1.0 | 83.296 ± 1.124 / 80.616 ± 1.137 | same |
  | L3: HP − Oracle gap change 16 − 5 (not judged) | +3.7 | +4.040 ± 1.866, 95% [+0.368, +7.711] | `VERDICT.txt` |
  | L3: HP-GP-TS accuracy, \|P\| = 5 / 16 (not judged) | "around 96%" at \|P\| = 5 | 0.958 / 0.964 | `VERDICT.txt` |
  | L2: HP-GP-TS, \|P\| = 5 / 8 / 12 / 16, 59 seeds, Mac CPU | 88.3 / 88.8 / 89.5 / 90.8 | 87.91 / 93.65 / 91.96 / 92.40 (s.e. 2.3–4.3) | `results/l2_partial_20261215T205204Z/summary.json` |
- **Verdict:** **inconclusive** (—; pinned code, no paper-era commit available; subspace |P|=5 vs 16 only; lengthscale
  family and |P|=8,12 not tested by L3), on the CUDA path of one Lor 8x H100 node, 300 seeds. Decided by rule branch 6:
  the 95% interval contains 0 and reaches past m. Strength: none ("—"); N_eff = 300 is below the brief's 500, under
  which any verdict would be weak. *Brief's "cannot show":* "a rise smaller than about 2 s.e. (≈ 1.8 points at N =
  1000, ≈ 2.5 at N = 500); anything beyond |P|=16, or for the lengthscale family, or at T = 1500; the paper's GPU
  per-seed values; whether the 0.9 s.e.s in Table 5 came from exactly 500 seeds". This run reached N = 300, so its s.e.
  of Δ is 1.89 and even a rise twice the paper's could not be separated from zero (`L3_test.md`).
- **Where it holds:** not shown to hold in any setting. In the one setting tested (subspace, |P| = 5 vs 16, T = 500,
  300 seeds, CUDA path) the data do not contradict it, but are equally consistent with an increase of up to about
  5 points. Reported only: the HP − Oracle gap widened by +4.0 (95% [+0.4, +7.7]) (`VERDICT.txt`).

### C5: HP-GP-TS selects the true prior much more often than the elimination methods
- **Claim:** "Finally, we analyze the priors selected by the algorithms and observe that HP-GP-TS selects the correct
  prior more often than the other algorithms." (Sec. 1); kernel accuracy "around $17\%$ … compared to $62.9\%$ and
  $63.2\%$ for MAP and HP-GP-TS respectively" (Sec. 5, Fig. 4); subspace "around 96%" vs 30% and 36% (App. F, Fig. 11).
- **Compared against:** PE-GP-TS, PE-GP-UCB, MAP GP-TS (confusion matrices, Figs. 4, 11).
- **Concerns:**
  - `weak_statistics`: open. HP-GP-TS vs MAP GP-TS differ by 0.3 points with no interval; accuracy is pooled with no
    interval in the code (`confusion_matrices.py:75`).
  - `selective_reporting`: open. Accuracy numbers given for kernel and subspace only.
  - `code_version`: confirmed (as C2).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | HP-GP-TS alone, subspace \|P\| = 5 (observation, no comparison) | "around 96%" | 0.964 (L2, 59 seeds); 0.958 (L3, 300 seeds) | `L2_reproduce.md`; `results/20261216T003742Z_full/VERDICT.txt` |
- **Verdict:** not tested. No strength: the comparison methods were not run.
- **Where it holds:** not tested

## 3. Paper vs code
Differences that matter, from `L1_code.md` (all at `cea169f`):

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C2–C5 | Code version | experiments behind v1–v4 | one squashed commit dated 2026-11-06, after every arXiv version; lock file postdates v1–v3 (`uv.lock:88-90`); refactor check without reference logs (`tests/golden_logs.sh:2`) | **no paper-era commit** |
| C2 | $\beta_t$ for PE-GP-UCB/-TS | not stated for experiments; Theorem 4.2: $\beta_t=2\log(2\|\mathcal X\|\|P\|\pi^2t^2/3\delta)$ | $\sqrt{\beta_t}=\sqrt{2\log(\|\mathcal X\|\pi^2t^2/3\delta)}$, no $\|P\|$ and no factor 2 (`PriorEliminationGP.py:46-50`) | **no** vs Theorem 4.2 |
| C2 | PE-GP-UCB implementation | Ziomek et al. 2025; implementation not stated | authors' own `PriorEliminationGPUCB` (`PriorEliminationGP.py:158-175`) | own implementation |
| C3 | "within 1 s.e." | "within 1 standard error of the algorithm with the lowest regret" | bold if ±1 s.e. intervals overlap (`plot/utils.py:159-190`) | **no**: looser |
| C3 | SCoreBO | two library changes (App. E.1) | a third, unstated: Hellinger distance with `clamp_min(0.0)` (`ScoreBO.py:36-79`) | partly |
| C2–C3 | PNW split | train < 1980, log transform, monthly buckets | also drops days on which all regions have the same value (`pnwrain.py:95-97`) | partly |
| C2–C3 | Test instance | measurement drawn uniformly at random | uniform over buckets, then rows (`DataPriorGPBandit.py:95-102`) | minor mismatch |
| C2 | Kernel formulas | App. D forms | GPyTorch `RBFKernel`/`PeriodicKernel` with other constants (`BaseGPModels.py:107-114`; *inferred*) | description differs, *inferred* |
| C4 | Subspace output path | — | `subspace.sh:44` writes to `-dummy-$num_priors`, which the plot scripts never read (`plot/scaling.py:133`) | script edited after the runs |

## 4. Reproduction
**Partial:** L2 was stopped at a Claude usage limit with 59 of the planned 190 seeds analysed (`L2_reproduce.md`).
Apple M1 Pro CPU, pinned `cea169f`, authors' locked environment, HP-GP-TS and Oracle GP-TS only.

| Claim | Setting | Paper | Ours (mean ± s.e., n=59) | Source file | Match? |
|---|---|---|---|---|---|
| C4 | HP-GP-TS, \|P\|=5 | 88.3 ± 0.9 | 87.91 ± 2.33 | `results/l2_partial_20261215T205204Z/summary.json` | yes (z=−0.15) |
| C4 | HP-GP-TS, \|P\|=8 | 88.8 ± 0.9 | 93.65 ± 4.26 | same | yes (z=+1.11) |
| C4 | HP-GP-TS, \|P\|=12 | 89.5 ± 0.9 | 91.96 ± 2.51 | same | yes (z=+0.92) |
| C4 | HP-GP-TS, \|P\|=16 | 90.8 ± 0.9 | 92.40 ± 2.82 | same | yes (z=+0.54) |
| C4 | Oracle GP-TS, \|P\|=5 | 86.0 ± 1.0 | 85.45 ± 2.81 | same | yes (z=−0.19) |
| C4 | Oracle GP-TS, \|P\|=8 | 84.1 ± 0.9 | 85.01 ± 3.29 | same | yes (z=+0.27) |
| C4 | Oracle GP-TS, \|P\|=12 | 84.6 ± 1.0 | 88.05 ± 3.08 | same | yes (z=+1.07) |
| C4 | Oracle GP-TS, \|P\|=16 | 84.8 ± 1.0 | 83.84 ± 2.14 | same | yes (z=−0.41) |

"Match" means within 2 combined s.e.; at 59 seeds this is a **weak** match that cannot resolve Table 5's 2.5-point rise.
The parser agrees with the authors' aggregation to within 1e-13. The data check found no L2 statement wrong
(`data_check.md`). L3 did not change any L2 conclusion. Its Oracle GP-TS means (83.3, 80.6) are 1.8 and 2.8 combined
s.e. below Table 5, on another device path; this is reported and not judged (`L3_test.md`).

## 5. Not tested
- **C1:** a proof claim; nothing to run. The open constant questions in App. B.2 need a separate proof check.
- **C2, C3, C5:** not selected in the brief (the batch is about C4, with a $30 cap). C2 needs Table 2 runs and a
  reduced-β PE-GP-UCB test. C3 needs every Table 2 column, including PeMS (needs a Caltrans account) and SCoreBO. C5
  needs MAP GP-TS, PE-GP-TS and PE-GP-UCB runs.
- **C4, parts:** the lengthscale family (Table 4); |P| = 8 and 12 in L3 (L2 only, 59 seeds); anything beyond |P| = 16
  (the design stops there); T = 1500; the PE methods' √|P| growth and MAP GP-TS; the paper's per-seed values
  (device-dependent, `README.md:53`). L3 reached 300 seeds, not the brief's target of 1000, because the Lor instance
  waited 19 minutes in a queue within its 1.5 h lifetime (`L3_test.md`).

## 6. How to rerun
- Audit: `./audit.sh 2502.01226 --level <level>`
- Test: `bash papers/2502.01226/work/run_l3.sh quick` (needs a running Lor instance:
  `INSTANCE=<gpu-instance-id> bash papers/2502.01226/work/run_l3.sh quick`, then `… run_l3.sh full 300 32 cuda` to
  repeat this wave). Re-apply the rule to the saved files with no compute:
  `bash papers/2502.01226/work/run_l3.sh analyze full papers/2502.01226/results/20261216T003742Z_full`.
- Environment: the authors' uv lock in `papers/2502.01226/work/code_cea169f/` (`uv.lock` sha256 dfa7a0d6…ade50, same
  as `code/uv.lock`); Python 3.11.18, torch 2.12.0, gpytorch 1.15.2, botorch 0.18.1. L2: Apple M1 Pro, CPU only. L3:
  one preemptible Lor 8x H100 80GB node (asia-south-1), CUDA path, $12.94 (`L3_test.md`).

## 7. Provenance
- Paper: LaTeX source `paper/src/main.tex`, current arXiv version (v4 per `L1_code.md`), fetched
  2026-12-15T18:27Z (`paper/SOURCE.txt`)
- Code: https://github.com/MachineLearning-DecisionMaking/Adaptive-Prior-Selection-GP-Bandits, commit
  `cea169f1dc19b1ba4a06bfd736d5543a3506c606`
- Logs: `papers/2502.01226/logs/`
