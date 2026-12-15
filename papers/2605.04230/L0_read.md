# L0 read: Layerwise LQR for Geometry-Aware Optimization of Deep Networks (2605.04230)

Source read: LaTeX `paper/src/cam_ready.tex` (camera-ready). Page numbers are not given: no PDF renderer
was available in this session, so references are by section, table, figure and appendix, numbered as the
LaTeX would number them (*inferred* from float/section order: Sec. 6 = Empirical Validation, Appendix D =
Further Experiments, E = Algorithmic Details, F = Experiment Details; Table 1 = `tab:cifar-performance`,
Table 3 = `tab:imagenet_iwslt14_results`, Table 4 = `tab:adafisher_cifar_imagenet`,
Table 5 = `tab:wikitext103_llqr`, Tables 6-8 = sensitivity sweeps; Fig. 1 = ImageNet/IWSLT14 curves,
Fig. 2 = grokking box plots, Fig. 4 = block-diagonal ablation, Fig. 5 = ResNet-18 CIFAR curves).

## Paper
- Title: Layerwise LQR for Geometry-Aware Optimization of Deep Networks
- Authors: Simon Dufort-Labbé, Pierre-Luc Bacon, Razvan Pascanu, Simon Lacoste-Julien, Aristide Baratin
  (Mila / Université de Montréal; Samsung SAIL Montreal)
- Venue/date: NeurIPS 2026 Main Track camera-ready (`\usepackage[final,main]{neurips_2026}`, line 5);
  first arXiv version May 2026 (*inferred* from the arXiv ID); source fetched 2026-12-15 (`paper/SOURCE.txt`).
- arXiv ID: 2605.04230
- Code: "Implementation is available at: github.com/SimonDufLab/LLQR" (abstract, line 151).
  Cloned at commit d2c62b344ff067fc0e4f6d10f389d1d7e0f6e246 (`paper/SOURCE.txt`; not read at L0).

## Claims

### C1: ResNet-18 / CIFAR-100: SGDM+LLQR (E-KFAC, NGD) beats SGDM, 79.96 ± 0.10 vs 78.97 ± 0.22 (focus.md)
- **Claim (quoted):** Table 1, CIFAR-100 / SGDM / Top-1 Acc. row: Base "$78.97{\pm}0.22$", E-KFAC NGD
  "$\mathbf{79.96}{\pm}0.10$", Time "$\times 1.0$" vs "$\times 1.32$" (Table 1, Sec. 6.2, tex lines 812-827).
  Caption: "Performance and wall-clock time ratio on ResNet-18. Newton and NGD denote the divergence-induced
  quadratic used by LLQR. Across our experiments, $\pm$ denotes the standard error." Text: "Overall, LLQR adds
  only a modest training-time overhead while yielding small but consistent final-performance gains
  (Table~\ref{tab:cifar-performance})." (Sec. 6.2). The same pair is restated in Appendix E sensitivity
  Table 6 caption: "relative to LLQR ($79.96\pm0.10\%$) or unmodified SGDM ($78.97\pm0.22\%$)", with the
  nominal setting at "$+0.99\pm0.24$" over SGDM.
- **Compared against:** SGDM alone, "compared against carefully tuned versions of each base optimizer
  (Appendix F)". "When adding LLQR, we keep the base-optimizer hyperparameters unchanged; the method therefore
  acts only through the learned gradient preconditioner." (Sec. 6.2). Same epochs for both; "identical random
  seeds across optimizers" (App. F.2).
- **Stated setup:** ResNet-18, CIFAR-100, "200 epochs, using a batch size of 128 and a weight decay of
  $10^{-3}$", cosine annealing, SGDM "initial learning rate of $0.05$ and a momentum of $0.9$"; augmentation:
  flips, 4-px-pad random crops, normalization, Cutout (App. F.2). LLQR: E-KFAC structure, NGD (KL) divergence;
  "25 steps of SGDM (constant learning rate of $0.005$, momentum of $0.9$) at every 500 CIFAR iterations";
  EMA "$\beta$ ... $0.95$ for NGD"; "Damping was kept to 0" (App. F, "Learning U"); $\mU$ reset to $\mI$ before
  each refit (Algorithm 1 line 5). Seeds: not stated in Table 1; Fig. 5 (same runs, *inferred*) says "averaged
  over five seeds"; App. E sweeps say "we reuse the nominal LLQR with five-seed as reference". Hardware: "all
  experiments were run on NVIDIA L40S GPUs" (Fig. 5 caption). Metric: "Top-1 Acc." on the test set; whether
  final-epoch or best-epoch is not stated.
