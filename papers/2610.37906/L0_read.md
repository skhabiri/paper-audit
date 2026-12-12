# L0 read: Beyond Low-Pass Dynamics: Frequency-Selective Spiking Reservoirs with Resonant Neurons (2610.37906)

Source read: LaTeX `paper/src/neurips_2026_arxiv.tex` (+ `checklist.tex`). References give section / table / figure
and `tex:<line>`. I did not map them to PDF page numbers, because extracting text from the PDF needed approval.
Table numbers follow the order of the floats in the LaTeX source:

| No. | Label | Contents |
|---|---|---|
| 1 | `lif_ablation` | HRF-Res vs LIF-Res |
| 2 | `ron_vs_sron` | HRF-Res vs RON |
| 3 | `baseline_comparison` | spiking reservoir baselines |
| 4 | `energy_breakdown` | energy incl. state updates |
| 5 | `lif_rc_hparams` | LIF-Res hyperparameters |
| 6 | `name_hparams_ablation` | HRF-Res hyperparameters, ablation datasets |
| 7 | `name_hparams_baseline` | HRF-Res hyperparameters, baseline datasets |
| 8 | `sweep_params` | frequency-sweep settings |
| 9 | `hann` | Hann-window repeat |
| 10 | `cka_n` | CKA vs sample size |
| 11 | `cka_washout` | CKA vs washout |
| 12–13 | `noise`, `rate` | robustness |

## Paper
- Title: *Beyond Low-Pass Dynamics: Frequency-Selective Spiking Reservoirs with Resonant Neurons*
- Authors: Aurora Micheli (TU Delft), Claudio Gallicchio (Univ. Pisa), Nergis Tomen (TU Delft)
- Venue/date: formatted with `neurips_2026` style, option `[main, final]` (tex:5); arXiv ID 2610.37906
  (October 2026, *inferred* from the ID)
- Code: https://github.com/AuroraMicheli/HRF-Res ("Code to reproduce all experiments and results reported in this
  paper is available at …", §1, tex:119)

Model names used below: **HRF-Res** is the proposed model, which has a LIF encoder plus a Harmonic Resonate-and-Fire
reservoir. **LIF-Res** is the controlled baseline, identical except that the reservoir uses LIF neurons. **RON** is
the non-spiking oscillatory reservoir of Ceni et al.

## Claims

### C1: HRF reservoirs act as band-pass filters and give more class-discriminative untrained representations than LIF-Res
- **Claim (quoted):** "We show that HRF neurons act as distributed band-pass filters, producing intrinsically more
  class-discriminative representations than an equivalent LIF reservoir before any readout is trained." (§1
  contributions, tex:108–110). Supporting numbers: "The fraction of resonant neurons ($Q > 0$) is 98\%, 100\%, 62\%,
  and 83\% for HRF-Res (sMNIST, FordA, SHD, DVS Gesture), compared to 23\%, 9\%, 15\%, and 4\% for LIF-Res" (§4.1,
  tex:379–380, Fig. 2). "HRF-Res achieves higher mean CKA than LIF-Res on all four datasets. The gap is largest on
  FordA ($+322\%$), followed by DVS Gesture ($+13\%$) and SHD ($+9\%$); on sMNIST ($+9\%$) the difference lies
  within the seed-to-seed variability." (§4.1, tex:409, Fig. 3A)
- **Compared against:** LIF-Res. Its reservoir is LIF with per-neuron log-uniform τ_m and θ. It has "an independent
  hyperparameter search … using the same protocol" (§3.3, tex:319–331; App. A.5).
- **Stated setup:** Four datasets: sMNIST (T=784, N=800), FordA (T=500, N=800), SHD (T=250, N=3,000) and
  DVS Gesture (T=200, N=3,000) (tex:374). The frequency sweep uses 30 log-spaced sinusoids broadcast to all input
  channels. It discards the first half as transient and computes a DFT of the second half. Q = f*/Δf₋₃dB, and Q=0 if
  either −3 dB crossing is missing. Sweep range and T_sweep are in Table 8 (e.g. SHD/DVS: 0.001–2 Hz, 50,000 steps).
  CKA is linear CKA on the temporal-mean y_t, rows normalised to unit norm, with n=500 test samples (DVS: n=264)
  (App. B.2). Seeds: "mean over three seeds; standard deviations at most 2 percentage points" (tex:380). The appendix
  CKA controls (Tables 10–11) use "one fixed reservoir per model".
