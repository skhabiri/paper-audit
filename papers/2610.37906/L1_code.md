# L1 code audit: Beyond Low-Pass Dynamics: Frequency-Selective Spiking Reservoirs with Resonant Neurons (2610.37906)

## Code
- Source: https://github.com/AuroraMicheli/HRF-Res, commit `a3dfa947110592c3ebdd43c9871034ceafb188dd`
  (2026-10-30, "Add arXiv badge and update citation in README"), found via the paper link (§1, tex:119). One branch
  (`main`), 13 commits, all made between 2026-10-24 and 2026-10-30. Cloned to `papers/2610.37906/code/`. Nothing was run.
- Contents: `hrf_res/{models,data,readout,energy,utils}.py`; `scripts/{train,search,characterise,robustness,make_figures}.py`;
  one YAML per experiment under `configs/{table1,table2,table3,fig4,characterisation,search,robustness}/`. **No
  result files, logs, search outputs or trained artefacts are released.** Search configs exist only for the Table 1
  models, psMNIST, npCIFAR-10, N-MNIST and one shared UCR search (`configs/search/ucr_hrf_res.yaml`, base FordB).
  There is no search config for FordA N=2500, SHD N=6000 or DVS N=4000.
- Paths below are relative to `code/`. "tex:" is `paper/src/neurips_2026_arxiv.tex`.

