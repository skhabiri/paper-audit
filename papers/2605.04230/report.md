# Audit report: Layerwise LQR for Geometry-Aware Optimization of Deep Networks

**Paper:** Simon Dufort-Labbé, Pierre-Luc Bacon, Razvan Pascanu, Simon Lacoste-Julien, Aristide Baratin, NeurIPS 2026 Main Track camera-ready (arXiv v1 2026-05-05, v2 2026-11-25), arXiv 2605.04230 · **Code:** https://github.com/SimonDufLab/LLQR at d2c62b344ff067fc0e4f6d10f389d1d7e0f6e246 · **Audited:** 2026-12-15
**Deepest level reached:** L3 test

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: ResNet-18 / CIFAR-100: SGDM+LLQR (E-KFAC, NGD) beats SGDM, 79.96 ± 0.10 vs 78.97 ± 0.22 | **holds** (moderate) on held-out train[45000:], final eval (pinned = paper-era code, held-out copy); size vs +0.99: consistent; 'small' and 'consistent' are not tested; the overhead part is not tested. "Moderate" misses "weak" by 0.002 pp (L3_test.md). Brief's "cannot show": "a held-out gap precisely: ... it can separate "about 1 pp" from "about 0", not 1.0 from 0.6; results at 50k train size" | `data_leakage`: confirmed in code, but the gain survives on held-out data (L3); `paper_code_mismatch` confirmed (docs/presets do not launch the paper config); `unequal_tuning` open (no SGDM sweep); `unstated_cost` (×1.32 at equal epochs, not tested); `weak_statistics` (seeds vary init only); `selective_reporting` (best of 6 variants) | L3 |
| C2: ResNet-50 / ImageNet: LLQR 78.05 ± 0.05 vs SGDM 77.42 ± 0.12 at ≈1.03× time | not tested | `paper_code_mismatch` (same preset gap as C1); `data_leakage` (weak: val split only); `selective_reporting` (one variant below baseline; Table 4 90-epoch gap only 0.21 pp); `weak_statistics`; `hardware_dependence` | L1 |
| C3: IWSLT14 De-En: AdamW+LLQR BLEU 34.24 ± 0.12 → 34.51 ± 0.05 | not tested | `paper_code_mismatch` (refit 1000 in preset vs 250 in paper); `data_leakage` (code computes valid BLEU only, keeps the best-valid checkpoint; Table 3's split open); `unequal_tuning` (EMA tuned for LLQR only); `weak_statistics` (unseeded shuffle) | L1 |
| C4: GPT-3 Small / WikiText-103: LLQR lowers best val. perplexity with AdamW and Muon | not tested | `code_elsewhere` confirmed: no Muon, no BF16, no matching preset in the repo; `data_leakage` / `selective_reporting` stated by the paper (LLQR settings chosen on val PPL, best-checkpoint reporting) | L1 |
| C5: LLQR accelerates grokking on five algorithmic tasks | not tested | `weak_baseline` confirmed (AdamW weight decay 0, `grokking.yaml:15`); `paper_code_mismatch` (LLQR settings, per-task EMA, not released); `unequal_tuning`; `weak_statistics` | L1 |

The paper claims that LLQR, a learned layerwise preconditioner added on top of a standard optimizer, gives small but
consistent accuracy gains at modest extra cost. On CIFAR-100 the audit reproduced a smaller gain than the paper's with
the authors' code (+0.58 ± 0.21 pp vs +0.99, L2). LLQR's settings had been tuned on the same test set that is reported,
so the audit then trained on 45k images and scored 5,000 images that the tuning never saw: LLQR still won in all 5
pairs (+0.79 pp, 90% interval [+0.20, +1.38], L3). That is clear evidence for the direction of the gain, but not a
precise size, and it covers one cell of Table 1 only; C2-C5 were not tested. L2 and L3 ran unattended: the brief was
approved by the user on 2026-12-15T16:36:31Z, but the L3 rule was approved automatically on 2026-12-15T16:47:10Z after
the author settled it with a reviewing agent (draft round 2) and a data-checking agent, not by a person, and it was
written after the L2 results were seen, so it is not blind.

## 2. Claims
### C1: ResNet-18 / CIFAR-100: SGDM+LLQR (E-KFAC, NGD) beats SGDM, 79.96 ± 0.10 vs 78.97 ± 0.22
- **Claim:** "Overall, LLQR adds only a modest training-time overhead while yielding small but consistent
  final-performance gains (Table~\ref{tab:cifar-performance})." (Sec. 6.2, tex 858); Table 1, CIFAR-100 / SGDM /
  Top-1 Acc.: Base "$78.97{\pm}0.22$", E-KFAC NGD "$\mathbf{79.96}{\pm}0.10$", Time "$\times 1.0$" vs "$\times 1.32$"
  (Table 1, tex 812-827); gain "$+0.99\pm0.24$" (App. E, Tables 6-8)
- **Compared against:** SGDM alone, same recipe (ResNet-18, 200 epochs, BS 128, lr 0.05, momentum 0.9, wd 1e-3,
  cosine, Cutout), base-optimizer hyperparameters unchanged when LLQR is added (Sec. 6.2, App. F.2; L0)
- **Concerns:**
  - `data_leakage`: **confirmed in code, effect not found** (L1, L3). The only evaluation is on the CIFAR-100 test
    split (`lqr_optimizer/_src/utils/utils.py:971`; `run.py:841-842`), and every LLQR knob in the App. E sweeps
    (Tables 6-8) was set at the best cell. On 5,000 held-out images the gain is +0.79 pp vs +0.71 on test for the same
    models; selection effect Δ +0.08, interval [−0.63, +0.79], **not resolved** (`results/20261215T173159Z_full/VERDICT.txt`).
    The test cannot rule out a selection effect below about 0.6 pp.
  - `paper_code_mismatch`: **confirmed** (L1). `REPRODUCTION.md` plus the preset give a diagonal preconditioner, 50
    inner steps, inner LR 0.001, refit every 1000, warm-started U and wd 5e-4 (`configs/default.yaml:56, 41, 43, 37,
    66`; `resnet18-cifar100.yaml:15`), not the paper's E-KFAC / 25 / 0.005 / 500 / reset / 1e-3. All can be set by
    Hydra overrides; L2 and L3 passed them all.
  - `unequal_tuning`: **open.** No SGDM sweep exists in the repo (L1); the baseline-tuning test was left out (brief).
  - `weak_statistics`: **confirmed** (L1). "Seeds" vary only the weight init (`run.py:361`); augmentation is unseeded
    (`utils.py:749, 765, 1076-1077`); LLQR's refits draw batches from the training stream (`preconditioner.py:254-261`).
  - `unstated_cost`: **open.** Equal epochs at ×1.32 wall-clock (Table 1); no equal-time baseline. Observed ratio on
    H100: ×1.18 (L2, `results/c1/c1_summary.json`) and ×1.21 (L3, `L3_test.md` Timing), not a test.
  - `selective_reporting`: **open.** The bold cell is the best of six LLQR variants (Table 1; L0).
  - `hardware_dependence`: **open.** Paper timing on L40S (Fig. 5 caption); audit on H100.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | L2: LLQR, 50k train, test split, final eval (step 78,000), 5 seeds | 79.96 ± 0.10 | 79.79 ± 0.10 | `results/c1/c1_summary.json` (`llqr_final`) |
  | L2: SGDM, same | 78.97 ± 0.22 | 79.21 ± 0.11 | `results/c1/c1_summary.json` (`sgdm_final`) |
  | L2: gain, paired, test split, final eval | +0.99 | +0.58 ± 0.21 (t = 2.8; 4/5 seeds > 0) | `results/c1/c1_summary.json` (`diff_final`) |
  | L2: gain, best of 39 evals | (not stated) | +0.61 ± 0.19 | `results/c1/c1_summary.json` (`diff_best`) |
  | L3: held-out gap G, 45k train, `train[45000:]` (5,000 images), final eval, 5 pairs | +0.99 ± 0.24 (on test) | **+0.792 pp**, I = [+0.202, +1.382] (90%); 5 wins / 0 losses | `results/20261215T173159Z_full/VERDICT.txt`, `analysis.json` |
  | L3: per-pair held-out gaps s0…s4 | – | +0.74, +1.32, +0.88, +0.64, +0.38 | same |
  | L3: Part B, D = G − 0.99 | – | D −0.198, I_B = [−0.979, +0.583] → consistent | `VERDICT.txt` |
  | L3: test-split gap, 45k train, same models | +0.99 | +0.712, interval [+0.170, +1.254] | `VERDICT.txt` |
  | L3: LLQR / SGDM held-out accuracy | 79.96 / 78.97 (test, 50k) | 79.16 ± 0.15 / 78.37 ± 0.17 | `VERDICT.txt` |
- **Verdict:** **holds** (moderate) on held-out train[45000:], final eval (pinned = paper-era code, held-out copy); size
  vs +0.99: consistent; 'small' and 'consistent' are not tested; the overhead part is not tested. Brief's "cannot
  show": "a held-out gap precisely: on 5,000 images the paired gap carries roughly ±0.3-0.6 pp of evaluation noise on
  top of seed noise (*inferred*), so it can separate "about 1 pp" from "about 0", not 1.0 from 0.6; results at 50k
  train size (45k gives somewhat lower accuracy for both arms)." Strength: **moderate only just, close to weak.** The
  rule calls a result weak if the end of the interval nearest 0 is within 0.2 pp of 0; that end is +0.2018 pp, a
  margin of 0.002 pp (one image in one run moves G by 0.004 pp). The seed-only interval [+0.461, +1.123] also gives
  "holds". The "consistent with +0.99" part is weak: its interval is about ±0.8 pp wide and would also fit a gain of
  about 0.3 pp (L3_test.md). The L3 rule was approved after agent review, not by a person, and was drafted after L2.
- **Where it holds:** ResNet-18 / CIFAR-100, the authors' config (E-KFAC, NGD, the swept knobs as reported), trained on
  `train[:45000]`, final evaluation, init seeds 0-4, one fixed shuffle stream (seed 0): on the 5,000-image held-out
  split (5/5 pairs), and as a direction on `test` (4/5 pairs). At 50k training, L2 found the direction on `test` too
  (4/5 seeds, +0.58 ± 0.21). Not covered: other splits, other Table 1 cells, other optimizers.

### C2: ResNet-50 / ImageNet: LLQR 78.05 ± 0.05 vs SGDM 77.42 ± 0.12 at ≈1.03× time
- **Claim:** "As shown in Fig.~1 (left) and Table~3, \textbf{LLQR reaches $\mathbf{78.05\pm0.05}$} top-1 accuracy,
  compared to $77.42\pm0.12$ for the SGDM baseline, while adding only a modest computational overhead of
  $\approx1.03\times$ per epoch on ImageNet" (Sec. 6.3; Table 3)
- **Compared against:** SGDM with the same recipe (ResNet-50, 100 epochs, BS 256, lr 0.1, wd 1e-4, label smoothing
  0.1), fixed initialization and seeds (App. F.3)
- **Concerns:**
  - `paper_code_mismatch`: **confirmed** (L1). Structure, inner steps, inner LR and reset default to diagonal / 50 /
    0.001 / warm start (`configs/default.yaml:56, 41, 43, 66`); train augmentation adds a 480×480 resize branch not in
    the paper (`utils.py:770-794`).
  - `data_leakage`: **confirmed, weak** (L1). Only the ImageNet validation split is evaluated (`utils.py:888`), and the
    paper says the settings "worked best" on ImageNet (tex 1162).
  - `selective_reporting`: **open.** Best of four variants; E-KFAC Newton 76.93 ± 0.95 is below baseline (Table 3);
    Table 4's 90-epoch pair gives only +0.21 pp.
  - `weak_statistics`, `hardware_dependence` (A100): **open** (L0).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | – | 78.05 ± 0.05 vs 77.42 ± 0.12 | not run | – |
- **Verdict:** not tested
- **Where it holds:** not tested

### C3: IWSLT14 De-En: AdamW+LLQR BLEU 34.24 ± 0.12 → 34.51 ± 0.05
- **Claim:** "LLQR+E-KFAC improves BLEU from $34.24\pm0.12$ to $\mathbf{34.51\pm0.05}$ with a $1.16\times$ slowdown.
  ... The gain is modest but consistent across five seeds" (Sec. 6.5; Table 3)
- **Compared against:** Fairseq standard Transformer recipe with AdamW, unchanged hyperparameters (App. F.5)
- **Concerns:**
  - `paper_code_mismatch`: **confirmed** (L1). Refit every 1000 (`transformer-iwslt14-de-en.yaml:33`) vs 250 in the
    paper (tex 2627); structure/steps/LR/reset at defaults; a second preset anneals β 0.8→0.925 and it is unclear which
    produced Table 3.
  - `data_leakage`: **partly confirmed** (L1). BLEU is computed on the valid split only and the best-valid checkpoint is
    kept (`iwslt14_de_en.py:652-655, 682`; `run.py:792-821`); Table 3's split is open.
  - `unequal_tuning`: **open.** EMA changed to 0.925 for LLQR only (Sec. 6.5).
  - `weak_statistics`: **confirmed** (L1). Train shuffle unseeded (`iwslt14_de_en.py:657`).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | – | 34.24 ± 0.12 → 34.51 ± 0.05 | not run | – |
- **Verdict:** not tested
- **Where it holds:** not tested

### C4: GPT-3 Small / WikiText-103: LLQR lowers best val. perplexity with AdamW and Muon
- **Claim:** "adding LLQR reduces best validation perplexity from $29.71$ to $29.35$ with AdamW and from $29.61$ to
  $29.40$ with Muon (Table~5)." (Sec. 6.6)
- **Compared against:** AdamW and Muon with unchanged hyperparameters, same seeds and data order (Sec. 6.6, App. F.6)
- **Concerns:**
  - `code_elsewhere`: **confirmed** (L1). No Muon optimizer (`utils.py:477-503`), no BF16, and the only GPT preset uses
    SGD, seq 1024 and a diagonal preconditioner (`gpt2small-wikitext103.yaml:6, 14-17, 24-26`).
  - `data_leakage` / `selective_reporting`: **stated by the paper, cannot be checked in code.** "LLQR settings were
    selected separately for the two base optimizers using validation perplexity"; "best-checkpoint results rather than
    final-checkpoint values" (App. F.6).
  - `unequal_tuning`, `hardware_dependence`: **open** (L0).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | – | 29.71 → 29.35 (AdamW); 29.61 → 29.40 (Muon) | not run | – |
- **Verdict:** not tested
- **Where it holds:** not tested

### C5: LLQR accelerates grokking on five algorithmic tasks
- **Claim:** "LLQR consistently accelerates the onset of grokking (reaching $\geq 95\%$ test accuracy) in terms of
  iteration count, and either accelerates or at least maintains convergence speed in wall-clock time (see Fig.~2)."
  (Sec. 6.4)
- **Compared against:** AdamW, lr 1e-3, β2 0.98, "no weight decay to further extend the overfitting plateau" (App. F.4)
- **Concerns:**
  - `weak_baseline`: **confirmed** (L1). `weight_decay: 0` (`configs/experiment/grokking.yaml:15`).
  - `paper_code_mismatch`: **confirmed (not released)** (L1). K-FAC key, per-task EMA in [0.65, 0.8] and diagonal inner
    LR 0.01 are not in the preset (`grokking.yaml`); no stopping rule at 95% (`grokking.yaml:16`).
  - `unequal_tuning`, `data_leakage` (EMA tuned per task "to enable faster grokking", App. F.4), `weak_statistics` (box
    plots only): **open** (L0).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | – | Fig. 2 (box plots) | not run | – |
- **Verdict:** not tested
- **Where it holds:** not tested

## 3. Paper vs code
Differences that matter, at pinned d2c62b3 (from `L1_code.md`; "default" = `configs/default.yaml`, R18 =
`configs/experiment/resnet18-cifar100.yaml`). Every C1-C3 value can be set by a Hydra override; L2/L3 passed them.

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C1 | Weight decay | 1e-3 (tex 2596) | `weight_decay: 5e-4` (R18:15) | **No** |
| C1-C3 | Block structure | E-KFAC | `block_structure: diagonal` (default:56) | **No** unless overridden |
| C1-C3 | Inner steps | 25 (tex 2613) | `precond_steps: 50` (default:41) | **No** unless overridden |
| C1-C3 | Inner LR | 0.005 | `precond_lr: 0.001` (default:43) | **No** unless overridden |
| C1 | Refit period | every 500 iterations | `update_preconditioner_every: 1000` (default:37) | **No** unless overridden |
| C1-C3 | U reset to I before each refit | Alg. 1 line 5; tex 2385 | `warm_start_precond: true` (default:66; `preconditioner.py:2103-2106`) | **No** unless overridden |
| C1 | Data split | no validation split described | evaluation only on TFDS `test` (`utils.py:971`) | Yes (confirms leakage path) |
| C1 | Seeds | five seeds, identical across optimizers | `init_key` changes weight init only (`run.py:361`); shuffle seed 0 (`utils.py:1036`); augmentation unseeded | Partial |
| C1 | Metric | "Top-1 Acc.", final or best unstated | test eval every 2000 steps; last at 78,000 of 78,125 updates (`run.py:49, 54`; `utils.py:738`) | Open |
| C2 | Train augmentation | resize 256, crop 224, flip | 480×480 or 256×256 resize, p = 0.5 each (`utils.py:770-794`) | Partial |
| C3 | Refit period | every 250 (tex 2627) | 1000 (`transformer-iwslt14-de-en.yaml:33`) | **No** |
| C3 | BLEU split / checkpoint | not stated | valid split only, best-valid checkpoint (`run.py:749, 792-821`) | Open |
| C4 | Model / optimizers / LLQR | seq 512, BF16, AdamW and Muon, E-KFAC, refit 200 | seq 1024, SGD, diagonal, refit 50; no Muon, no BF16 (`gpt2small-wikitext103.yaml`) | **No: code not released** |
| C5 | LLQR settings | K-FAC, per-task EMA [0.65, 0.8], diag inner LR 0.01 | defaults (diagonal, β 0), refit 2500 (`grokking.yaml:25`) | **No / not released** |

## 4. Reproduction
From `L2_reproduce.md`. ResNet-18 / CIFAR-100, 200 epochs, authors' code at pinned d2c62b3 with the paper config
overrides, 5 init seeds (0-4) per arm, 8× H100 (paper: L40S). ± is SE over 5 seeds.

| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| C1, LLQR arm | E-KFAC NGD, final eval (step 78,000) | 79.96 ± 0.10 | 79.79 ± 0.10 | `results/c1/c1_summary.json` (`llqr_final`) | Close: −0.17 pp, about 1.2 combined SE |
| C1, SGDM arm | SGDM, final eval | 78.97 ± 0.22 | 79.21 ± 0.11 | `results/c1/c1_summary.json` (`sgdm_final`) | Close: +0.24 pp, about 1.0 combined SE |
| C1, gain (LLQR − SGDM) | paired by `init_key`, final eval | +0.99 | +0.58 ± 0.21 (t = 2.8; 4/5 seeds > 0) | `results/c1/c1_summary.json` (`diff_final`, `paired_t_final`) | Partly: same sign, about 60% of the paper's size |
| C1, gain, best-epoch | best of 39 evaluations | (not stated) | +0.61 ± 0.19 | `results/c1/c1_summary.json` (`diff_best`) | Same picture as final |
| C1-time (observation) | runs alone on a GPU, H100 | ×1.32 (L40S) | ×1.18 | `results/c1/c1_summary.json` (`time_ratio_alone`) | Not compared: different GPU, shared node |

The data check (`data_check.md`) found no wrong statements in L2.

## 5. Not tested
- **C1 parts:** the "modest training-time overhead" and the ×1.32 time ratio (C1-time: different GPU, timer includes
  evaluation); "small" and "consistent" (size words; "consistent" refers to Table 1's other cells); an equal-wall-clock
  SGDM baseline (C1-equal-time) and an SGDM hyperparameter sweep (C1-baseline-tuning), both left out by the human for
  budget; the other cells of Table 1; the held-out test at 50k training size.
- **C2:** needs ImageNet (licence, ~150 GB staged) and ~1,000+ GPU-h for 5 seeds × 2 arms (brief).
- **C3:** Table 3's BLEU split and the preset that produced it are unresolved (L1); data prep needs extra egress (brief).
- **C4:** the code is not released (no Muon, no BF16, no matching preset; L1).
- **C5:** the reported LLQR settings (K-FAC key, per-task EMA, inner LR 0.01) are not in the repo (L1).

## 6. How to rerun
- Audit: `./audit.sh 2605.04230 --level L3`
- Test: `INSTANCE=<id> bash papers/2605.04230/work/run_l3.sh quick` (then `full`), on an 8× H100 Lor instance started
  by `compute/lor-guard.sh`; re-apply the rule to the saved files only with
  `bash papers/2605.04230/work/run_l3.sh analyze full papers/2605.04230/results/20261215T173159Z_full`
- Environment: uv lock in `papers/2605.04230/work/` (`uv.lock` sha256 `224b988d…`; only change from the authors' lock
  is `jax[cuda12]==0.5.3` instead of `jax[cuda12-local]`), Python 3.11.18, JAX 0.5.3; Lor 8× NVIDIA H100 80GB node,
  asia-south-1, preemptible, image `ghcr.io/skhabiri/paper-audit@sha256:61f453ca…` (v0.8). Cost: L2 $22.23, L3 $12.19.

## 7. Provenance
- Paper: arXiv 2605.04230, camera-ready LaTeX `paper/src/cam_ready.tex` (v2, 2026-11-25), fetched 2026-12-15T12:54Z
  (`paper/SOURCE.txt`)
- Code: https://github.com/SimonDufLab/LLQR at d2c62b344ff067fc0e4f6d10f389d1d7e0f6e246 (= paper-era; L1); L3 ran a
  changed copy for the split and evaluation only (`work/code_holdout/`, `work/code_holdout.diff`)
- Logs: `papers/2605.04230/logs/`