- **What would show it does not hold:** Rerun the sweep and CKA with the released code and best configs over ≥5
  seeds. The claim fails if the HRF-Res minus LIF-Res CKA gap is not positive with seed intervals that exclude zero
  on most datasets. It also fails if the resonant fraction or Q gap shrinks substantially when both models are swept
  over the same per-timestep frequency range, since the two models use different Δt.
- **Flags:**
  - `weak_statistics`: Q and CKA use 3 seeds (tex:380, Fig. 2/3 captions). The appendix controls use a single
    reservoir (Tables 10, 11). The sMNIST CKA gap is "within the seed-to-seed variability" (tex:409). The "+322%"
    FordA gap is a ratio of very small absolute values: full-test-set CKA is .0263 vs .0029 (Table 10). The
    checklist says "All results are reported as mean ± standard deviation over 5 independent trials"
    (checklist.tex:104), which conflicts with the 3-seed and single-reservoir analyses.
  - `numerics` (*inferred*): The sweep input is "$x(t) = \sin(2\pi f \cdot t \cdot \Delta t)$" run for up to
    T_sweep = 50,000 steps (App. B.1, Table 8). If computed in float32, the phase argument grows to about 10⁵ rad
    and loses precision. L1 should check the dtype.
  - `paper_code_mismatch` (*inferred*, internal inconsistency): With a Hann window, the LIF-Res resonant fraction
    on SHD is 5.7% (Table 9), against 15% in the main text (tex:379). On DVS it is 1.6% against 4%. The text calls
    this "shifts the estimates slightly" (tex:1513). The CKA values at 0% washout (Table 11, e.g. FordA .0399/.0078)
    also differ from the "Full" row of Table 10 (.0263/.0029), although both describe one fixed reservoir.
  - Measurement caveat, not a checklist flag: the paper itself notes that the two models use "independently tuned
    Δt values", so the sweep "does not constitute a direct model-to-model comparison of absolute frequency scales"
    (tex:1508–1510). A low-pass response peaks at f_min and has no lower crossing, so Q=0 for LIF neurons partly
    follows from how Q is defined (*inferred*).

### C2: HRF-Res beats an equivalently tuned LIF reservoir in accuracy (up to +26.6 points)
- **Claim (quoted):** "This translates into consistent accuracy gains across diverse temporal benchmarks (up to
  $+26.6$\% over LIF-Res)" (Conclusion, tex:731–733). Abstract: "The result is more discriminative representations
  and higher classification accuracy than LIF-based reservoirs" (tex:52). Table 1: sMNIST 93.64±0.25 vs
  67.00±1.04; FordA 69.72±0.68 vs 67.15±0.66; SHD 83.48±0.44 vs 72.95±0.53; DVS Gesture 71.81±1.59 vs 73.48±1.12
  (tex:482–504).
- **Compared against:** LIF-Res with "hyperparameters … independently re-tuned per dataset" (Table 1 caption). It
  used 100 random-search trials (80 for SHD), all with the final-state readout (App. A.5, tex:974–977).
- **Stated setup:** Same 4 datasets and N as C1. Readout is the final state y_T into a scikit-learn logistic
  regression (L-BFGS, 2,000 iterations, ℓ2 C). Results are mean±std over 5 seeds, and the seeds control
  U, V, W, b and the input mask. "The same five seeds are used for HRF-Res and LIF-Res" (App. A.4, tex:927–932).
  Hyperparameters were chosen by random search, each configuration on a 10% stratified validation split with a
  single seed. Hardware was one A100 40 GB (tex:948).
- **What would show it does not hold:** Rerun Table 1 with the released configs for both models. The claim fails if
  the accuracy gaps do not reproduce within about 1 point. It also fails if giving LIF-Res the same search space and
  budget as HRF-Res (for example, also searching LIF→reservoir connectivity and ρ_inp) closes most of the gap on
  sMNIST, SHD or FordA.