## Paper vs code
| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| all | HRF-Res model | LIF encoder (τ_enc=20, soft reset) → HRF reservoir, semi-implicit Euler, no reset, refractory threshold τ_ref=0.25 (tex:797–798) | `hrf_res/models.py:27-28,140-158` | yes |
| all | LIF-Res model | Same as HRF-Res, with a LIF reservoir that has log-uniform τ_m and θ_res and soft reset (tex:957–973) | `hrf_res/models.py:185-270`, log-uniform draws at `:209-212` | yes |
| C3 | RON model | "shares the same core design" as HRF-Res, i.e. two populations (tex:562–564) | One population: `x += dt·(tanh(Uu+Wy+b) − γy − εx)` with a single N×N `W` (`hrf_res/models.py:273-308`) | **no** (in the paper's wording; the code follows Ceni et al.) |
| all | Sparse V | Bernoulli mask with probability p_V (tex:800–805) | `hrf_res/models.py:129-136`; W is masked *after* the spectral-radius rescaling (`:117-121`), so ρ is not exact when p_W<1. p_W=1 in every config | yes |
| all | Sparse U | mask with probability ρ_inp, rescaled by 1/√ρ_inp, ≥1 connection per neuron and per channel (tex:807–816) | `hrf_res/models.py:46-63`, applied in `hrf_res/utils.py:28-29` | yes |
| C2 | Readout | sklearn LR, L-BFGS, 2,000 iterations; SHD multinomial, **all others one-vs-rest** (tex:910–916) | `hrf_res/readout.py:41-46`: StandardScaler, then `LogisticRegression(C, solver, max_iter)` with sklearn's default `multi_class` ('auto', i.e. multinomial for lbfgs with >2 classes, sklearn 1.0.2). So sMNIST/psMNIST/npCIFAR/DVS are multinomial, not OvR | **no** (minor) |
| C4 | Readout, N-MNIST | L-BFGS (tex:912) | `solver: liblinear`, `max_iter: 1000` (`configs/table3/nmnist.yaml:21-22`) | **no** |
| C3 | Readout, RON FordA and npCIFAR-10 | 2,000 iterations (tex:913) | `readout_max_iter: 1000` (`configs/table2/forda_ron.yaml:13`, `configs/table2/npcifar10_ron.yaml:13`) | **no** (minor) |
| C2/C3 | Image data split | "standard train/test splits"; 10% stratified validation for search (tex:918–924) | 3,000 MNIST/CIFAR training images are held out with seed 0 and **never used for readout training** (`hrf_res/data.py:36-39,188,192`). The search then takes a further stratified 10% of the remaining 57,000 (`scripts/search.py:79-81`). Readouts are trained on 57k MNIST / 47k CIFAR | partial (not stated) |
| C2 | FordA split | "full provided training partition" (tex:919–920) | `drop_last=True` on FordA train and test (`hrf_res/data.py:99-105`). Train: HRF-Res batch 120 drops 1 of 3,601 series, LIF-Res batch 128 drops 17 (`configs/table1/forda_hrf_res.yaml:18`, `forda_lif_res.yaml:17`). Test: 1,320 = 11×120, so nothing is dropped | partial (negligible) |
| C2 | Seeds | 5 seeds; "The same five seeds are used for HRF-Res and LIF-Res" (tex:927–932) | Trial k uses seed `seed+k` (`scripts/train.py:79-83`). `seed: 42` everywhere **except FordA HRF-Res, which has `seed: 0`** (`configs/table1/forda_hrf_res.yaml:20`), while FordA LIF-Res has `seed: 42` (`configs/table1/forda_lif_res.yaml:19`) | **no** (FordA) |
| C2 | HRF-Res Table 1 configs | Table 6 selected values (tex:1186–1243) | `configs/table1/*_hrf_res.yaml`: every value matches Table 6 up to rounding (e.g. FordA ρ .75 vs .749; DVS ρ_inp .0306 vs .031) | yes |
| C2 | LIF-Res Table 1 configs | Table 5 selected values (tex:1039–1092) | `configs/table1/*_lif_res.yaml`: every value matches Table 5 | yes |
| C2 | Search budget | HRF-Res: "reported in the corresponding table caption" (tex:944–945), but it is not there. LIF-Res: 100 trials, 80 for SHD (tex:976) | `n_configs: 100` for all HRF-Res searches (`configs/search/*_hrf_res.yaml:3`); LIF-Res 100, SHD 80 (`configs/search/shd_lif_res.yaml:3`) | yes (code fills the gap) |
| C2 | Search spaces | HRF-Res searches p_V ∈ {.1,.2,.5,1} and ρ_inp (Table 6); LIF-Res fixes both (Table 5) | HRF-Res space includes `connectivity_lif2hrf` (e.g. `configs/search/forda_hrf_res.yaml:5`) and `input_density` (`configs/search/shd_hrf_res.yaml:5`). LIF-Res spaces have neither (`configs/search/*_lif_res.yaml:4-13`), so the base value is used: FordA LIF-Res p_V=0.2 (`configs/table1/forda_lif_res.yaml:13`), whereas **HRF-Res selected 1.0 on FordA** (`configs/table1/forda_hrf_res.yaml:14`) | matches paper; unequal |
| C2 | LIF-Res SHD Δτ_m range | [3, 50] (tex:1074) | [1, 50] (`configs/search/shd_lif_res.yaml:10`) | **no** (minor) |
| C2 | Sampling rule | Log-uniform for Δt, γ, ε, s_inp, θ_enc, θ_res, ρ_inp (tex:939–942) | Log-uniform iff `lo>0 and hi/lo>=10`, otherwise uniform (`scripts/search.py:40-43`). E.g. sMNIST Δt [.03,.15] is sampled uniformly | partial |
| C2 | Search protocol | single seed per configuration, 10% stratified validation, test never used (tex:922–924, 936–938) | `set_seed(args.seed)` with default 0 for every configuration (`scripts/search.py:53,76`), so all 100 configs share one random draw sequence; `train_test_split(..., stratify=y, random_state=0)` on training features only (`scripts/search.py:80`) | yes |
| C1 | CKA | linear CKA on temporal-mean states, rows normalised; n=500 (DVS 264) (App. B.2) | `scripts/characterise.py:54-89`; `cka_samples: 500` / `264` (`configs/characterisation/*.yaml`). These are the *first* n test samples, because the test loader is unshuffled (`hrf_res/data.py:42`) | yes |
| C1 | Characterisation seeds | 3 seeds (tex:380); Tables 10–11 use one reservoir | `seeds: [42, 43, 44]` (`configs/characterisation/smnist.yaml:4`, etc.); controls use `seeds[0]` (`scripts/characterise.py:193-194`) | yes |
| C1 | Characterised reservoirs | Implied to be the Table 1 models; "each model uses its own independently tuned Δt" (tex:1469–1471) | The characterisation configs have no `connectivity_lif2hrf`/`_lif2res` key, so p_V falls back to the default **1.0** (`hrf_res/models.py:101,196`). Table 1 uses p_V=0.2 for HRF-Res on sMNIST/SHD and for LIF-Res on sMNIST/FordA/SHD. So C1's Q/CKA numbers describe denser reservoirs than the ones classified in Table 1 | **no** |
| C1 | Sweep, DVS | f_min 0.001, T_sweep 50,000 (Table 8, tex:1485) | `f_min: 0.005`, `T: 10000` (`configs/characterisation/dvs_gesture.yaml:9,12`) | **no** |
| C1 | Sweep, others | sMNIST/FordA 0.01–2 Hz, 6,000 steps; SHD 0.001–2 Hz, 50,000 steps (tex:1482–1484) | `configs/characterisation/{smnist,forda}.yaml:7-10`, `shd.yaml:8-11` | yes |
| C1 | Sweep method | sin(2πf·t·Δt); discard first half; DFT; Q = f*/Δf₋₃dB on a log-f interpolation; Q=0 if a crossing is missing (tex:1462–1506) | `scripts/characterise.py:93-139`. The response is read at the single DFT bin nearest f (`:107-108`) | yes |
| C3 | Spiking energy | SOPs = r_HRF·N·T·C_h→l + r_LIF·N·T·C_l→h, × 0.9 pJ (Eq. 9, tex:828–836) | `hrf_res/energy.py:15-24`: only these two recurrent terms. **No term for the input projection U·u_t** | matches Eq. 9 |
| C3 | RON energy | MAC count × 4.6 pJ | `T·(n_inp·N + N²)` MACs (`hrf_res/energy.py:27-30`), so RON's input projection is charged | asymmetric with the row above |
| C3 | State updates | 4N / 2N / 3N MACs per step (tex:845) | `hrf_res/energy.py:12,33-36`; not called by `train.py` | yes |
| C4 | FordA N=2500 | Table 7 (tex:1335–1347) | `configs/table3/forda_2500.yaml` matches (p_V .001, s_inp 2.131, ρ .985, θ_enc 1.211, C .0005, Combined readout) | yes |
| C4 | SHD N=6000 | "all parameters are transferred from the N=3000 search; only reservoir size and readout mode changed" (tex:1446); Table 7 lists γ .036, s_inp .230, ρ 1.16, θ_enc 1.00, θ_res .013, ρ_inp .036, C .01 (tex:1350–1361) | `configs/table3/shd_6000.yaml:6-19`: γ .0585, Δγ .488, ε .0622, ρ 1.217, s_inp .280, θ_enc 1.427, θ_res .0405, ρ_inp .0284, **C .001**. p_V is 1.0, while the N=3000 config has 0.2 (`configs/table1/shd_hrf_res.yaml:14`). θ_res .0405 lies outside the N=3000 search range [.001,.02] (`configs/search/shd_hrf_res.yaml:15`). No search config exists | **no** (almost every value) |
| C4 | DVS N=4000 readout | Combined (Table 7, tex:1365; §4.5 tex:648) | `readout_mode: mean` (`configs/table3/dvs_gesture_4000.yaml:19`); other values match Table 7 | **no** |
| C4 | Wafer readout | Final (Table 7 tex:1395; §4.5 tex:649) | `readout_mode: rms_std_final` (`configs/table3/wafer.yaml:16`) | **no** |
| C4 | FordB / Earthquakes | Final; θ_enc 1.0 / 0.2 (tex:1380–1422, 1447) | `configs/table3/fordb.yaml:12,16`, `earthquakes.yaml:12,16` | yes |
| C4 | FordA N=800 (73.91) | No row in Table 7; Tables 1–2 give 69.72 | `configs/table3/forda_800.yaml`: the **FordB/UCR config** (Δt .2, γ 1.88, …) with θ_enc 0.05 and the Combined readout (`:12,16`). It is not the Table 1 FordA config | explains the number; undocumented |
| C4 | N-MNIST | Table 7: Δt .109, γ .109, ε .021, Δγ .362, Δε .083 listed as fixed (tex:1425–1436) | `configs/table3/nmnist.yaml:5-9` matches. The search (`configs/search/nmnist_hrf_res.yaml:4-11`) leaves these out; where they come from is not stated | yes (source undocumented) |
| C4 | Fig. 4 readout ablation | Same HRF-Res models as Table 1 (implied by §4.3) | FordA: p_V 0.2 and seed 42 (`configs/fig4/forda.yaml:14,20`) vs 1.0 and seed 0 in Table 1. DVS: p_V 0.2 (`configs/fig4/dvs_gesture.yaml:14`) vs 1.0. Evaluation is on the **test** set (`scripts/train.py:34-38`) | **no** (FordA, DVS) |
| C3 | RON hyperparameters | "hyperparameters reported in the original paper" (tex:564–565) | Only `smnist_ron.yaml:1` and `psmnist_ron.yaml:1` cite Ceni et al. in their comments. FordA (`dt .2, ε 5±5`) and npCIFAR-10 (`ρ 9.0`) have no source note (`configs/table2/forda_ron.yaml`, `npcifar10_ron.yaml`) | open (check against Ceni et al.) |

## Flags
- **`weak_statistics`** (C1): confirmed. Q and CKA use 3 seeds (`configs/characterisation/*.yaml`, `seeds: [42, 43, 44]`).
  The CKA controls (Tables 10–11) use `seeds[0]` only (`scripts/characterise.py:193-194`). The checklist's "5 trials
  everywhere" is wrong for C1.
- **`numerics`** (C1): confirmed float32, impact probably negligible (*inferred*). The time vector and the sinusoid
  are float32 (`scripts/characterise.py:96,99`). For SHD HRF-Res the phase reaches 2π·2·50,000·0.223 ≈ 1.4×10⁵ rad.
  The float32 spacing there is 1/64 rad, so the rounding error is ≲0.01 rad, which perturbs power by ~10⁻⁴ relative.
  That is far below the factor-2 −3 dB threshold. L2 can confirm cheaply with a float64 sweep on one seed.
- **`paper_code_mismatch`, Hann vs no window** (C1): cleared as an inconsistency, open as a sensitivity question.
  Both variants come from the same code (`scripts/characterise.py:102-106`, flag `--hann`), so the different numbers
  are not a transcription error. However, the response is read at the DFT bin nearest f with no window
  (`:107-108`), and the bin spacing is coarse at the low end. For sMNIST LIF-Res, Δf = 1/(3000·0.034) = 0.0098 Hz,
  so the two lowest sweep frequencies (0.010 and 0.012 Hz) read the same bin. Leakage then shapes the response
  curve. Under Hann the LIF-Res resonant fraction more than halves on SHD/DVS (Table 9). This suggests that part of
  LIF-Res's non-zero "resonant" fraction is a leakage artefact; the HRF-vs-LIF direction is unaffected (*inferred*).
- **`paper_code_mismatch`, Table 10 "Full" vs Table 11 0% washout** (C1): cleared. "Full" uses the whole test set
  (`scripts/characterise.py:198`, no `max_samples`). The washout control uses the first `cka_samples` = 500
  (`:209-210`). Different n explains .0263 vs .0399.
- **`paper_code_mismatch`, characterised reservoirs ≠ classified reservoirs** (C1, new): confirmed. The
  characterisation configs omit p_V, so `connectivity_lif2hrf` defaults to 1.0 (`hrf_res/models.py:101,196`). Table 1
  uses 0.2 for 5 of the 8 models. In addition, the DVS sweep uses f_min 0.005 and T 10,000
  (`configs/characterisation/dvs_gesture.yaml:9,12`) against Table 8's 0.001 and 50,000. The DVS HRF-Res Nyquist
  frequency, 1/(2·0.259) = 1.93 Hz, is below f_max = 2 Hz.
- **Measurement caveat** (C1): confirmed. Each model is swept in its own Δt units (`scripts/characterise.py:181`), so
  the per-step frequency range differs between HRF-Res and LIF-Res, as the paper says (tex:1507–1510).
- **`unequal_tuning`, search budget** (C2): partly cleared. The code gives 100 trials for every HRF-Res search
  (`configs/search/*_hrf_res.yaml:3`), the same as LIF-Res (80 on SHD, `configs/search/shd_lif_res.yaml:3`). The paper
  still never states it.
- **`unequal_tuning`, search space** (C2): confirmed, and worse than L0 thought on FordA. HRF-Res searches p_V and ρ_inp;
  LIF-Res inherits fixed values (`configs/search/*_lif_res.yaml` have no such keys). On FordA, LIF-Res is fixed at
  p_V = 0.2 (`configs/table1/forda_lif_res.yaml:13`), whereas HRF-Res's search picked 1.0
  (`configs/table1/forda_hrf_res.yaml:14`). So LIF-Res did not even inherit HRF-Res's choice there. The ranges also
  differ (e.g. FordA Δt [.005,.5] vs [.02,.3]).
- **`weak_statistics`, unpaired seeds** (C2, new): confirmed on FordA. HRF-Res uses seeds 0–4
  (`configs/table1/forda_hrf_res.yaml:20`), LIF-Res uses 42–46 (`configs/table1/forda_lif_res.yaml:19`). This
  contradicts tex:932. The other three datasets use 42–46 for both. Configurations were chosen on one seed (seed 0,
  `scripts/search.py:53,76`). The FordA gap (+2.57 ± ~0.7) has no paired test, and on FordA none is possible as
  released.
- **`selective_reporting`** (C2): stays as in L0. This is a text issue; the code has nothing to add.
- **`unstated_cost`** (C3): confirmed. `spiking_energy` charges only the recurrent W and V synapses
  (`hrf_res/energy.py:15-24`). `dense_energy` charges RON's input projection n_inp·N per step
  (`hrf_res/energy.py:27-30`). HRF-Res's U·u_t is a dense analog MAC on sMNIST, psMNIST, FordA and npCIFAR-10
  (`hrf_res/models.py:146`), and it is never counted. *Inferred* arithmetic, using Table 2/4 numbers:
  - sMNIST/psMNIST: 800·784 = 6.3×10⁵ MACs ≈ 2.9×10⁻⁶ J, about 2% of HRF-Res energy.
  - FordA: about 2%.
  - npCIFAR-10: 800·96·1000 = 7.68×10⁷ MACs ≈ 3.53×10⁻⁴ J, about the size of the whole reported HRF-Res energy
    (3.45×10⁻⁴ J). The reduction falls from 9.6× to about 4.7× (4.6× with state updates). It stays below 9× even if
    U were charged as ACs (≈8.0×).

  So the "9–19×" lower bound does not survive symmetric accounting.
- **`paper_code_mismatch`, RON energy numbers** (C3): confirmed. `dense_energy` is deterministic, so the code gives a
  RON energy std of exactly 0 (`scripts/train.py:40-41,52`), yet Table 2 reports ±0.44–0.99. It also gives identical
  MACs for sMNIST and psMNIST: 784·(800+640,000) = 5.024×10⁸ (`hrf_res/data.py:190`, `hrf_res/energy.py:29`), yet
  Table 2 has 4.921×10⁸ for psMNIST. The released code cannot produce the RON energy column as printed. The RON model
  itself is single-population (`hrf_res/models.py:273-308`), which matches the N² MAC count, so the paper's
  "same core design" wording (tex:562–564) is what is wrong.
- **`unequal_tuning`, RON** (C3): open. RON configs claim Ceni et al.'s settings for sMNIST/psMNIST only
  (`configs/table2/smnist_ron.yaml:1`, `psmnist_ron.yaml:1`). FordA and npCIFAR-10 carry no provenance, and their
  readout uses 1,000 iterations (`:13`). L2 should compare all four against the RON paper.
- **`hardware_dependence`** (C3): confirmed as a text issue. The constants are hard-coded at 45 nm
  (`hrf_res/energy.py:8-9`).
- **`unequal_tuning`, copied baselines** (C4): confirmed. No baseline code is in the repository, so every baseline
  number is copied from another paper.
- **`selective_reporting` / `data_leakage`, readout choice and large-N configs** (C4): confirmed risk, still open.
  - The readout ablation evaluates on test data (`scripts/train.py:34-38`, `configs/fig4/*`). Readout modes in Table 3
    vary by dataset in ways the paper does not describe. DVS N=4000 uses `mean`, not Combined
    (`configs/table3/dvs_gesture_4000.yaml:19`). Wafer uses Combined, not Final (`configs/table3/wafer.yaml:16`).
    FordA N=800 uses Combined on the FordB config (`configs/table3/forda_800.yaml:16`).
  - No search config exists for FordA N=2500, SHD N=6000 or DVS N=4000, so nothing shows they were selected on
    validation data.
  - SHD N=6000 (the SOTA row, +0.48 over Deckers) uses parameters that differ from both the N=3000 config and from
    Table 7 (`configs/table3/shd_6000.yaml:6-19`). One of them (θ_res .0405) lies outside the N=3000 search range.
    This contradicts tex:1446 and points to undocumented tuning.
- **`paper_code_mismatch`, FordA 73.91 vs 69.72** (C4): cleared as an error, confirmed as undocumented. The two numbers
  come from different configs and readouts (`configs/table3/forda_800.yaml` vs `configs/table1/forda_hrf_res.yaml`).
- **`paper_code_mismatch`, identical FordB/Wafer/Earthquakes configs** (C4): confirmed. There is one shared search
  with FordB as base (`configs/search/ucr_hrf_res.yaml:2`). Wafer and Earthquakes reuse its result with θ_enc set by
  hand (`configs/table3/wafer.yaml:12`, `earthquakes.yaml:12`). Table 7 nevertheless prints each as searched.
- **`paper_code_mismatch`, readout details** (C2–C4, new, minor):
  - sklearn LR is multinomial, not one-vs-rest (`hrf_res/readout.py:43`).
  - N-MNIST uses liblinear (`configs/table3/nmnist.yaml:21`).
  - 3,000 MNIST/CIFAR training images are never used for training (`hrf_res/data.py:38-39`).
- **`code_elsewhere`**: cleared. The code is at the link given in the paper.
- **`weak_baseline`**: cleared for LIF-Res. It shares the encoder, U/V/W initialisation, readout and data pipeline
  with HRF-Res (`hrf_res/models.py:214-233` vs `:117-136`).

## For L2
- Environment:
  - Authors' versions: Python 3.7, torch 1.7.0, torchvision 0.8.1, numpy 1.21.6, scipy 1.7.3, scikit-learn 1.0.2,
    tonic 1.6.0, h5py (not pinned) (`requirements.txt:1-9`, README).
  - torch 1.7 has no wheels for macOS arm64 or Python ≥3.9. Plan a uv project in `work/` with Python 3.10,
    torch 1.13.1, torchvision 0.14.1, scikit-learn 1.0.2, numpy 1.21.6, tonic 1.6.0 and h5py, and record the
    deviation. Keep scikit-learn at 1.0.2: the `multi_class` default changed later.
  - Note that the reservoir draw depends on the torch RNG and on the device (`hrf_res/models.py:18-19`; W is drawn
    on CPU, V on `device`). Exact per-seed reservoirs from the paper cannot be matched across torch versions or
    CPU/GPU, only their distribution.
- Hardware: the paper used one A100 40 GB (tex:948), at ~10 s per sMNIST trial and ~15 min per N-MNIST trial. The
  code runs on CPU (`--cpu`, `scripts/train.py:62`), but the per-timestep Python loop
  (`hrf_res/models.py:170-176`) makes CPU runs slow. The local machine's specs were not checked (the command needed
  approval).
