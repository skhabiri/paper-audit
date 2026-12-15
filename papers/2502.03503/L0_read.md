# L0 read: Why Transformers Struggle with Distribution-Independent In-Context Learning (2502.03503)

Source read: LaTeX source `paper/src/neurips_2026.tex` (the whole file, including the appendix). The PDF could not be
rendered or text-extracted in this session, so locations are given as section / table / figure numbers. Table and
figure numbers were counted from the order of `\caption`s in the source (*inferred* to match the PDF numbering).
`focus.md` does not exist, so all claims below are the paper's main claims.

## Paper
- Title: Why Transformers Struggle with Distribution-Independent In-Context Learning
- Authors: Omar Naim (Université de Toulouse), Jérôme Bolte (Toulouse School of Economics), Nicholas Asher (Université de Toulouse)
- Venue/date: source uses `\usepackage[main, final]{neurips_2026}` (NeurIPS 2026 Main Track, camera-ready option); the
  source files are dated 2026-11-09. arXiv ID 2502.03503. The ID implies the first arXiv version is from February 2025
  (*inferred*), so this source is a much later revision.
- arXiv ID: 2502.03503
- Code: https://github.com/omyokun/icl-generalization (footnote, Sec. 2.1). "Our implementation builds on the code
  released by \citet{garg:etal:2022}" (App. C, Architecture).

## Claims

### C1: Near-perfect in-distribution ICL, then a "cliff" under coefficient-scale shift, for degrees 1–6
- **Claim (quoted):** "Models that are near-perfect in distribution exhibit sharp performance degradation under shifts
  in the input or target-function distribution. This behavior persists across polynomial degrees" (Abstract), and
  "Their error remains negligible near the training scale, but increases abruptly by orders of magnitude once $\sigma$
  reaches a moderate value (Figure~\ref{deg}). [...] the normalized MSE (NMSE) also grows substantially [...] We call
  this behavior a \emph{cliff-shaped collapse}. In contrast, OLS remains exact across the same range of shifts."
  (Sec. 3, "A cliff under distribution shift"; Fig. 1; Table 3). Table 3 values, degree 1: σ=1 $(9.0 \pm 1.0) \times
  10^{-6}$, σ=2 $0.04 \pm 0.00$, σ=3 $0.6 \pm 0.1$, σ=10 $27.1 \pm 2.3$; degree 6: σ=1 $(9.1 \pm 3.7) \times 10^{-4}$,
  σ=10 $37.7 \pm 2.9$. Table 4 (NMSE), degree 1: σ=1 2.05e-5, σ=2 0.02, σ=3 0.15, σ=10 0.65.
- **Compared against:** "least-squares baselines" (dotted curves, Fig. 1), described as "Classical polynomial regression
  remains exact under this shift, since the model class is correctly specified" (Sec. 3). No OLS numbers are tabulated.
- **Stated setup:** decoder-only GPT-style Transformer, "12 layers, 8 attention heads, and hidden dimension 256",
  trained from scratch, dropout off, learned linear scalar encoder/decoder (App. C). Training: "500k steps with Adam
  (learning rate $10^{-4}$, batch size 64)", fresh prompts each step; curriculum "starts with prompts containing 11
  input--output pairs [...] increased by 2 every 2,000 optimization steps until reaching the maximum length $k=41$"
  (App. C). Train $x$ and coefficients ~ $\mathcal U(-1,1)$; test coefficients ~ $\mathcal U(-\sigma,\sigma)$, $x$ ~
  $\mathcal U(-1,1)$. One model per degree 1–6. Evaluation: seeds $\{42,123,456,789,1011\}$, "N=100 functions", "N_b=64
  batches, each containing N_p=41 input points"; the first $n+1$ positions are excluded (App. C). The ± in Table 3 is
  over the five *evaluation* seeds. The number of training seeds is not stated (*inferred*: one trained model per
  configuration). Hardware: "a single Nvidia A-100 80GB GPU, with an average training time of 4 hours" (App. C).
