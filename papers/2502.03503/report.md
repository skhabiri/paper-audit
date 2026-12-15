# Audit report: Why Transformers Struggle with Distribution-Independent In-Context Learning

**Paper:** Omar Naim, Jérôme Bolte, Nicholas Asher, NeurIPS 2026 (camera-ready LaTeX source, files dated 2026-11-09), arXiv 2502.03503 · **Code:** https://github.com/omyokun/icl-generalization (named in the paper, Sec. 2.1 footnote; not downloaded, no commit pinned) · **Audited:** 2026-12-15
**Deepest level reached:** L0 read

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: Near-perfect in-distribution, then a "cliff" under coefficient-scale shift (degrees 1–6) | not tested | One trained model per degree, ± over evaluation seeds only; no stated criterion for a "cliff" while NMSE rises steadily for σ=2…10 (Table 4); training settings and code version unchecked | L0 |
| C2: Kernel baselines degrade smoothly, so the transformer is not one of these kernel estimators | not tested | Degree 1 only (Table 1); single numbers with no spread; kernel settings fixed in advance (no unequal tuning found) | L0 |
| C3: Final normalization bounds the output; removing it does not restore ICL under shift | not tested | Single retrained model, no spread (Table 2); a table hidden in the LaTeX source shows a No-Norm model beating Pre-Norm at every σ>1; Theorem 1 shows a bound exists, not that it causes the σ=2–3 degradation | L0 |
| C4: Attention concentrates on few tokens under shift (score gap ↑, effective context ↓) | not tested | Measured under query-input shift, not the coefficient shift behind the cliff; first layer only; the paper's own interventions (linear attention, temperature) do not change the failure (Tables 13–14) | L0 |
| C5: The failure survives training interventions and appears in 10-D nonlinear regression | not tested | Some interventions largely remove the degradation in the tested range (Tables 7, 15) but are framed as not removing it; 10-D model is not near-perfect in distribution (NMSE 0.229) and has no classical baseline; single numbers, no spread | L0 |

The paper says transformers trained to do regression from in-context examples are near-perfect on the kind of data
they were trained on but fail sharply when the scale of the test functions grows, and it blames two mechanisms: the
final normalization layer capping outputs, and attention narrowing onto a few examples. Only the reading level (L0) was
run; the code audit (L1), reproduction (L2) and test (L3) were **not run**, so no claim has been tested. The reading
found warning signs worth checking first: every result comes from one trained model per setting, the attention
evidence uses a different kind of shift from the main failure, and some interventions that reduce the failure are
described as not removing it.

## 2. Claims
### C1: Near-perfect in-distribution, then a "cliff" under coefficient-scale shift (degrees 1–6)
- **Claim:** "Models that are near-perfect in distribution exhibit sharp performance degradation under shifts in the input or target-function distribution. This behavior persists across polynomial degrees" (Abstract); "Their error remains negligible near the training scale, but increases abruptly by orders of magnitude once $\sigma$ reaches a moderate value [...] We call this behavior a \emph{cliff-shaped collapse}. In contrast, OLS remains exact across the same range of shifts." (Sec. 3; Fig. 1; Table 3)
- **Compared against:** least-squares baselines (dotted curves, Fig. 1; no OLS numbers tabulated). 12-layer, 8-head, width-256 GPT-style model trained 500k steps on coefficients and $x$ ~ U(-1,1); tested with coefficients ~ U(-σ,σ); one model per degree 1–6 (App. C).
- **Concerns:**
  - `weak_statistics`: open. ± in Table 3 is over five evaluation seeds of one trained model; no training-seed variation reported (Fig. 1 caption, App. C).
  - `selective_reporting` (wording): open. No criterion for a "cliff"; the "orders of magnitude" jump is σ=1 (~1e-5) to σ=2 (~1e-2), while NMSE then rises steadily (deg 1: 0.02, 0.15, 0.27, 0.37, … 0.65 for σ=2…10, Table 4) (*inferred* concern).
  - `paper_code_mismatch`: open, to check at L1 (curriculum, k=41, 500k steps, lr 1e-4, batch 64, exclusion of the first n+1 positions).
  - `code_version`: open. First arXiv version is from Feb 2025 (*inferred*); this text is a 2026 camera-ready, so the repository may hold code from several versions.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Degree 1, MSE, σ=1 / 2 / 3 / 10 | (9.0 ± 1.0)×10⁻⁶ / 0.04 ± 0.00 / 0.6 ± 0.1 / 27.1 ± 2.3 | not run | Table 3 (via `L0_read.md`) |
  | Degree 6, MSE, σ=1 / 10 | (9.1 ± 3.7)×10⁻⁴ / 37.7 ± 2.9 | not run | Table 3 (via `L0_read.md`) |
  | Degree 1, NMSE, σ=1 / 2 / 3 / 10 | 2.05e-5 / 0.02 / 0.15 / 0.65 | not run | Table 4 (via `L0_read.md`) |
- **Verdict:** not tested, no strength (only L0 was run)
- **Where it holds:** not tested