- Data:
  - MNIST and CIFAR-10 download automatically through torchvision.
  - FordA (and FordB, Wafer, Earthquakes) come from the UCR archive as `.tsv`, under `data/<Name>/`.
  - SHD: `shd_train.h5.gz` and `shd_test.h5.gz` from zenkelab.org, unzipped to `data/SHD/`, roughly 0.5 GB.
  - DVS Gesture and N-MNIST download through tonic (DVS is several GB).
- Command for each headline number (from `code/`, with `--data_dir ../work/data --out_dir ../work/outputs`, logged to
  `logs/`). JSON summaries go to `outputs/<folder>/<config>.json`.
  - C2 (Table 1): `python scripts/train.py configs/table1/{smnist,forda,shd,dvs_gesture}_{hrf_res,lif_res}.yaml`
    (8 runs × 5 seeds).
  - C3 (Table 2): `configs/table2/{smnist,psmnist,forda,npcifar10}_ron.yaml`, `configs/table2/{psmnist,npcifar10}_hrf_res.yaml`,
    and the sMNIST/FordA HRF-Res runs from Table 1. The energy is in `energy_J_mean`. The input-projection term must
    be computed separately in a wrapper in `work/`, without editing `code/`.
  - C1 (Figs. 2–3, Tables 9–11): `python scripts/characterise.py configs/characterisation/{smnist,forda,shd,dvs_gesture}.yaml`,
    then add `--hann`, then `--skip sweep --cka_sizes 100 200 500 1000 0 --washout 0 0.1 0.25 0.5`.
  - C4 (Table 3): `python scripts/train.py configs/table3/{shd_6000,forda_2500,forda_800,fordb,wafer,earthquakes,dvs_gesture_4000,nmnist}.yaml`.
