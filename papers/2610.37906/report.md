# Audit report: Beyond Low-Pass Dynamics: Frequency-Selective Spiking Reservoirs with Resonant Neurons

**Paper:** Aurora Micheli, Claudio Gallicchio, Nergis Tomen, NeurIPS 2026 style `[main, final]` (October 2026, *inferred* from the ID), arXiv 2610.37906 · **Code:** https://github.com/AuroraMicheli/HRF-Res at `a3dfa947110592c3ebdd43c9871034ceafb188dd` · **Audited:** 2026-12-11
**Deepest level reached:** L1 code audit

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: Resonant (HRF) reservoirs act as band-pass filters and give more class-separable untrained features than LIF-Res | not tested | Only 3 seeds, with one reservoir for the controls. The sMNIST gap is within noise. "+322%" is a ratio of tiny values. The reservoirs analysed are denser than the ones classified in Table 1. The DVS sweep settings differ from the paper | L1 |
| C2: HRF-Res beats an equally tuned LIF reservoir in accuracy (up to +26.6 points) | not tested | Unequal search spaces (on FordA, LIF-Res is fixed at p_V 0.2, while HRF-Res chose 1.0). FordA seeds are not paired, despite the paper saying they are. LIF-Res wins on DVS Gesture, yet the gains are called "consistent". The FordA gap is small | L1 |
| C3: Up to 19× lower energy than the non-spiking RON reservoir | not tested | Energy accounting is asymmetric: RON's input projection is charged, HRF-Res's is not. With symmetric accounting, npCIFAR-10 falls to ≈4.7× (*inferred*). The code cannot produce the printed RON energy stds or the psMNIST MAC count | L1 |
| C4: State-of-the-art accuracy among spiking reservoirs on ten benchmarks | not tested | All baseline numbers are copied from other papers. HRF-Res is not best on N-MNIST or DVS Gesture. The large-N configs (incl. SHD-6000, the SOTA row) do not match the paper and have no search config. Readouts were chosen with a test-set ablation | L1 |

The paper proposes a spiking reservoir built from resonant (HRF) neurons. It claims more class-separable features (C1) and higher accuracy (C2) than a matched leaky (LIF) reservoir, 9–19× lower estimated energy than a non-spiking oscillator reservoir (C3), and state-of-the-art accuracy among spiking reservoirs (C4). The audit read the paper and the released code but ran nothing, so no claim is tested. The code audit confirmed real problems on three claims: the energy comparison leaves out a cost for HRF-Res that it charges to RON, which likely breaks the 9× lower bound; the LIF baseline was not tuned on equal terms; and the configs behind the SOTA row do not match what the paper describes. Treat C3 and C4 with caution until reproduced. C2's large gaps (sMNIST, SHD) are less likely to be affected than FordA's.

## 2. Claims
### C1: Resonant (HRF) reservoirs act as band-pass filters and give more class-separable untrained features than LIF-Res
- **Claim:** "We show that HRF neurons act as distributed band-pass filters, producing intrinsically more class-discriminative representations than an equivalent LIF reservoir before any readout is trained." (§1, tex:108–110; §4.1, tex:379–380, 409; Figs. 2–3)
- **Compared against:** LIF-Res (same model with a LIF reservoir), tuned separately. Frequency sweep with Q-factor, and linear CKA on temporal-mean states, n=500 (DVS 264), over 3 seeds (App. B; `L0_read.md`).
- **Concerns:**
  - `weak_statistics`: **confirmed**. 3 seeds (`configs/characterisation/*.yaml`); the controls use `seeds[0]` only (`scripts/characterise.py:193-194`). The sMNIST gap is "within the seed-to-seed variability" (tex:409). FordA "+322%" is .0263 vs .0029 (Table 10). The checklist's "5 trials" (checklist.tex:104) is wrong for C1.
  - Characterised reservoirs ≠ classified reservoirs: **confirmed**. The characterisation configs omit p_V, so it defaults to 1.0 (`hrf_res/models.py:101,196`). Table 1 uses 0.2 for 5 of the 8 models.
  - DVS sweep settings: **confirmed** mismatch. The code uses f_min 0.005 and T 10,000 (`configs/characterisation/dvs_gesture.yaml:9,12`); Table 8 gives 0.001 and 50,000.
  - Hann vs no window: **cleared** as an inconsistency (same code, `--hann` flag, `scripts/characterise.py:102-106`). It remains **open** as a sensitivity question: part of LIF-Res's "resonant" fraction may be spectral leakage (*inferred*).
  - Table 10 "Full" vs Table 11 0% washout: **cleared**. The two use different sample sizes (`scripts/characterise.py:198,209-210`).
  - `numerics` (float32 sweep): **confirmed** float32 (`scripts/characterise.py:96,99`). The impact is probably negligible (*inferred*).
  - Each model is swept in its own Δt units, so the absolute frequencies are not directly comparable. The paper says so itself (tex:1507–1510; `scripts/characterise.py:181`).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Resonant fraction, HRF-Res vs LIF-Res (sMNIST/FordA/SHD/DVS) | 98/100/62/83% vs 23/9/15/4% | not run | tex:379–380 |
  | Mean CKA gap, HRF-Res over LIF-Res | FordA +322%, DVS +13%, SHD +9%, sMNIST +9% (within noise) | not run | tex:409, Fig. 3A |
  | LIF-Res resonant fraction with Hann window (SHD/DVS) | 5.7% / 1.6% | not run | Table 9 |