- **What would show it does not hold:** Rerunning both configurations with the authors' code on 5 matched seeds,
  the LLQR-minus-SGDM final test accuracy gap is not clearly positive (e.g. mean gap < ~0.5 pp, or a paired
  interval that includes 0); or the gap only appears when taking the best epoch rather than the final epoch;
  or it disappears when SGDM is given the same wall-clock (×1.32) budget.
- **Flags:**
  - `data_leakage`: no validation split is described for CIFAR (App. F.2), and LLQR's hyperparameters were swept
    on this exact setting against test accuracy: "We evaluate LLQR with the NGD-induced quadratic and E-KFAC
    structure on ResNet-18/CIFAR--100 ... Each swept configuration uses three seeds" (App. E, Sensitivity
    sweeps). In every sweep the nominal (reported) value is the best cell (Tables 6-8: inner LR, inner steps,
    update period, EMA decay, damping all show $0.00$ at the nominal and negative elsewhere). The reported
    79.96 is therefore the argmax of a test-set search (*inferred*). The block-diagonal ablation explicitly
    uses "mean per-seed best test accuracy" (App. D), so best-epoch reporting may also apply to Table 1
    (*inferred*, to check in code).
  - `unequal_tuning`: LLQR has 5 swept knobs (Tables 6-8); the baseline's tuning is described only as
    "carefully tuned" with a single final config (Sec. 6.2, App. F.2) and no search space is given.
  - `weak_statistics`: Table 1 does not state its seed count; errors are standard errors, not paired. The gain
    is fragile across neighbouring settings: "Increasing the number of inner steps from $25$ to $50$--$250$
    also lowers mean accuracy by $1.08$--$1.52$ percentage points" (App. E), i.e. 50 inner steps gives
    "$-0.09\pm0.26$" vs SGDM (Table 7a). The highlighted cell is the best of six LLQR variants in the row
    (Diagonal/K-FAC/E-KFAC × Newton/NGD).
  - `unstated_cost`: comparison is at equal epochs (200) while LLQR costs "$\times 1.32$" wall-clock (Table 1);
    no equal-time SGDM result for this configuration.
  - `hardware_dependence`: time ratios measured on L40S (Fig. 5 caption).
  - `paper_code_mismatch` (to check at L1): the specific values above (200 epochs, BS 128, lr 0.05, wd 1e-3,
    Cutout, 25 inner steps, lr 0.005, period 500, β 0.95, U reset to I) must match the code's CIFAR-100 config.
    The text is internally loose on the EMA: Sec. 5 says EMA is used "to smoothly update from the previous
    solution", App. E says "We use EMA to update $\mU$ at every inner loop", Algorithm 1 applies it once per
    refit.

### C2: ResNet-50 / ImageNet: SGDM+LLQR reaches 78.05 ± 0.05 vs 77.42 ± 0.12 at ≈1.03× time
- **Claim (quoted):** "As shown in Fig.~1 (left) and Table~3, \textbf{LLQR reaches $\mathbf{78.05\pm0.05}$}
  top-1 accuracy, compared to $77.42\pm0.12$ for the SGDM baseline, while adding only a modest computational
  overhead of $\approx1.03\times$ per epoch on ImageNet" (Sec. 6.3). Table 3: SGDM 77.42±0.12 ×1.00; K-FAC
  Newton 77.78±0.31 ×1.027; E-KFAC Newton 76.93±0.95 ×1.032; K-FAC NGD 77.98±0.08 ×1.027; E-KFAC NGD
  **78.05±0.05** ×1.032.
- **Compared against:** SGDM with the same recipe; "All experiments were trained from scratch with fixed
  initialization and random seeds to ensure fair comparison across optimizers" (App. F.3).
- **Stated setup:** ResNet-50, ImageNet, "100 epochs using a batch size of 256 and a weight decay of $10^{-4}$",
  SGDM lr 0.1, momentum 0.9, "warmup followed by a piecewise decay", label smoothing 0.1, standard crops/flips
  (App. F.3). LLQR refit "every ... 1500 ImageNet iterations", 25 inner SGDM steps, lr 0.005, β 0.95 (NGD) or
  0.9 (Newton) (App. F). Seeds: "curves are averaged over five seeds" (App. F.3); hardware: "NVIDIA A100 GPUs"
  (App. F.3). Overhead model: "roughly $10{,}400$ additional forward/backward steps over 100 epochs ...
  $1 + 10{,}400/500{,}000 \simeq 1.02$ ... Empirically, we measure ... about $\times 1.03$" (App. E.3).
- **What would show it does not hold:** In 5 matched-seed runs the LLQR (E-KFAC, NGD) mean top-1 is within seed
  noise of SGDM (gap < ~0.3 pp or overlapping paired interval), or the per-epoch time ratio on comparable
  hardware is well above 1.03. (Full reproduction needs ~5×2 ImageNet runs; L2 may need a reduced check.)