### C2: Kernel baselines degrade smoothly, so the transformer is not one of these kernel estimators
- **Claim:** "These kernel methods degrade smoothly under scale shift, while the transformer's abrupt, cliff-shaped collapse becomes orders of magnitude worse under moderate shifts. Thus, the assumption that the transformer executes one of these kernel estimators does not explain the observed failure." (Sec. 3, "Comparison with kernel baselines"; Table 1)
- **Compared against:** Nadaraya–Watson (RBF), KRR (RBF), KRR (polynomial kernel) on the same in-context examples; RBF length scale tied to std(x) of the training grid, KRR ridge 10⁻³, "No hyperparameter tuning was performed on the out-of-distribution test conditions" (App. C). The polynomial kernel's degree and offset are not stated. Same degree-1 transformer as C1.
- **Concerns:**
  - `selective_reporting`: open. Table 1 is degree 1 only.
  - `weak_statistics`: open. Single numbers with no spread in Table 1.
  - `unequal_tuning`: none found. Kernel settings were fixed in advance and not tuned on OOD data (App. C); if anything this favours the transformer.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Transformer, degree 1, MSE, σ=1 / 2 / 3 / 5 / 7 / 10 | 9×10⁻⁶ / 0.04 / 0.62 / 4.29 / 10.36 / 27.06 | not run | Table 1 (via `L0_read.md`) |
  | NW (RBF), MSE, σ=1 … 10 | 2.3×10⁻² … 2.75 | not run | Table 1 (via `L0_read.md`) |
  | KRR (RBF), MSE, σ=1 … 10 | 0.002 … 0.230 | not run | Table 1 (via `L0_read.md`) |
  | KRR (Poly), MSE, σ=1 … 10 | 2.2×10⁻⁵ … 2.3×10⁻³ | not run | Table 1 (via `L0_read.md`) |
- **Verdict:** not tested, no strength (only L0 was run)
- **Where it holds:** not tested

### C3: Final normalization bounds the output; removing it does not restore ICL under shift
- **Claim:** "Final normalization bounds the readout representation, causing predictions to saturate at fixed boundary values. Removing it eliminates this hard bound, but does not restore reliable ICL under distribution shift." (Sec. 1, (i)); Theorem 1 "there exists a constant $B>0$ such that $|\hat g(x)|\le B$ for all inputs $x$" (Sec. 4.1); the model retrained without final normalization "achieves excellent in-distribution performance [...] yet its error still grows sharply under coefficient scaling" (Sec. 4.2; Table 2)
- **Compared against:** the standard final-LayerNorm degree-1 model (C1). Variants: norm removed at test time; retrained without final norm; final-LN γ scaled or frozen (Table 12). Least squares and KRR as references for r(α) (Fig. 4).
- **Concerns:**
  - `weak_statistics`: open. One retrained model each, no spread (Tables 2, 12). The no-final-norm model is better at σ=2 (0.025 vs 0.04) and worse at σ=10 (35.98 vs 27.06); without training seeds, these differences cannot be told from noise.
  - `selective_reporting`: open. A normalization-placement table is hidden from the compiled paper (`\hidden{...}`, label `norm-placement`). Its No-Norm row beats Pre-Norm at every σ>1 (σ=2: 3×10⁻³ vs 0.04; σ=10: 25.44 vs 27.06). Visible only in the source.
  - `paper_code_mismatch`: open, to check at L1 (how "no final norm" is implemented and whether the model is otherwise identical).
  - Note: Theorem 1 holds by construction for any bounded normalization and continuous decoder; it shows a bound exists, not that it causes the σ=2–3 degradation, which the paper itself says (Sec. 4.1).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Final norm, MSE, σ=1 / 2 / 3 / 10 | 9×10⁻⁶ / 0.04 / 0.62 / 27.06 | not run | Table 2 (via `L0_read.md`) |
  | No final norm (retrained), MSE, σ=1 / 2 / 3 / 10 | 4.4×10⁻⁶ / 0.025 / 0.63 / 35.98 | not run | Table 2 (via `L0_read.md`) |
  | Norm removed at test time, MSE | 434 … 1558 | not run | Table 2 (via `L0_read.md`) |
- **Verdict:** not tested, no strength (only L0 was run)
- **Where it holds:** not tested

