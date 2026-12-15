# L1 code audit: Layerwise LQR for Geometry-Aware Optimization of Deep Networks (2605.04230)

No experiments were run at this level. All `file:line` references are to `papers/2605.04230/code/` at the pinned
commit d2c62b3. Paper references are to `paper/src/cam_ready.tex` (camera-ready), given as tex line numbers.

## Code
- Source: https://github.com/SimonDufLab/LLQR, commit d2c62b344ff067fc0e4f6d10f389d1d7e0f6e246 (branch `main`,
  the only branch; 248 commits), found via paper link ("Implementation is available at:
  github.com/SimonDufLab/LLQR", abstract, tex line 151). The clone was already in place from L0 (`paper/SOURCE.txt`).
- The repository also serves a second paper ("Navigating Potholes with Geometry-Aware Sharpness Minimization",
  arXiv 2605.16134; `README.md`). Its SAM modes are off for this paper's runs (`sam_mode: null`, `configs/default.yaml:76`).
- No result-aggregation, plotting or sweep-launch scripts are released. `scripts/` holds only the IWSLT14 data-prep
  script, and the README points to Aim logs. How the reported tables were computed from the logged curves (final or
  best checkpoint, which seeds) is not in the code.

## Code version
- Paper date: 2026-05-05 (arXiv v1, submitted Tue 5 May 2026 19:16 UTC, from the arXiv abs page). v2 (the camera-ready
  read at L0) is dated 2026-11-25. The paper gives no separate date for its experiments. Pinned commit date:
  2026-05-27 (d2c62b3, merge of PR #148).
- Commits after 2026-05-05 (`git log --since=2026-05-05`), each diff read:
  - 57c9173, 2026-05-11, "Add optimized EKFAC variant pullbacks": in `EKFACBlock` (the `e-kfac` structure used by
    C1-C3) it moves the existing pullback math into a static helper `_ekfac_effective_diag_pullback`. The formulas are
    unchanged: `z = (d_eff * x_hat.reshape(-1)).reshape(...)` becomes `d_eff.reshape(...) * x_hat`, which is the same
    elementwise product. The rest adds fast pullbacks for the Separable/PSD E-KFAC variants, which no claim uses.
    **No change to a claim's computation.**
  - fa9c43f, 2026-05-11, "Add perturbation rho scheduler support": SAM `perturbation_rho` scheduling only. On the
    no-SAM path the new argument is discarded (`del perturbation_rho` in `_build_no_sam_train_step`,
    `lqr_optimizer/_src/utils/sam_mode_handlers.py`). **No change to a claim's computation.**
  - 4399d3e, b1aedd4, 705207a, 00f7352, 9da4a67 (2026-05-26/27): README/REPRODUCTION docs, an IWSLT data-prep
    script and a renamed quick-test preset. No training code changes.
  - Later commits that change code a claim depends on: **none**.
- Paper-era commit: **same as pinned**. No later commit changes a claim's code, so `code_version` is not flagged.
  The last commit before 2026-05-05 is 402bca0 (2026-04-29), for reference.
- Caveat (C4): the GPT-3 Small/WikiText-103 + AdamW/Muon experiment is a camera-ready addition (`\crtext{...}`,
  tex lines 1259-1280, 2631-2640). Its code is not in this repository at any commit (see the `code_elsewhere` flag),
  so dating it is moot.

## Paper vs code
"Default" means `configs/default.yaml`. The CIFAR-100 preset is `configs/experiment/resnet18-cifar100.yaml` (R18).
"Doc cmd" means the non-SAM command in `REPRODUCTION.md` ("LLQR Paper Runs Without SAM"), which overrides only
`sam_mode=null use_preconditioner=true divergence=<ngd|newton> ema_decay=<0.95|0.9>`.

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C1 | Architecture | ResNet-18 | `architecture: resnet18` (R18:4) → `create_resnet18` (`lqr_optimizer/_src/models/resnet.py:341`); 3x3 stem per commit 9604a8b | Yes |
| C1 | Data / split | CIFAR-100; no validation split described | TFDS `cifar100` train split (50k) for training; evaluation on the TFDS **test** split (`lqr_optimizer/_src/utils/utils.py:971`), logged as "test accuracy" (`run.py:842`). No validation split exists. | Yes (and confirms the leakage path, see Flags) |
| C1 | Augmentation | flips, 4-px pad crop, normalization, Cutout | reflect-pad 4, random crop 32, flip, Cutout 16x16 with p=0.5 (`utils.py:1073-1080`, `742-765`); normalization (`utils.py:1091`) | Yes (Cutout p=0.5 and size 16 are not stated in the paper) |
| C1 | Epochs, batch | 200 epochs, BS 128 | `total_epochs: 200` (R18:16), `batch_size: 128` (R18:11) | Yes |
| C1 | Optimizer | SGDM lr 0.05, momentum 0.9, cosine | `polyak` = `optax.sgd(lr, momentum)` (R18:12-14; `utils.py:483-484`); cosine to 0 over 200 epochs, per step (`configs/lr_scheduler/cosine_annealing.yaml`; `utils.py:2213-2252`) | Yes |
| C1 | Weight decay | "$10^{-3}$" (tex 2596) | `weight_decay: 5e-4` (R18:15), coupled via `optax.add_decayed_weights` before SGD (`run.py:375-376`) | **No.** Preset is 5e-4; paper says 1e-3. 5e-4 is the paper's value for the AdamW and CIFAR-10 variants (tex 2602, 2605). |
| C1 | Block structure | E-KFAC | default `block_structure: diagonal` (default:56); R18 and doc cmd do not override; `e-kfac` → `EKFACBlock` (`lqr_optimizer/_src/preconditioner.py:52`) | **No** unless `block_structure=e-kfac` is passed |
| C1 | Divergence, EMA β | NGD, β = 0.95 | doc cmd passes `divergence=ngd ema_decay=0.95`; EMA `old*β + new*(1-β)` (`lqr_optimizer/_src/block_matrices_approx/block_structures.py:10-11, 36-38`), applied once per refit (`preconditioner.py:1389-1391`, `2192-2195`) | Yes with doc cmd (default β is 0.0, default:69) |
| C1 | Inner steps | 25 SGDM steps (tex 2613) | default `precond_steps: 50` (default:41); not overridden by R18 or doc cmd | **No** unless `precond_steps=25`. The paper's own sweep gives 50 steps as −0.09 vs SGDM (Table 7a). |
| C1 | Inner LR, momentum | 0.005, 0.9, constant | default `precond_lr: 0.001` (default:43); solver `momentum` = `optax.sgd(lr, momentum=cfg.momentum)` = 0.9 (default:44; `utils.py:514-515`) | **LR no** unless `precond_lr=0.005`; momentum yes |
| C1 | Refit period | every 500 CIFAR iterations | default `update_preconditioner_every: 1000` (default:37); not overridden | **No** unless `update_preconditioner_every=500` |
| C1 | U reset to I before each refit | Alg. 1 line 5; App. E: "reinitializing $\mU$ to the identity at each inner-loop update" (tex 2385) | default `warm_start_precond: true` (default:66) → inner solve starts from the current (EMA'd) U (`preconditioner.py:2103-2104`); reset only if false (`preconditioner.py:2105-2106`) | **No** unless `warm_start_precond=false`. The paper says warm starting "led to less stable training and weaker final performance" (tex 2385). |
| C1 | Damping | 0 | `damping: 0.0` (default:68) | Yes |
| C1 | Inner-loop batch | "the full minibatch" | `precond_batch_size: 128` (R18:22), drawn by `next(dataloader)` from the **training** iterator (`preconditioner.py:252-262`) | Yes (see `weak_statistics` on data order) |
| C1 | Unstated extras | not mentioned | inner-loop gradient clipping by group norm 5.0 (`precond_clip_norm`, default:46; `utils.py:508-509`); NaN→1.0 safeguard on U (`preconditioner.py:1819`); diagonal/scalar blocks clipped at 1e-8 (not E-KFAC, `preconditioner.py:2201-2203`) | Unstated in paper |
| C1 | Seeds | five seeds (Fig. 5); "identical random seeds across optimizers" | `init_key` changes only the weight init (`run.py:361`). Data shuffle uses fixed seed 0 (`utils.py:1036`), dropout key fixed at `rng_seed: 123` (R18:20), augmentation ops unseeded (`utils.py:749, 765, 1076-1077`). No seed list is in the repo. | Partial: "seed" = init only |
| C1 | Metric | "Top-1 Acc.", final or best unstated | test accuracy every 2000 steps (R18:17; `run.py:694-698, 841-845`). Last evaluation is at step 78,000 of 78,125 updates (`utils.py:738`; `run.py:49, 54, 863`). The weights after the final 125 updates (LR ≈ 3e-7 by then) are never evaluated. No best/final selection in code. | Open: selection is done outside the code |
| C1 | Time ratio ×1.32 | L40S | elapsed time includes evaluations and per-refit preconditioner statistics, marked in the code "Remove below when timing against non-2nd order methods" (`run.py:895-901`) | Open (see flags) |
| C2 | Architecture, data | ResNet-50, ImageNet, eval on val | `resnet50-imagenet.yaml:4-5`; TFDS `imagenet2012` validation split (`utils.py:888`) | Yes |
| C2 | Epochs, BS, LR, wd, LS | 100, 256, 0.1, 1e-4, 0.1 | `resnet50-imagenet.yaml:11-17` | Yes |
| C2 | LR schedule | warmup then piecewise decay | 5% linear warmup, ×0.1 at epochs 30/70/90 (`configs/lr_scheduler/warmup_piecewise_decay.yaml`; `utils.py:2360-2382`) | Yes (decay epochs not stated in paper) |
| C2 | Augmentation | random 224 crops of images resized to 256x256, flip; center crop at eval | train images resized to 480x480 **or** 256x256 with p=0.5 each, then random 224 crop and flip (`utils.py:770-794`); eval 256 then center 224 (`utils.py:797-800`) | **Partial**: the 480 branch is not in the paper |
| C2 | Refit period, inner batch | 1500 iterations | `update_preconditioner_every: 1500`, `precond_batch_size: 256` (`resnet50-imagenet.yaml:23-24`) | Yes |
| C2 | Structure, inner steps, inner LR, reset | E-KFAC (headline), 25, 0.005, reset to I | defaults: diagonal, 50, 0.001, warm start (default:56, 41, 43, 66); not overridden by the preset or doc cmd | **No** unless overridden (same four as C1) |
| C2 | Eval coverage | 50,000 val images | val batches use `drop_remainder=True` (`utils.py:954`) and the loop runs until `seen >= 50000` (`utils.py:1190`), so each evaluation covers 50,176 images with the first 256 counted twice, and later evaluations start offset | Minor (<0.5% of images double-counted) |
| C3 | Model, optimizer | Fairseq IWSLT Transformer, AdamW 5e-4, betas (0.9, 0.98), wd 1e-4, dropout 0.3, LS 0.1, inverse-sqrt | `transformer-iwslt14-de-en.yaml:4, 14-19, 27-28`; inverse-sqrt with 4000 warmup (`configs/lr_scheduler/inverse_sqrt.yaml`; `utils.py:2385-2402`) | Yes |
| C3 | Training length, tokens/batch | not stated | `total_epochs: 133` (`:18`), `max_tokens: 16384` (`:30`) | Unstated in paper |
| C3 | Refit period | every 250 iterations (tex 2627) | `update_preconditioner_every: 1000` (`transformer-iwslt14-de-en.yaml:33`) | **No** |
| C3 | EMA | constant 0.925 | doc cmd passes `ema_decay=0.925` with constant scheduler (`:8`). A second preset, `transformer-iwslt14-de-en-ema-cosine0925.yaml`, anneals β from 0.8 (`:25`) up to 0.925 (`configs/ema_scheduler/cosine_annealing.yaml`) | Doc cmd yes; it is unclear which preset produced Table 3 |
| C3 | Structure, inner steps, LR, reset | E-KFAC, 25, 0.005, reset | defaults diagonal / 50 / 0.001 / warm start; not overridden | **No** unless overridden |
| C3 | BLEU split and checkpoint | not stated; beam 5, 1.2·src+10, BPE removal, Moses detok | BLEU on the **valid** split only (`lqr_optimizer/_src/utils/dataloaders/iwslt14_de_en.py:652-655, 682`; `run.py:749`), full BLEU every 15k steps and at end (`:43`), best-valid-BLEU checkpoint kept (`run.py:792-821`); beam/len/BPE/detok match (`:45-50`). A test-split loader exists (`iwslt14_de_en.py:775`) but `run.py` never calls it. | Partial: decoding matches; split/selection open |
| C3 | Seeds / data order | "five seeds", matched | train shuffle RNG is `np.random.default_rng()` with no seed (`iwslt14_de_en.py:657`), so data order differs on every run | Partial |
| C4 | Model | 291M GPT-3 Small, 12×768, tied embeddings, seq 512, BF16 | preset `gpt2small-wikitext103.yaml`: `target_len: 1024` (`configs/dataset/wikitext103.yaml:8`), no BF16 anywhere in the repo | **No** |
| C4 | Optimizers | AdamW and Muon, peak 5e-4, inverse-sqrt, wd 0.01 | preset uses `polyak` SGD lr 0.01, warmup-cosine, wd 1e-4 (`gpt2small-wikitext103.yaml:6, 14-17`). **Muon does not exist in the repo** (no match for "muon" in code, configs or commit history, apart from an unrelated conv-normalization commit). | **No: the reported setup is not in the code** |
| C4 | LLQR | E-KFAC with diagonal vocabulary factor, refit every 200, 25 steps, inner batch one 512-token sequence, EMA 0.6/0.4 | preset: `block_structure: diagonal`, refit every 50, `precond_batch_size: 32` (`gpt2small-wikitext103.yaml:24-26`). An `e-kfac-gpt` block exists (`preconditioner.py:53`). | **No** |
| C5 | Tasks, split | 5 mod-97 tasks, 60/40 | `frac_train=0.6, p=97` (`utils.py:844-849`); fixed split seed 0 (`lqr_optimizer/_src/utils/grokking_dataset.py:38`) | Yes |
| C5 | Model | Transformer (unspecified) | 2-layer, hidden 128, 4 heads, MLP 512 (`lqr_optimizer/_src/models/grok_model.py:108-137`) | Not checkable against the paper |
| C5 | Optimizer | AdamW lr 1e-3, β2 0.98, no wd, BS 512 | `adamw_b2-98`, wd 0, BS 512, lr 1e-3 (`configs/experiment/grokking.yaml:11-15`; `utils.py:497-498`) | Yes |
| C5 | Stopping | train until test acc ≥ 95% | fixed `total_epochs: 6050` (`grokking.yaml:16`); no stopping rule; steps-to-95% must come from logged curves | Partial |
| C5 | LLQR | K-FAC and diagonal, diag inner LR 0.01, EMA in [0.65, 0.8] per task | preset: default structure (diagonal), default β 0, refit every 2500 (`grokking.yaml:25`); per-task EMA values not in the repo | **No / not released** |

## Flags
- **`paper_code_mismatch`** (C1, C2, C3): **confirmed.** The released presets plus the documented command do not
  give the paper's LLQR configuration. Following `REPRODUCTION.md` as written gives a diagonal preconditioner
  (default:56), 50 inner steps (default:41), inner LR 0.001 (default:43), refit every 1000 steps (default:37) and
  a warm-started U (default:66). The paper states E-KFAC, 25 steps, 0.005, every 500 steps (C1) and reset to I
  (tex 2385, 2613). C1 also has the baseline-relevant weight decay at 5e-4 (R18:15) where the paper says 1e-3
  (tex 2596). C3's refit period is 1000 (`transformer-iwslt14-de-en.yaml:33`) where the paper says 250 (tex 2627).
  Every paper value can be set by a Hydra override, so this is a documentation/preset gap, not missing
  functionality. It matters because the paper's own sweeps show the C1 gain is sensitive to these knobs:
  50 inner steps gives −0.09 vs SGDM (Table 7a), and warm start is said to be worse. A reproduction from the docs
  would therefore not test the reported setting. L2 must pass all of these overrides explicitly.
- **`data_leakage`** (C1): **confirmed in code.** CIFAR-100 has no validation split: training uses the TFDS train
  split and the only evaluation is on the TFDS test split (`utils.py:971`; `run.py:841-842`). The App. E sweeps
  (Tables 6-8), whose nominal cells were picked as the reported setting, can only have been scored on test accuracy.
  Best vs final epoch is **open**: the code logs a test curve (39 points, every 2000 steps) and the selection is made
  outside the released code. App. D's ablation uses "mean per-seed best test accuracy" (tex 2250), so L2 records both.
- **`data_leakage`** (C2): **confirmed, weak.** ImageNet's only evaluation split is the validation set
  (`utils.py:888`), and the paper says the hyperparameters "worked best" on ImageNet (tex 1162). The selection was
  among a few LLQR variants, which limits the leak.
- **`data_leakage`** (C3): **partly confirmed.** All BLEU in the code is on the IWSLT14 *valid* split, and the
  checkpoint is chosen by best valid BLEU (`run.py:792-821`). If Table 3 reports valid BLEU, it is a best-checkpoint
  number on the selection split, and β = 0.925 (the one LLQR knob tuned for IWSLT) was presumably chosen on it too
  (*inferred*). If it reports test BLEU, that evaluation is not in the released code. **Open**: which split Table 3
  uses.
- **`data_leakage` / `selective_reporting`** (C4): **cannot be checked.** The code for C4 is not released (see
  `code_elsewhere`). The paper itself states validation-perplexity selection and best-checkpoint reporting (tex 2638, 2640).
- **`unequal_tuning`** (C1-C5): **open, partly confirmed.** The repo has no baseline sweep configs or scripts; the
  baseline is the same preset with LLQR off. Two of the paper's own statements show LLQR-only tuning: the IWSLT EMA
  (tex 2627) and the grokking per-task EMA (tex 2620). The repo also holds a second IWSLT preset annealing β 0.8→0.925
  (`transformer-iwslt14-de-en-ema-cosine0925.yaml:8, 25`), evidence of further LLQR-side exploration on IWSLT. For
  C1 the paper says only "carefully tuned"; the preset's wd 5e-4 differing from the paper's 1e-3 suggests the
  baseline wd was changed at some point, but whether it was swept is unknown.
- **`weak_statistics`** (C1, C3): **confirmed, with a new detail.** "Seeds" vary only the weight init (`run.py:361`
  `PRNGKey(cfg.init_key)`). Two further problems:
  1. The LLQR run draws its refit minibatch from the same training iterator (`preconditioner.py:254-261`; called from
     `run.py:883`), so after the first refit its data order is shifted relative to the SGDM run with the same seed.
  2. CIFAR augmentations are unseeded TF ops (`utils.py:749, 765, 1076-1077`), and the IWSLT shuffle is unseeded
     (`iwslt14_de_en.py:657`).

  So the "matched seeds" pair runs only by initialization; differences are not paired in data order or augmentation.
  Seed lists are not in the repo. The error bars are standard errors (paper).
- **`unstated_cost`** (C1, C3): **confirmed.** At equal epochs LLQR also consumes one extra minibatch per refit for
  the inner loop and runs 25 extra forward/backward-like passes (`preconditioner.py:1817`, `2049`). No equal-time
  baseline config exists. A related timing detail: per-step application of U runs even when
  `use_preconditioner=false` (`run.py:607`, `936`). If the baseline was run as `use_preconditioner=false` with
  `block_structure=e-kfac`, the baseline time includes identity E-KFAC products and the ×1.32 / ×1.16 ratios would
  be understated (*inferred*; how the baseline was launched is not documented).
- **`hardware_dependence`** (C1-C4): **confirmed, unchanged.** Time ratios come from wall-clock tracking that
  includes evaluation and per-refit statistics (`run.py:895-901`, comment "Remove below when timing against non-2nd
  order methods"). The code is single-device JAX with no `pmap`/sharding and no bf16 (no matches in `*.py`).
- **`selective_reporting`** (C1, C2): **open.** The bold cells are the best of 4-6 LLQR variants; the variants are
  launched by the doc sweeps (`ngd 0.95`, `newton 0.9`, REPRODUCTION.md). The code adds nothing here.
- **`weak_baseline`** (C5): **confirmed.** `weight_decay: 0` for the AdamW baseline (`grokking.yaml:15`), as the
  paper states.
- **`code_elsewhere`** (C4, new): **confirmed.** The WikiText-103 GPT-3 Small runs with AdamW/Muon (Table 5) have no
  matching code: no Muon optimizer (`utils.py:477-503` lists polyak/adam/sgd/adamw variants only), no BF16, and the
  only GPT preset uses SGD with seq 1024 and a diagonal preconditioner. The paper presents C4 as a camera-ready
  addition; its code is not in the public repo at the pinned commit. C4 cannot be reproduced with the authors' code.
- **`paper_code_mismatch`** (C5, new): **confirmed (not released).** The grokking preset has none of the reported
  LLQR settings: K-FAC structure, per-task EMA in [0.65, 0.8], diagonal inner LR 0.01 (`grokking.yaml`; defaults
  apply). Steps-to-95% must be read from logged test curves (`test_eval_freq: 1000`, so ±1000-step resolution).
- **`numerics`** (all): **cleared** for the paths read. No float32 subtraction of large growing quantities was found;
  the NaN→1.0 replacement in the inner solve (`preconditioner.py:1798, 1819`) and NaN→0 at write-back
  (`preconditioner.py:2089`) could hide a diverged refit silently, so L2 should log refits (the code tracks
  preconditioner max/min/norm in Aim, `run.py:895-901`).
- **`code_version`**: **cleared.** No commit after 2026-05-05 changes claim code (see Code version).

## For L2
- Environment: Python ≥ 3.11 (`code/pyproject.toml`), JAX/jaxlib 0.5.3, flax 0.10.6, optax 0.2.6,
  tensorflow 2.20.0, tensorflow-datasets 4.9.9, hydra-core 1.3.2, aim 3.29.1 (`code/uv.lock`). `pyproject.toml` pins
  `jax[cuda12-local]==0.5.3`, which expects a system CUDA 12 + cuDNN. A copy in `work/` may need `jax[cuda12]`
  instead; note the change. Build the uv project in `papers/2605.04230/work/` from a copy of `pyproject.toml`/`uv.lock`.
  Hydra writes `outputs/` and Aim writes `.aim/` into the CWD, so run from `work/` with `logging.aim_repo` set there,
  never inside `code/`.
- Hardware: one GPU per run (single-device code). The paper used L40S (CIFAR, IWSLT, grokking) and A100 (ImageNet).
  `compute.txt` selects Lor. A per-node 8-GPU allocation fits all 10 C1 runs (5 seeds × 2 arms) in two waves. Time
  ratios measured there will be on different hardware from the paper's L40S.
- Data: CIFAR-100 via TFDS auto-download (needs egress to the TFDS/Google storage host on first use; ~160 MB). Cache
  it in the image or a volume. ImageNet (C2) needs a manually staged ILSVRC2012 TFDS directory (~150 GB). IWSLT14 (C3)
  needs `scripts/prepare_iwslt14_de_en_scratch.sh`, which downloads the corpus and clones Moses + subword-nmt; read it
  before running. WikiText-103 (C4): no usable code.
- Command for each headline number:
  - **C1, LLQR (E-KFAC, NGD) — focus claim.** These overrides are needed to match the paper's stated config;
    the doc command alone does not.
    `uv run python <code>/run.py experiment=resnet18-cifar100 sam_mode=null use_preconditioner=true block_structure=e-kfac divergence=ngd ema_decay=0.95 precond_steps=25 precond_lr=0.005 update_preconditioner_every=500 warm_start_precond=false weight_decay=1e-3 init_key=<s> logging.aim_repo=<work>/aim`
  - **C1, SGDM baseline:** the same command with `use_preconditioner=false` and `weight_decay=1e-3`, same `init_key`.
    Also run the baseline with `block_structure=diagonal` so per-step timing is not inflated by identity E-KFAC
    products (see `unstated_cost`).
  - Seeds: not given by the authors. Use `init_key ∈ {0,1,2,3,4}` and say so.
  - Read both the final logged test accuracy (step 78,000) and the best over the 39 evaluations, per seed, from Aim.
  - **Sensitivity check** (cheap and informative): one seed pair with the doc-command defaults (diagonal / 50 / 0.001 /
    1000 / warm start / wd 5e-4), to show what a user following REPRODUCTION.md gets.
  - C2: `experiment=resnet50-imagenet dataset.dataset_dir=<imagenet> sam_mode=null use_preconditioner=true block_structure=e-kfac divergence=ngd ema_decay=0.95 precond_steps=25 precond_lr=0.005 warm_start_precond=false` (+ `llqr_batch_update_mode=chunked_lqr_segment llqr_batch_update_chunk_size=128` if memory requires, per README); baseline `use_preconditioner=false`.
  - C3: `experiment=transformer-iwslt14-de-en dataset.dataset_dir=<iwslt> sam_mode=null use_preconditioner=true block_structure=e-kfac divergence=ngd ema_decay=0.925 precond_steps=25 precond_lr=0.005 update_preconditioner_every=250 warm_start_precond=false`; baseline `use_preconditioner=false`. Output is best valid BLEU.
  - C4: none (code not released). C5: `experiment=grokking dataset=grok_mod_<task> block_structure=<kronecker/k-fac name> ema_decay=<0.65-0.8>`. The K-FAC structure key and per-task β are not given, so C5 is not reproducible as reported without guessing.
- Estimated cost (*inferred*, no timing run yet):
  - C1: ResNet-18/CIFAR-100, 200 epochs ≈ 78k steps. Expect roughly 0.7-1.5 GPU-h per SGDM run on an
    L40S/H100-class GPU and ×1.3 for LLQR, so ≈ 10-20 GPU-h for 5 seeds × 2 arms, plus ~2 GPU-h for the
    doc-defaults pair. On one 8-GPU node that is ~2 waves, ~3-4 h wall.
  - A 2-epoch smoke run per arm should come first to measure steps/s and confirm the overrides take effect: the
    route print, plus Aim config showing `block_structure: e-kfac` and `warm_start_precond: false`.
  - C2: 100-epoch ResNet-50 on one GPU with a tf.data pipeline is several GPU-days per run; 10 runs ≈ 1,000+ GPU-h.
    Out of scope for a default L2.
  - C3: 133 epochs of IWSLT14 ≈ several GPU-h per run; 10 runs ≈ 30-80 GPU-h.

## Suggested next step
Take **C1** (the focus claim, Table 1: 79.96 ± 0.10 vs 78.97 ± 0.22) to L2. Code exists, the cost is modest, and
L1 settled the exact config. That config is **not** what the repo's docs launch: it needs the overrides
`block_structure=e-kfac precond_steps=25 precond_lr=0.005 update_preconditioner_every=500 warm_start_precond=false weight_decay=1e-3`.
L2 should:
1. Run a smoke test.
2. Run 5 init seeds × {SGDM, LLQR} with the paper's config.
3. Report final and best test accuracy per seed, with the paired difference.
4. Add one doc-defaults pair to show the preset gap.

For L3, the two checks with the most leverage, given that every C1 knob was tuned on the test set:
- **Held-out split:** split 5k of CIFAR-100 train as validation, re-select nothing, and report test accuracy at the
  final epoch. This tests whether the +0.99 pp gain survives without test-set selection.
- **Equal wall-clock baseline:** give SGDM ×1.32 epochs (≈ 264).

Also worth a look: the init-only pairing of "seeds" (data order diverges after the first refit), which bears on the
SE-based error bars.

C2 (ImageNet) is too costly for L2 and is best left at L1 with its flags. C3 could be a second, smaller L2 target,
but the split behind Table 3 (valid vs test) and the preset (constant vs annealed β, refit 1000 vs 250) are
unresolved and would need assumptions. C4 cannot be reproduced: the Muon/AdamW GPT-3 Small code is not released.
C5's LLQR settings (K-FAC key, per-task β) are not in the repo.