- **Flags:**
  - `selective_reporting`: the headline is the best of four LLQR variants; one variant (E-KFAC Newton,
    76.93±0.95) is below the baseline (Table 3). Table 4 gives a different 90-epoch pair, SGDM 77.19±0.02 vs
    LLQR 77.40±0.06, a smaller gap (0.21 pp).
  - `data_leakage` / `unequal_tuning`: "When scaling from CIFAR--100 to ImageNet, the same hyperparameter
    choices worked best" (Sec. 6.3) implies LLQR settings were compared on ImageNet, whose reported metric is
    the validation set (*inferred*); no comparable search is described for the SGDM baseline.
  - `weak_statistics`: Table 3 caption does not state the seed count (five seeds stated only for Fig. 1
    curves); E-KFAC Newton SE 0.95 shows high seed variance in this setting.
  - `hardware_dependence`: ×1.03 measured on A100s.

### C3: IWSLT14 De-En Transformer: AdamW+LLQR improves BLEU 34.24 ± 0.12 → 34.51 ± 0.05
- **Claim (quoted):** "LLQR+E-KFAC improves BLEU from $34.24\pm0.12$ to $\mathbf{34.51\pm0.05}$ with a
  $1.16\times$ slowdown. ... The gain is modest but consistent across five seeds" (Sec. 6.5; Table 3).
- **Compared against:** Fairseq standard Transformer recipe with AdamW, unchanged hyperparameters (App. F.5).
- **Stated setup:** Fairseq IWSLT14 De-En Transformer, AdamW lr 5e-4, betas (0.9, 0.98), wd 1e-4, dropout 0.3,
  label smoothing 0.1, inverse-sqrt schedule; shared 10k BPE; BLEU beam 5 (App. F.5). LLQR: E-KFAC, NGD,
  25 inner SGDM steps lr 0.005, refit every 250 iterations, "EMA decay for $\mU$, set to $0.925$ instead of
  $0.95$" (App. F.5). Five seeds, L40S. Training length, evaluation split (valid/test) and checkpoint choice
  (last/best/averaged) are not stated.