- **What would show it does not hold:** retrain the degree-1 (and one higher-degree) model with the authors' code and
  check that (a) MSE at σ=1 is ≤ about 1e-5 (deg 1) and (b) MSE and NMSE at σ=2,3,10 match Tables 3–4 within the
  reported spread. The claim fails if the reproduced in-distribution error is not near zero, or if the σ-curve is no
  steeper than a matched baseline (for example, NMSE rising roughly linearly with σ rather than "abruptly"). It also
  fails if the result changes materially across training seeds, which the paper does not report.
- **Flags:**
  - `weak_statistics`: "Results are averaged over five evaluation seeds" (Fig. 1 caption); ± in Table 3 is over test
    draws of a single trained model per degree; no training-seed variation is reported.
  - `selective_reporting` (wording): "cliff-shaped" / "abruptly by orders of magnitude" sits beside an NMSE table that
    rises steadily (deg 1: 0.02, 0.15, 0.27, 0.37, … 0.65 for σ=2…10, Table 4). The "orders of magnitude" jump is from σ=1
    (~1e-5) to σ=2 (~1e-2). There is no stated criterion for what counts as a cliff (*inferred* concern).
  - `paper_code_mismatch` (to check at L1): curriculum, k=41, 500k steps, lr 1e-4, batch 64, and the exclusion of the
    first $n+1$ positions all need checking against the configs.
  - `code_version`: the arXiv ID dates the first version to Feb 2025 (*inferred*), while this text is a NeurIPS 2026
    camera-ready. The repository may hold code from several paper versions.

### C2: Kernel methods degrade smoothly, so the transformer is not acting as one of these kernel estimators
- **Claim (quoted):** "These kernel methods degrade smoothly under scale shift, while the transformer's abrupt,
  cliff-shaped collapse becomes orders of magnitude worse under moderate shifts. Thus, the assumption that the
  transformer executes one of these kernel estimators does not explain the observed failure." (Sec. 3, "Comparison with
  kernel baselines"; Table 1). Table 1, degree 1, MSE: Transformer $9{\times}10^{-6}$ / 0.04 / 0.62 / 4.29 / 10.36 /
  27.06 for σ=1,2,3,5,7,10; NW (RBF) $2.3{\times}10^{-2}$ … 2.75; KRR (RBF) 0.002 … 0.230; KRR (Poly) $2.2{\times}10^{-5}$ …
  $2.3{\times}10^{-3}$.
- **Compared against:** Nadaraya–Watson (RBF), KRR (RBF), KRR (polynomial kernel), "using the same in-context examples
  at test time". Hyperparameters: RBF length scale $\ell = c_\ell\,\mathrm{std}(x)+\epsilon$, $c_\ell=1.0$, std "computed
  from the fixed input grid sampled under the training distribution"; KRR ridge $\lambda=10^{-3}$; "No hyperparameter
  tuning was performed on the out-of-distribution test conditions." (App. C). The polynomial kernel's degree and offset
  are not stated.