- Estimated cost (*inferred* from the FLOP counts of the step loop; GPU figures are scaled from tex:949):
  - Table 1 needs about 1.5×10¹⁴ FLOP per 5-seed sMNIST model and about 10¹⁴ per SHD model. That is roughly 10–25
    CPU-hours for all 8 models, or about 1 A100-hour.
  - Table 2 needs about 5–10 more CPU-hours.
  - C1 characterisation is cheap except the SHD sweep (30 frequencies × 50k steps × N=3000 × 3 seeds × 2 models),
    about 1–3 CPU-hours.
  - Table 3 large-N runs (SHD 6000, N-MNIST 3600) need roughly 5–15 GPU-hours, or several CPU-days.
  - Re-running any search costs about 100× one trial and is out of scope for L2.

## Suggested next step
- **C3 deserves L2 first, and it is the cheapest.** The energy code confirms asymmetric accounting: RON's input
  projection is charged, HRF-Res's is not. Arithmetic alone puts npCIFAR-10 at about 4.7×, against the abstract's
  "9–19×". Reproduce Table 2 accuracy and firing rates for HRF-Res on npCIFAR-10 and psMNIST, plus RON at
  N=800, then recompute energy with a symmetric input term. The code also cannot produce the printed RON energy stds
  or the psMNIST MAC count, so L2 should report what the code gives.