- **Flags:**
  - `unequal_tuning`: The HRF-Res search budget is not stated. The text says "The number of search trials per
    dataset is reported in the corresponding table caption" (tex:944–945), but the HRF-Res table captions
    (Tables 6, 7) give no trial count. LIF-Res had 100/80 trials.
  - `unequal_tuning`: Several LIF-Res parameters are fixed at values that HRF-Res searched. HRF-Res searches LIF→HRF
    connectivity over {.1,.2,.5,1} and ρ_inp for SHD/DVS (Table 6). LIF-Res fixes them at HRF-Res's selected values
    (conn. 0.2 or 1.0; ρ_inp 0.036 / 0.031) (Table 5, tex:1040–1082). This is a parameter transfer, which the paper
    says the comparison avoids ("rather than an arbitrary parameter transfer", tex:329). Search ranges also differ.
    For example, FordA Δt is [.005,.5] for HRF-Res and [0.02,0.30] for LIF-Res.
  - `selective_reporting`: The headline says "consistent accuracy gains" (tex:732), and Table 1's caption says
    "outperforms or matches … on all four". However, LIF-Res is better on DVS Gesture (73.48 vs 71.81), and the
    text concedes "no significant difference" (tex:451–453). "+26.6%" is a difference in percentage points.
  - `weak_statistics`: The FordA gap is +2.57 points with stds of 0.68 and 0.66 over 5 seeds. There is no paired
    test, although the seeds are shared and a paired comparison is possible. Configurations were selected on a
    single seed (tex:936–938).

### C3: Up to 19× lower energy than the non-spiking RON reservoir at modest accuracy cost
- **Claim (quoted):** "HRF-Res achieves 9--19$\times$ energy reduction over RON across all four benchmarks, with
  accuracy losses of only 1.8--4.9 percentage points." (§4.4, tex:574–576, Table 2). Abstract: "with up to
  19$\times$ lower energy consumption than an equivalent non-spiking oscillatory reservoir" (tex:52). Including
  O(N) state updates, "the reduction remains 9--17$\times$" (tex:580, Table 4).
- **Compared against:** RON (Ceni et al.). "For RON we use the hyperparameters reported in the original paper; for
  HRF-Res we use the configurations selected via the random search" (tex:564–566). RON energy is MAC count × 4.6 pJ.
  HRF-Res energy is SOP count × 0.9 pJ (45 nm CMOS, Horowitz) (App. A.2, tex:824–826).
- **Stated setup:** N=800 and final-state readout on sMNIST, psMNIST, npCIFAR-10 and FordA (tex:569–572). The SOP
  formula is r_HRF·N·T·C_h→l + r_LIF·N·T·C_l→h (Eq. 9). Results are over 5 seeds. Energy is estimated from a model,
  not measured: "energy estimates are model-based and not yet validated on neuromorphic hardware" (tex:739).
- **What would show it does not hold:** Recount the operations for both models with identical accounting,
  including HRF-Res's dense input projection Uu_t as MACs (RON's count includes its input term). The claim fails if
  the reduction drops well below 9× on any dataset, particularly npCIFAR-10. Separately, check whether RON's
  accuracy with its published hyperparameters reproduces the Table 2 values.