### C4: Attention concentrates on few tokens under shift (score gap ↑, effective context ↓)
- **Claim:** "This gap increases sharply as the input distribution shifts farther from its training support" and "For the degree-1 model, the first-layer mean ECS decreases under distribution shift, reaching approximately $1.8$ at $\sigma=9$." (Sec. 5; Fig. 5); "Controlled experiments, architectural ablations, targeted interventions, and theoretical analysis provide strong evidence for both mechanisms" (Abstract)
- **Compared against:** the model's own attention at σ=1. Causal tests: post-hoc softmax temperature (Table 13) and retraining with temperature softmax, linear attention, sparsemax, 1.5-entmax, CosFormer (Table 14).
- **Concerns:**
  - `selective_reporting`: open. The attention diagnostic uses a query-input shift ("query ~ U(-σ,σ), context in-distribution", Fig. 5), while the cliff (C1) and all intervention tables use a coefficient shift (Tables 3, 13, 14). First layer only.
  - `weak_statistics`: open. "5 seeds" in Fig. 5 is not said to be training or evaluation seeds (*inferred*: evaluation seeds on one model).
  - Evidence gap: open. No intervention that spreads attention fixes the failure (Tables 13, 14); linear attention, with no softmax concentration, gives the same curve (… 29.71 vs 27.06 at σ=10, Table 14). This weakens "strong evidence for both mechanisms".
  - `paper_code_mismatch`: open, to check at L1. Lemma 5 assumes one layer, no positional encoding, no normalization; the trained model is a 12-layer GPT-style model (*inferred*: learned positional embeddings).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Degree 1, first-layer mean ECS, σ=9 (query shift) | ≈ 1.8 | not run | Sec. 5, Fig. 5 (via `L0_read.md`) |
  | Linear attention (retrained), MSE, σ=1 … 10 | 9×10⁻⁶ … 29.71 | not run | Table 14 (via `L0_read.md`) |
  | Softmax attention, MSE, σ=10 | 27.06 | not run | Table 14 (via `L0_read.md`) |
- **Verdict:** not tested, no strength (only L0 was run)
- **Where it holds:** not tested

### C5: The failure survives training interventions and appears in 10-D nonlinear regression
- **Claim:** "This behavior persists across polynomial degrees and multiple training interventions, and in higher-dimensional nonlinear regression." (Abstract); "These interventions change the quantitative error levels but do not remove the qualitative failure pattern" (Sec. 3); "In distribution ($\sigma=1$), the model achieves an NMSE of $0.229\pm0.020$. [...] reaching $0.792\pm0.022$ at $\sigma=10$. [...] NMSE reaches $0.768\pm0.025$ already at $\sigma=3$" (App. "Higher-Dimensional Nonlinear ICL", Fig. 2)
- **Compared against:** the baseline degree-1 model under structured training, longer training, wider training support, degree schedules, MLP encoder/decoder, label normalization, a set regressor and a Transformer–ridge hybrid (Tables 6–11, 15; Figs. 9–12). For 10-D, only the zero predictor (NMSE = 1).
- **Concerns:**
  - `selective_reporting` (wording): open. U(-10,10) training gives 0.13 → 0.49 for σ=1→10 (Table 7) and the Transformer–ridge hybrid 7×10⁻⁴ → 0.08 (Table 15), yet these are framed as not removing the failure. The 10-D model is not "near-perfect in distribution" (NMSE 0.229 at σ=1).
  - `unequal_tuning`: open. Interventions reuse the baseline's learning rate and steps; U(-100,100) training gives 2217.84 at σ=1 (Table 7).
  - `weak_statistics`: open. Tables 6, 7, 11, 15 have no spread; 10-D ± is over test draws of "a fixed trained model".
  - `selective_reporting`: open. No classical baseline in the 10-D experiment.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | 10-D ReLU targets, NMSE, σ=1 / 3 / 10 | 0.229 ± 0.020 / 0.768 ± 0.025 / 0.792 ± 0.022 | not run | App. "Higher-Dimensional Nonlinear ICL", Fig. 2 (via `L0_read.md`) |
  | Trained on U(-10,10), σ=1 → 10 | 0.13 → 0.49 | not run | Table 7 (via `L0_read.md`) |
  | Trained on U(-100,100), σ=1 | 2217.84 | not run | Table 7 (via `L0_read.md`) |
  | Transformer–ridge hybrid, σ=1 → 10 | 7×10⁻⁴ → 0.08 | not run | Table 15 (via `L0_read.md`) |
- **Verdict:** not tested, no strength (only L0 was run)
- **Where it holds:** not tested

## 3. Paper vs code
Not run.

## 4. Reproduction
Not run.

## 5. Not tested
All five claims (C1–C5) are untested: only L0 (reading the paper) was run, so the code was not audited, no result was
reproduced and no test was written. Suggested first checks, from `L0_read.md`: at L1, compare the training settings in
App. C and the code version against the repository; at L2, retrain the degree-1 model and match Tables 3–4; at L3,
write a definition of "cliff" before testing C1/C2, measure attention under the coefficient shift for C4, and add
training seeds for the C3 comparison.

## 6. How to rerun
- Audit: `./audit.sh 2502.03503 --level L0`
- Test: no L3 test
- Environment: none

## 7. Provenance
- Paper: arXiv 2502.03503, LaTeX source `paper/src/neurips_2026.tex` and `paper/paper.pdf`, fetched 2026-12-15T18:48Z (`paper/SOURCE.txt`); arXiv version number not recorded. Table and figure numbers were counted from the source (*inferred* to match the PDF).
- Code: https://github.com/omyokun/icl-generalization, not downloaded, no commit pinned
- Logs: `papers/2502.03503/logs/`