- **Verdict:** not tested. No L2 or L3 was run.
- **Where it holds:** not tested

### C2: HRF-Res beats an equally tuned LIF reservoir in accuracy (up to +26.6 points)
- **Claim:** "This translates into consistent accuracy gains across diverse temporal benchmarks (up to $+26.6$\% over LIF-Res)" (Conclusion, tex:731–733; Table 1, tex:482–504)
- **Compared against:** LIF-Res, "independently re-tuned per dataset" (Table 1 caption). Final-state logistic-regression readout, 5 seeds (App. A.4–A.5).
- **Concerns:**
  - `unequal_tuning`, search budget: **cleared** in the code. HRF-Res has 100 trials (`configs/search/*_hrf_res.yaml:3`), as does LIF-Res (80 on SHD). The paper never states the HRF-Res budget.
  - `unequal_tuning`, search space: **confirmed**. HRF-Res searches p_V and ρ_inp, while LIF-Res fixes them (`configs/search/*_lif_res.yaml`). On FordA, LIF-Res is fixed at p_V 0.2 (`configs/table1/forda_lif_res.yaml:13`), while HRF-Res chose 1.0 (`configs/table1/forda_hrf_res.yaml:14`). The ranges also differ (e.g. FordA Δt).
  - `weak_statistics`, unpaired seeds: **confirmed** on FordA. HRF-Res uses seeds 0–4 (`configs/table1/forda_hrf_res.yaml:20`) and LIF-Res uses 42–46 (`forda_lif_res.yaml:19`), contradicting tex:932. There is no paired test. Configurations were picked on a single seed (`scripts/search.py:53,76`).
  - `selective_reporting`: **confirmed** from the text. LIF-Res is better on DVS Gesture (73.48 vs 71.81), yet the gains are called "consistent" (tex:732). "+26.6%" is percentage points.
  - Minor mismatches: the readout is multinomial, not one-vs-rest (`hrf_res/readout.py:43`); 3,000 MNIST training images are never used (`hrf_res/data.py:38-39`); the SHD LIF-Res Δτ_m search range is [1,50], not [3,50] (`configs/search/shd_lif_res.yaml:10`).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | sMNIST, HRF-Res vs LIF-Res | 93.64±0.25 vs 67.00±1.04 | not run | Table 1, tex:482–504 |
  | FordA | 69.72±0.68 vs 67.15±0.66 | not run | Table 1 |
  | SHD | 83.48±0.44 vs 72.95±0.53 | not run | Table 1 |
  | DVS Gesture | 71.81±1.59 vs 73.48±1.12 | not run | Table 1 |
- **Verdict:** not tested. No L2 or L3 was run.
- **Where it holds:** not tested

### C3: Up to 19× lower energy than the non-spiking RON reservoir
- **Claim:** "HRF-Res achieves 9--19$\times$ energy reduction over RON across all four benchmarks, with accuracy losses of only 1.8--4.9 percentage points." (§4.4, tex:574–576, Table 2; abstract tex:52)
- **Compared against:** RON (Ceni et al.) with its published hyperparameters. RON energy is MACs × 4.6 pJ; HRF-Res energy is SOPs × 0.9 pJ (45 nm estimates, not measured). N=800 on sMNIST, psMNIST, npCIFAR-10 and FordA.
- **Concerns:**
  - `unstated_cost`: **confirmed**. `spiking_energy` counts only the recurrent synapses (`hrf_res/energy.py:15-24`). `dense_energy` charges RON's input projection (`hrf_res/energy.py:27-30`). HRF-Res's dense input projection U·u_t (`hrf_res/models.py:146`) is never counted. On npCIFAR-10 the missing term is ≈3.53×10⁻⁴ J, about as large as HRF-Res's whole reported 3.45×10⁻⁴ J. The reduction would fall from 9.6× to ≈4.7× (*inferred* arithmetic in `L1_code.md`). For sMNIST, psMNIST and FordA the missing term is ≈2%.
  - `paper_code_mismatch`, RON energy column: **confirmed**. The code gives RON energy std = 0 and identical sMNIST/psMNIST MACs (5.024×10⁸) (`scripts/train.py:40-41,52`; `hrf_res/energy.py:29`). Table 2 prints ±0.44–0.99 and 4.921×10⁸ for psMNIST. RON is single-population in the code (`hrf_res/models.py:273-308`), so the paper's "same core design" wording is wrong.
  - `unequal_tuning`, RON: **open**. Only the sMNIST and psMNIST RON configs cite Ceni et al. (`configs/table2/smnist_ron.yaml:1`, `psmnist_ron.yaml:1`). FordA and npCIFAR-10 give no source.
  - `hardware_dependence`: **confirmed** as a text issue. The 45 nm constants are hard-coded (`hrf_res/energy.py:8-9`). "19×" is FordA's 18.7×, which becomes 17.1× with state updates (Table 4).
  - `weak_statistics`: RON's FordA accuracy is 73.15±7.67 (Table 2), so the FordA accuracy loss is within noise.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Energy reduction over RON, 4 datasets | 9–19× | not run | tex:574–576, Table 2 |
  | Same, incl. state updates | 9–17× | not run | tex:580, Table 4 |
  | npCIFAR-10 with HRF-Res input projection charged | — | ≈4.7× (*inferred* arithmetic, not a run) | `L1_code.md`, Flags `unstated_cost` |