- **Flags:**
  - `unstated_cost` (*inferred* from arithmetic on Table 2). RON's MACs match N²T + N·N_inp·T exactly:
    - sMNIST: 640,000·784 + 800·784 = 5.024×10⁸ ✓
    - FordA: 3.2×10⁸ + 4×10⁵ = 3.204×10⁸ ✓
    - npCIFAR-10: 6.4×10⁸ + 800·96·1000 = 7.168×10⁸ ✓

    So RON's input projection is counted. HRF-Res energy is pure SOPs × 0.9 pJ (3.830×10⁸ × 0.9 pJ = 3.45×10⁻⁴ J),
    and the appendix adds only O(N) state updates (Table 4). The HRF-Res encoder also receives analog input through
    U. On npCIFAR-10 that projection would be about 7.68×10⁷ MACs ≈ 3.5×10⁻⁴ J, about the size of HRF-Res's whole
    reported energy. It would cut the 9.6× reduction to roughly 4.7×.
  - `paper_code_mismatch` (*inferred*, internal inconsistency): psMNIST RON MACs are 4.921×10⁸, but sMNIST's are
    5.024×10⁸, at the same N, T and N_inp, so the counts should be identical. RON energy has a std (±0.69, ±0.68,
    ±0.44, ±0.99, a constant ~3% of the mean) even though MAC counts are deterministic. The paper describes RON as
    sharing "the same core design" as HRF-Res, with two populations (tex:562–564), but its MAC count matches a
    single N×N recurrent matrix. HRF-Res sMNIST energy std is ±0.034 in Table 1 and ±0.042 in Table 2 for the same
    number.
  - `unequal_tuning`: RON uses hyperparameters from its original paper, while HRF-Res is searched (tex:564–566).
    This favours RON's accuracy, so the accuracy-loss side is conservative. Whether RON's published configuration
    targeted N=800 is unknown (*inferred* concern).
  - `hardware_dependence`: Energy depends on the 45 nm per-operation constants (E_MAC/E_AC ≈ 5×). The upper end
    "19×" is the FordA value 18.7×, which becomes 17.1× once state updates are included (Table 4). The abstract
    keeps 19×.
  - `weak_statistics`: RON FordA accuracy is 73.15±7.67 (Table 2), so the FordA accuracy-loss figure (3.4 points)
    is within noise.

### C4: State-of-the-art accuracy among spiking reservoir methods on ten benchmarks
- **Claim (quoted):** "Evaluated on ten benchmarks spanning time series, sequential images, audio spike trains, and
  neuromorphic vision, HRF-Res achieves state-of-the-art accuracy among spiking reservoir methods." (Abstract,
  tex:53). §4.5: "HRF-Res achieves competitive or state-of-the-art accuracy across all modalities" (tex:652,
  Table 3, `tab:baseline_comparison`).

  Numbers (Table `tab:baseline_comparison`, tex:689–718):

  | Dataset | HRF-Res | Baseline |
  |---|---|---|
  | SHD | 89.78±0.35 (6,000 neurons) | Deckers 89.30 (16,000) |
  | FordA (large) | 82.05±0.55 (2,500) | Dey 80.37 (2,500) |
  | FordB | 70.55 | Dey 64.32 |
  | Wafer | 99.33 | Dey 98.85 |
  | Earthquakes | 77.22 | Dey 71.94 |
  | N-MNIST | 97.13 | Biswas 98.10 |
  | DVS Gesture | 81.06 | Biswas 85.20 |
- **Compared against:** Numbers reported in prior papers (Deckers et al. ELSM, Dey et al., Patiño-Saucedo et al.,
  Biswas et al.), on benchmarks "chosen to match those reported by each baseline" (tex:639–641). No baseline was
  rerun.
- **Stated setup:** Neuron counts per row as in the table. "Reservoir sizes are matched to each baseline where a
  direct comparison exists; smaller reservoirs are used elsewhere". Readout differs by dataset: combined 3N readout
  for SHD, DVS, N-MNIST and large FordA; final state for FordB, Wafer and Earthquakes (tex:646–650). 5 seeds.
  Large-N configs reuse the oscillator parameters from the small-N search (Table 7).
- **What would show it does not hold:** Reproduce the Table 3 numbers with the released configs. The claim fails if
  SHD drops below 89.30 or large FordA below 80.37 (the margins are 0.48 and 1.68 points). Also check whether the
  baselines' published numbers used comparable splits and readouts. Note that HRF-Res is not best on N-MNIST or
  DVS Gesture even as reported.