- **What would show it does not hold:** Over 5 matched seeds the paired BLEU difference is ≤ ~0.1 or its
  interval includes 0; or the per-seed differences are not all positive (contradicting "consistent across
  five seeds").
- **Flags:**
  - `unequal_tuning`: "the only LLQR hyperparameter changed was the preconditioner EMA decay, set to $0.925$
    instead of the default $0.95$" (Sec. 6.5), i.e. LLQR was tuned on this task; no baseline tuning described.
  - `data_leakage`: split used for BLEU and checkpoint selection are not stated (App. F.5); if the EMA value was
    picked on the reported split, the selection leaks (*inferred*).
  - `weak_statistics`: 0.27 BLEU gap with SEs 0.12 and 0.05 (difference ≈ 2 combined SEs, *inferred*);
    per-seed results not shown.
  - `hardware_dependence`: ×1.16 measured on L40S.

### C4: GPT-3 Small / WikiText-103: LLQR lowers best validation perplexity with AdamW and Muon
- **Claim (quoted):** "adding LLQR reduces best validation perplexity from $29.71$ to $29.35$ with AdamW and
  from $29.61$ to $29.40$ with Muon (Table~5). LLQR reaches validation perplexity below $30$ approximately one
  hour earlier with AdamW and $22$ minutes earlier with Muon, with respective time ratios of $1.04\times$ and
  $1.05\times$ through 15k updates." (Sec. 6.6). Table 5: AdamW 29.71±0.02 vs 29.35±0.04; Muon 29.61±0.04 vs
  29.40±0.01; Muon aux-only 29.59±0.03. Conclusion: "On WikiText-103, LLQR also improves best validation
  perplexity with both AdamW and Muon."
- **Compared against:** AdamW and Muon with unchanged hyperparameters ("Keeping each base optimizer's
  hyperparameters unchanged", Sec. 6.6); same seeds and data order (App. F.6).
- **Stated setup:** ~291M-param GPT-3 Small decoder, 12 layers, d=768, seq 512, 65,536 tokens/update, 15,000
  updates (~0.98B tokens), BF16 compute, 1× L40S per run, 5 matched seeds; inverse-sqrt LR, peak 5e-4, warmup
  4,000, wd 0.01 (App. F.6). LLQR: NGD, E-KFAC with diagonal vocabulary factor, refit every 200 updates,
  25 inner steps lr 0.005, inner minibatch one 512-token sequence; "the EMA decay was $0.6$ for AdamW and $0.4$
  for Muon" (App. F.6). Validation every 1,000 updates; "These are best-checkpoint results rather than
  final-checkpoint values." (App. F.6).
- **What would show it does not hold:** At matched seeds, the final-checkpoint (15k) validation perplexity of
  LLQR is not lower than the base optimizer's by more than seed noise; or a held-out test-set perplexity shows
  no gain; or the gain vanishes when the base optimizer receives the extra ~4-5% wall-clock.
- **Flags:**
  - `data_leakage`: "LLQR settings were selected separately for the two base optimizers using validation
    perplexity" and the reported metric is that same validation perplexity, at the best checkpoint (App. F.6).
    No test-set number is given.
  - `unequal_tuning`: LLQR's EMA decay was selected per optimizer (0.6 / 0.4, far from the 0.95 default used
    elsewhere); base optimizer hyperparameters were not tuned for this setup ("kept unchanged").
  - `selective_reporting`: "best-checkpoint results rather than final-checkpoint values"; "All results use the
    first 15k updates" (Table 5 caption) suggests runs may have gone longer (*inferred*).
  - `hardware_dependence`: elapsed times on L40S, "include compilation and preceding evaluations" (App. F.6).

### C5: LLQR accelerates grokking on five algorithmic tasks
- **Claim (quoted):** "We tested across five common algorithmic datasets ..., with K-FAC structure and
  KL-induced divergence, finding that LLQR consistently accelerates the onset of grokking (reaching $\geq 95\%$
  test accuracy) in terms of iteration count, and either accelerates or at least maintains convergence speed in
  wall-clock time (see Fig.~2)." (Sec. 6.4). Contributions list: "accelerates grokking in Transformers" (Sec. 1).
- **Compared against:** AdamW, "fixed learning rate of $10^{-3}$", $\beta_2=0.98$, "no weight decay to further
  extend the overfitting plateau" (App. F.4).
- **Stated setup:** modular +, −, ×, ÷, exponentiation mod p=97, 60/40 train/test split, batch 512, Transformer
  (architecture not specified in text), train until test accuracy ≥ 95% (App. F.4). LLQR: K-FAC and diagonal,
  "the EMA decay, which was lowered to values in $[0.65, 0.8]$ (per dataset) to enable faster grokking";
  diagonal inner lr 0.01. "10 random seeds"; L40S (App. F.4).
- **What would show it does not hold:** On ≥10 matched seeds per task, median steps-to-95%-test for LLQR is
  not lower than AdamW's on some task; or the gain disappears when LLQR uses one fixed EMA decay across tasks,
  or when the AdamW baseline uses weight decay (which the paper removes).
- **Flags:**
  - `weak_baseline`: baseline AdamW has weight decay switched off "to further extend the overfitting plateau"
    (App. F.4), which makes the baseline slow to grok by design.
  - `unequal_tuning`: LLQR's EMA decay tuned per dataset "to enable faster grokking" (App. F.4); no baseline
    tuning.
  - `data_leakage`: the per-dataset EMA tuning targets time-to-95%-test accuracy, the reported outcome
    (*inferred*; no separate validation split described).
  - `unstated_cost`: the primary claim is in iterations; the wall-clock claim is weaker ("at least maintains").
  - `weak_statistics`: box plots only, no test of difference (Fig. 2).

## Risk summary
- **Test-set hyperparameter selection (`data_leakage`, `unequal_tuning`) – C1, C3, C4, C5.** LLQR's knobs were
  swept on ResNet-18/CIFAR-100 with no stated validation split, and the reported setting is the best cell of
  every sweep (Tables 6-8); WikiText EMA was picked on the reported validation PPL; grokking EMA was tuned per
  task. Baselines get no comparable search. L1 must establish what split the code evaluates on and whether
  "Top-1 Acc." is final-epoch or best-epoch.
- **Fragility of the C1 gain (`weak_statistics`) – C1.** +0.99±0.24 pp at the nominal setting, but 50 inner
  steps gives −0.09 vs SGDM and EMA 0.5 gives −0.40 (Tables 7a, 8a). A reproduction that misses any one of
  the nominal values may lose the effect, so L1 must pin the exact config.
- **Best-of-variants headlines (`selective_reporting`) – C1, C2.** Bold cells are the max of 4-6 LLQR variants;
  on ImageNet one variant is below baseline (76.93±0.95), and the 90-epoch pair in Table 4 shows only +0.21 pp.
- **Equal-step comparisons with extra cost (`unstated_cost`, `hardware_dependence`) – C1, C3, C4.** Overheads
  are ×1.32 (C1), ×1.16 (C3), ×1.04-1.05 (C4), all measured on specific GPUs (L40S/A100); no equal-time
  baselines for C1/C3.
- **Small gaps measured with standard errors and few seeds (`weak_statistics`) – C3, C4.** 0.27 BLEU and
  0.2-0.36 PPL gaps, five seeds, unpaired SEs, best checkpoint for C4.
- **Deliberately weakened grokking baseline (`weak_baseline`) – C5.** No weight decay for AdamW.