- **Verdict:** not tested. No L2 or L3 was run. The code-level flag, which would cut the lower bound to ≈4.7× on npCIFAR-10, is strong but rests on arithmetic, not on a run.
- **Where it holds:** not tested

### C4: State-of-the-art accuracy among spiking reservoirs on ten benchmarks
- **Claim:** "Evaluated on ten benchmarks spanning time series, sequential images, audio spike trains, and neuromorphic vision, HRF-Res achieves state-of-the-art accuracy among spiking reservoir methods." (Abstract, tex:53; Table 3, tex:689–718)
- **Compared against:** Numbers copied from prior papers (Deckers et al., Dey et al., Patiño-Saucedo et al., Biswas et al.). No baseline was rerun. The readout is chosen per dataset.
- **Concerns:**
  - `unequal_tuning`, copied baselines: **confirmed**. No baseline code is in the repository.
  - `selective_reporting` / `data_leakage`: **confirmed risk, open**. The readout ablation is evaluated on the test set (`scripts/train.py:34-38`, `configs/fig4/*`). No search config exists for FordA-2500, SHD-6000 or DVS-4000. The Table 3 readouts differ from the paper: DVS-4000 uses `mean` (`configs/table3/dvs_gesture_4000.yaml:19`), and Wafer uses `rms_std_final` (`configs/table3/wafer.yaml:16`). Only 7 of the "ten benchmarks" have baselines in Table 3. As reported, HRF-Res is below Biswas et al. on N-MNIST and DVS Gesture.
  - SHD N=6000 config: **confirmed** mismatch. Almost every value differs from both Table 7 and the N=3000 config, and θ_res .0405 lies outside the N=3000 search range (`configs/table3/shd_6000.yaml:6-19`). This contradicts "only reservoir size and readout mode changed" (tex:1446).
  - FordA 73.91 vs 69.72: **cleared** as an error, but undocumented. 73.91 comes from the FordB/UCR config with a Combined readout (`configs/table3/forda_800.yaml`).
  - Identical FordB/Wafer/Earthquakes configs: **confirmed**. They come from one shared search (`configs/search/ucr_hrf_res.yaml:2`) with θ_enc set by hand, yet Table 7 prints each as searched.
  - `weak_statistics`: the SHD margin over Deckers et al. (0.48 points) is about one seed std (0.35), and the baseline gives no std.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | SHD, HRF-Res (6,000) vs Deckers (16,000) | 89.78±0.35 vs 89.30 | not run | Table 3, tex:689–718 |
  | FordA large (2,500) vs Dey | 82.05±0.55 vs 80.37 | not run | Table 3 |
  | FordB / Wafer / Earthquakes vs Dey | 70.55 / 99.33 / 77.22 vs 64.32 / 98.85 / 71.94 | not run | Table 3 |
  | N-MNIST vs Biswas | 97.13 vs 98.10 | not run | Table 3 |
  | DVS Gesture vs Biswas | 81.06 vs 85.20 | not run | Table 3 |
- **Verdict:** not tested. No L2 or L3 was run.
- **Where it holds:** not tested