- **Flags:**
  - `unequal_tuning`: All baseline numbers are taken from other papers (tex:639–641, Table 3), with no shared
    protocol or splits.
  - `selective_reporting`: The readout is chosen per dataset (tex:646–650), and the choice appears to follow the
    test-set readout ablation (Fig. 4, "Test accuracy … for six readout strategies"). The abstract says
    "state-of-the-art", but HRF-Res is below Biswas et al. on N-MNIST (97.13 vs 98.10) and DVS (81.06 vs 85.20).
    The abstract says "ten benchmarks", but only 7 appear in the baseline table. psMNIST and npCIFAR-10 appear
    only against RON, and sMNIST only against LIF-Res and RON.
  - `data_leakage` (*inferred* risk): The readout mode for Table 3 (combined vs final) and SHD's move to N=6,000
    with "only reservoir size and readout mode changed" (tex:1446) are not said to be chosen on the validation
    split. Fig. 4, which motivates the combined readout, reports test accuracy.
  - `paper_code_mismatch` (*inferred*, internal inconsistency): FordA at N=800 is 73.91±0.74 in Table 3 but
    69.72±0.68 in Tables 1 and 2. Table 7 lists no separate FordA N=800 config, so it is unclear which readout or
    config produced 73.91. FordB, Wafer and Earthquakes "share the search space" of FordA, yet they report
    identical selected values for every searched parameter (.2, 1.88, .022, 2.64, .068, 1.76, .95, …, C=1.0)
    except θ_enc (Table 7, tex:1380–1421). This suggests one configuration was reused rather than searched per
    dataset (*inferred*). θ_enc is listed as searched, while the text says it is the only difference.
  - `weak_statistics`: The SHD margin over Deckers et al. (0.48 points) is about the HRF-Res seed std (0.35), and
    the baseline gives no std.

## Risk summary
- **C3, `unstated_cost`:** The energy accounting appears asymmetric. RON's MAC count includes its input projection,
  while HRF-Res's SOP count leaves out its dense analog input projection. On npCIFAR-10 (96 input channels) the
  omitted term is about as large as HRF-Res's entire reported energy and could halve the reduction (*inferred*;
  verify in L1 from the energy code).
- **C2, `unequal_tuning`:** The HRF-Res search budget is never stated, and LIF-Res inherits HRF-Res's selected
  connectivity and input-density values instead of searching them. This matters most on SHD and FordA, where the
  gaps are 10.5 and 2.6 points.
- **C4, `unequal_tuning` / `selective_reporting`:** The SOTA claim rests on copied baseline numbers, readouts chosen
  per dataset (apparently from the test-set ablation), and thin margins (SHD +0.48, FordA +1.68). As reported,
  HRF-Res is not best on N-MNIST or DVS Gesture.
- **C1, `weak_statistics`:** The CKA evidence uses 3 seeds or a single reservoir, the effects are small (the sMNIST
  gap is within noise), and "+322%" is a ratio of tiny values. The checklist's claim of 5 trials everywhere is
  inaccurate.
- **C3/C4, `paper_code_mismatch`:** There are several internal number inconsistencies:
  - psMNIST vs sMNIST RON MACs differ;
  - deterministic MAC counts carry a std;
  - FordA N=800 is 73.91 in Table 3 but 69.72 in Tables 1–2;
  - FordB, Wafer and Earthquakes report identical "searched" configs.

  L1 should resolve each of these against the code.
- **C1, `numerics`:** The sinusoid phase t·Δt in the sweep reaches about 10⁵ over 50,000 steps. A float32 sweep
  could distort the Q-factor and f* estimates (*inferred*; check the dtype in L1).

## Corrections from L1 (2026-12-11)
- C2 `unequal_tuning`: on FordA, LIF-Res does *not* inherit HRF-Res's selected LIF→HRF connectivity. HRF-Res
  selected 1.0, and LIF-Res is fixed at 0.2. The HRF-Res search budget is 100 trials per dataset in the code. See
  `L1_code.md`.
- C4 `paper_code_mismatch`: FordA 73.91 (Table 3) and 69.72 (Tables 1–2) come from two different released configs
  and readouts. This is an undocumented setting, not a transcription error.
- C1 `paper_code_mismatch`: the Table 10 "Full" vs Table 11 0%-washout difference is explained by different sample
  sizes (full test set vs n=500). It is cleared.