- **C2 is the main scientific claim, and the configs are complete.** Reproduce Table 1 for all 8 models with 5 seeds.
  Then, in L3, rerun FordA LIF-Res with paired seeds (42–46 for both models) and with p_V searched or set to 1.0 like
  HRF-Res. Consider the same for SHD (p_V and ρ_inp), where the gap is 10.5 points. sMNIST (+26.6) is large enough
  that tuning parity is unlikely to close it. FordA (+2.6) is the fragile one.
- **C1:** rerun the characterisation with the *Table 1* p_V values and the Table 8 DVS sweep settings, over ≥5
  seeds, with and without Hann. The float32 issue is low priority.
- **C4 is the weakest by code provenance.** The SHD N=6000 config that carries the SOTA margin over Deckers et al.
  matches neither the paper's Table 7 nor its "only size and readout changed" statement, and there is no search
  config. Reproducing 89.78 with the released config is worth one GPU run. The claim itself cannot be cleared by
  reproduction, because selection on test data cannot be ruled out from the released material. Asking the authors
  for the SHD-6000 / DVS-4000 / FordA-2500 search logs would settle it.
- Corrections to L0, also to be noted in `L0_read.md`:
  - FordA LIF-Res does not inherit HRF-Res's p_V. HRF-Res chose 1.0 and LIF-Res was fixed at 0.2.
  - The HRF-Res search budget is 100 trials per the code.
  - The FordA 73.91 vs 69.72 inconsistency comes from two different configs, not from an error.