## 3. Paper vs code
Rows from `L1_code.md` where the code differs from the paper, or matches it but on unequal terms. Full table in `L1_code.md`.

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C3 | RON model | "shares the same core design" as HRF-Res (tex:562–564) | One population, single N×N `W` (`hrf_res/models.py:273-308`) | **no** (paper wording) |
| C2 | Readout | SHD multinomial, others one-vs-rest (tex:910–916) | sklearn default, i.e. multinomial (`hrf_res/readout.py:41-46`) | **no** (minor) |
| C4 | Readout, N-MNIST | L-BFGS (tex:912) | `liblinear`, 1,000 iterations (`configs/table3/nmnist.yaml:21-22`) | **no** |
| C3 | Readout, RON FordA/npCIFAR-10 | 2,000 iterations (tex:913) | 1,000 (`configs/table2/forda_ron.yaml:13`, `npcifar10_ron.yaml:13`) | **no** (minor) |
| C2/C3 | Image data split | standard splits (tex:918–924) | 3,000 training images held out and never used (`hrf_res/data.py:36-39,188,192`) | partial |
| C2 | Seeds | same 5 seeds for both models (tex:927–932) | FordA HRF-Res `seed: 0`, LIF-Res `seed: 42` (`configs/table1/forda_hrf_res.yaml:20`, `forda_lif_res.yaml:19`) | **no** (FordA) |
| C2 | Search spaces | HRF-Res searches p_V, ρ_inp; LIF-Res fixes them | FordA LIF-Res p_V 0.2 vs HRF-Res selected 1.0 (`configs/table1/forda_lif_res.yaml:13`, `forda_hrf_res.yaml:14`) | matches paper; unequal |
| C2 | LIF-Res SHD Δτ_m range | [3, 50] (tex:1074) | [1, 50] (`configs/search/shd_lif_res.yaml:10`) | **no** (minor) |
| C2 | Sampling rule | log-uniform for listed params (tex:939–942) | log-uniform only if hi/lo ≥ 10 (`scripts/search.py:40-43`) | partial |
| C1 | Characterised reservoirs | the Table 1 models (implied) | p_V defaults to 1.0 (`hrf_res/models.py:101,196`) | **no** |
| C1 | Sweep, DVS | f_min 0.001, T 50,000 (tex:1485) | 0.005, 10,000 (`configs/characterisation/dvs_gesture.yaml:9,12`) | **no** |
| C3 | Spiking vs RON energy | Eq. 9 SOPs vs MACs | HRF-Res input projection not counted (`hrf_res/energy.py:15-24`); RON's is (`:27-30`) | asymmetric |
| C4 | SHD N=6000 | only size and readout changed (tex:1446); Table 7 values | almost every value differs, C .001 (`configs/table3/shd_6000.yaml:6-19`) | **no** |
| C4 | DVS N=4000 readout | Combined (tex:1365) | `mean` (`configs/table3/dvs_gesture_4000.yaml:19`) | **no** |
| C4 | Wafer readout | Final (tex:1395) | `rms_std_final` (`configs/table3/wafer.yaml:16`) | **no** |
| C4 | FordA N=800 (73.91) | no Table 7 row | FordB/UCR config, Combined readout (`configs/table3/forda_800.yaml:12,16`) | undocumented |
| C4 | Fig. 4 readout ablation | same models as Table 1 (implied) | FordA/DVS p_V and seed differ; evaluated on test (`configs/fig4/forda.yaml:14,20`; `scripts/train.py:34-38`) | **no** |
| C3 | RON hyperparameters | from the original paper (tex:564–565) | only sMNIST/psMNIST configs cite Ceni et al. (`configs/table2/smnist_ron.yaml:1`) | open |

## 4. Reproduction
Not run.

## 5. Not tested
All four claims. Only L0 (reading) and L1 (code audit) were run, so no number was reproduced and no test was written. `L1_code.md` estimates the cost of L2: Table 1 needs about 10–25 CPU-hours or ~1 A100-hour; Table 2 needs 5–10 more CPU-hours; the C1 characterisation needs 1–3 CPU-hours; the Table 3 large-N runs need 5–15 GPU-hours. It suggests C3 first (cheapest, strongest flag), then C2. Some C4 concerns (whether configs were selected on test data) cannot be settled by reproduction alone. They would need the authors' search logs, which are not released.

## 6. How to rerun
- Audit: `./audit.sh 2610.37906 --level L1`
- Test: no L3 test
- Environment: none (nothing was run). The plan in `L1_code.md` is a uv project in `papers/2610.37906/work/` with Python 3.10, torch 1.13.1 and scikit-learn 1.0.2, instead of the authors' Python 3.7 and torch 1.7.0.

## 7. Provenance
- Paper: LaTeX source `papers/2610.37906/paper/src/neurips_2026_arxiv.tex` (+ `checklist.tex`). The arXiv version and fetch date are not recorded in the level files.
- Code: https://github.com/AuroraMicheli/HRF-Res, commit `a3dfa947110592c3ebdd43c9871034ceafb188dd` (2026-10-30)
- Logs: `papers/2610.37906/logs/` (no experiment logs; nothing was run)