- **Stated setup:** the same degree-1 transformer as C1 (Table 1 numbers are the same as Table 3 / Table 2 row "Final
  norm"); test $x$ ~ $\mathcal U(-1,1)$, coefficients ~ $\mathcal U(-\sigma,\sigma)$.
- **What would show it does not hold:** run the stated kernel baselines on the same prompts. The claim fails if their
  MSE does not stay below the transformer's at σ≥3, or if the ratio of transformer MSE to KRR (RBF) MSE at σ=10 is not
  ≥ 10× (Table 1 gives about 118×). The claim's own mechanism argument also needs the kernel curves to be "smooth",
  which here amounts to MSE growing roughly like σ².
- **Flags:**
  - `selective_reporting`: Table 1 is degree 1 only. "multiple kernels" are compared, but no other degree is shown.
  - `weak_statistics`: single numbers with no spread in Table 1.
  - none for `unequal_tuning`. Kernel hyperparameters were fixed in advance and not tuned on OOD data (App. C), so if
    anything this setup favours the transformer.

### C3: Final normalization bounds the output (boundary values); removing it does not restore ICL₂
- **Claim (quoted):** "Final normalization bounds the readout representation, causing predictions to saturate at fixed
  boundary values. Removing it eliminates this hard bound, but does not restore reliable ICL under distribution shift."
  (Sec. 1, (i)); Theorem 1 "there exists a constant $B>0$ such that $|\hat g(x)|\le B$ for all inputs $x$" (Sec. 4.1);
  "training an otherwise identical model from scratch without final normalization [...] achieves excellent
  in-distribution performance [...] yet its error still grows sharply under coefficient scaling (Table~\ref{tab:final_norm})"
  (Sec. 4.2). Table 2: "No final norm (retrained)" $4.4{\times}10^{-6}$ / 0.025 / 0.63 / … / 35.98 for σ=1,2,3,…,10, vs
  "Final norm" $9{\times}10^{-6}$ / 0.04 / 0.62 / … / 27.06; "Norm removed at test time" 434 … 1558. Label-scale test:
  "the model without final normalization behaves similarly: its MSE grows sharply and $r(\alpha)$ falls well below one
  as $\alpha$ increases" (Sec. 4.2, Fig. 4).
- **Compared against:** the standard final-LayerNorm model (same as C1). Variants: norm removed at test time; retrained
  without final norm; final-LN $\gamma$ scaled post hoc (1.5×, 2×, 5×), frozen at $\gamma=2$, large-$\gamma$ init (Table 12,
  App. "Changing the Final Normalization Scale"). Least squares and KRR serve as references for $r(\alpha)$ (Fig. 4).
- **Stated setup:** degree-1, the C1 architecture and training. Boundary values are shown qualitatively (Fig. 3,
  Fig. 15, RMSNorm Fig. 16). The theorem assumes the decoder is continuous and is applied to the final normalized query
  representation.
- **What would show it does not hold:** (a) In the released model, check that the readout is `Dec(LN_f(h_q))` with a
  linear Dec, and that predictions for very large $|x|$ or $|\alpha|$ stay within $\|W_{dec}\|\,(\|\gamma\|_\infty\sqrt d+\|\beta\|)+|b|$.
  (b) Retrain the "no final norm" model. The second half of the claim fails if its MSE at σ=10 is much lower than the
  final-norm model's (for example, below about 3, an order of magnitude), or if $r(\alpha)$ stays near 1.
- **Flags:**
  - `weak_statistics`: Table 2 and Table 12 give single numbers with no spread, from one retrained model each. The
    retrained "no final norm" model is better at σ=2 (0.025 vs 0.04) and worse at σ=10 (35.98 vs 27.06). With no
    training-seed variation, it cannot be told whether these differences are noise.
  - `selective_reporting`: a table comparing normalization placements is left out of the compiled paper via
    `\hidden{...}` (source, "Different schemes of Normalization", label `norm-placement`). Its "No-Norm" row (all
    normalization removed) has lower error than Pre-Norm at every σ>1 (e.g. σ=2: $3\times10^{-3}$ vs 0.04; σ=10: 25.44 vs
    27.06). This is visible only in the source.
  - `paper_code_mismatch` (to check at L1): how "final normalization replaced by the identity" and "no final norm" are
    implemented, and whether "otherwise identical" holds.
  - Note (not a checklist flag): Theorem 1 holds by construction for any bounded-image normalization and continuous
    decoder. It shows a bound exists but not that the bound causes the σ=2–3 degradation; the paper says so itself
    ("It does not, however, establish convergence to particular limits", Sec. 4.1).

### C4: Attention concentrates on a few tokens under shift (score gap ↑, effective context size ↓)
- **Claim (quoted):** "This gap increases sharply as the input distribution shifts farther from its training support
  (Figure~\ref{fig:qk_gap_ratio})." and "For the degree-1 model, the first-layer mean ECS decreases under distribution
  shift, reaching approximately $1.8$ at $\sigma=9$. Thus, although the full prompt remains available, the effective
  context used by the query shrinks" (Sec. 5, "The effective context shrinks under distribution shift"; Fig. 5). The
  abstract states: "Controlled experiments, architectural ablations, targeted interventions, and theoretical analysis
  provide strong evidence for both mechanisms".
- **Compared against:** the model's own attention at σ=1 (the gap is "normalized by its value at $\sigma=1$", Fig. 5).
  The causal tests are post-hoc temperature $T\in\{1,2,5,20,10^6\}$ (Table 13) and retraining with temperature softmax,
  linear attention, sparsemax, 1.5-entmax and CosFormer (Table 14).
- **Stated setup:** the degree-1 model, first layer only. "query $\sim \mathcal{U}(-\sigma,\sigma)$, context
  in-distribution; [...] mean $\pm$ std over 5 seeds" (Fig. 5 caption). ECS $=1/\sum_j a_j^2$, averaged "over heads,
  evaluation samples, test functions, and random seeds".
- **What would show it does not hold:** recompute first-layer $\Delta$ and ECS on the released degree-1 model under
  (i) the stated query-input shift and (ii) the coefficient-scale shift used for C1. The claim fails if ECS at σ=9 is
  not about 1.8, or if ECS barely moves under coefficient-scale shift (the shift that produces the C1 cliff). The causal
  reading is undercut if no intervention that raises ECS lowers OOD error. The paper's own Tables 13–14 already show
  none does.
- **Flags:**
  - `selective_reporting`: the attention diagnostic (Fig. 5) uses a *query-input* shift ("query $\sim
    \mathcal{U}(-\sigma,\sigma)$, context in-distribution"). The cliff in C1 and every intervention table use a
    *coefficient* shift ("coefficients from $\mathcal{U}(-\sigma,\sigma)$", Tables 3, 13, 14). The paper reports only the
    first layer, and no layer-wise or coefficient-shift ECS.
  - `weak_statistics`: "5 seeds" in Fig. 5 is not said to be training or evaluation seeds (*inferred*: evaluation seeds
    on one model).
  - Evidence gap (not a checklist flag): the causal interventions do not support the mechanism as a cause. "Post-hoc
    smoothing does not rescue OOD performance" and retrained variants "still exhibit the same qualitative degradation"
    (Sec. 5; Tables 13, 14). Linear attention, which has no softmax concentration, gives the same curve ($9\times10^{-6}$
    … 29.71 vs softmax … 27.06, Table 14). This weakens "strong evidence for both mechanisms" (Abstract) for the attention
    mechanism.
  - Lemma 5 (App. "Asymptotic Analysis") assumes one layer, "no positional encoding", "no normalization", bias-free
    projections. These differ from the trained 12-layer GPT-style model (*inferred*: Garg et al.'s base uses learned
    positional embeddings; check at L1 → `paper_code_mismatch`).

### C5: The failure survives training/representation interventions and appears in 10-D nonlinear regression
- **Claim (quoted):** "This behavior persists across polynomial degrees and multiple training interventions, and in
  higher-dimensional nonlinear regression." (Abstract); "These interventions change the quantitative error levels but do
  not remove the qualitative failure pattern (Appendix~\ref{sec:rulingout})." (Sec. 3). 10-D setting: "In distribution
  ($\sigma=1$), the model achieves an NMSE of $0.229\pm0.020$. Under target-scale shift, [...] reaching $0.792\pm0.022$ at
  $\sigma=10$. [...] NMSE reaches $0.768\pm0.025$ already at $\sigma=3$" (App. "Higher-Dimensional Nonlinear ICL",
  Fig. 2).
- **Compared against:** the baseline degree-1 model under these interventions: structured training $\mathcal T_1,\mathcal T_2$
  (Table 6); longer training (Fig. 9); wider training support $\mathcal U(-a,a)$, $a\in\{1,5,10,100\}$ (Table 7); degree
  schedules (Figs. 10–12); MLP encoder/decoder (Tables 8–10); prompt-wise label normalization (Table 11); a set regressor
  and a Transformer–ridge hybrid (Table 15). For 10-D, the only stated reference is the zero predictor (NMSE=1).
- **Stated setup:** polynomial interventions use degree 1 mostly, with the C1 architecture. 10-D: same 12L/8H/256
  model, targets from a random one-hidden-layer ReLU net with width 100 and no bias, $x\sim\mathcal U(-1,1)^{10}$, "approximately
  $500{,}000$ optimization steps with up to 100 in-context examples", "five independently generated test draws using a
  fixed trained model".
- **What would show it does not hold:** retrain the $\mathcal U(-10,10)$-support model and the MLP-encoder model, and
  check Tables 7 and 8 values. The "do not remove the failure" claim is contradicted if an intervention keeps NMSE near
  its σ=1 value up to σ=10. For 10-D, the claim fails if a matched baseline (e.g. a 1-hidden-layer net fit per prompt, or
  KRR) also degrades this way, because then the degradation is not specific to the transformer.
- **Flags:**
  - `selective_reporting` / wording: some interventions do largely remove the degradation within the tested σ range,
    and the text frames this as not removing it. $\mathcal U(-10,10)$ training gives 0.13 → 0.49 for σ=1→10 (Table 7). The
    Transformer–ridge hybrid gives $7\times10^{-4}$ → 0.08 (Table 15). The 10-D model is not "near-perfect in distribution":
    NMSE $0.229\pm0.020$ at σ=1, so the abstract's "near-perfect in distribution" does not cover this setting.
  - `unequal_tuning`: "Training on $\mathcal{U}(-100,100)$ under the same optimization procedure leads to large errors"
    (Table 7: 2217.84 at σ=1). Interventions reuse the baseline's lr and steps with no per-intervention tuning stated.
  - `weak_statistics`: Tables 6, 7, 11, 15 give single numbers with no spread. The 10-D ± is over test draws of "a fixed
    trained model".
  - `selective_reporting`: there are no classical baselines in the 10-D experiment (only the zero predictor), so
    "the same qualitative degradation" has no reference showing exact recovery is possible there. (The 10-D task is a
    random ReLU net, and the paper does not claim a classical estimator recovers it exactly.)

## Risk summary
- **One trained model per configuration, ± over evaluation seeds only** (`weak_statistics`). This affects every claim,
  most of all C3 (Table 2: "no final norm" vs "final norm" differences of 0.025 vs 0.04 and 35.98 vs 27.06) and the
  intervention comparisons in C4/C5, where single-number tables are read as "same qualitative failure".
- **The attention diagnostic uses a different shift from the cliff** (`selective_reporting`, C4). ECS/Δ are measured
  under query-input shift, while the cliff and all interventions use coefficient shift. The paper's own causal tests
  (Tables 13, 14; linear attention behaves like softmax) do not show that concentration causes the failure, which
  weakens "strong evidence for both mechanisms".
- **"Cliff" has no stated criterion** (C1, C2). NMSE rises steadily from σ=2 to 10 (Table 4). Whether the curve is
  "abrupt" depends on log-scale MSE between σ=1 and σ=2. L3 needs a written definition before testing.
- **A normalization table is hidden in the source** (`selective_reporting`, C3). Its No-Norm model beats Pre-Norm at
  every σ>1. This is not decisive for C3, but it is a result the reader of the PDF never sees.
- **Code vs paper version** (`code_version`, `paper_code_mismatch`; all claims). The first arXiv version is from Feb 2025
  and this text is a 2026 camera-ready built on Garg et al.'s code. At L1, check that the repository has configs for the
  final-norm ablations, the attention variants and the 10-D setup, and that the training settings in App. C match.
- **Interventions that do work are framed as not removing the failure** (C5). Wider training support and the ridge
  hybrid sharply reduce OOD error in the tested range (Tables 7, 15). The claim is qualitative ("does not remove"), so
  it is hard to falsify as written.
