# L3 test: The Multi-Block DC Function Class: Theory, Algorithms, and Applications (2604.17560)

Run: L3_test, unattended, fresh (first line of `logs/env_20261215T024755Z_L3_test.txt`). Approved rule: `L3_rule.md`, approved 2026-12-15T02:47:55Z (`approvals/`), sha256 6e1d30bcd9eb2bf193fcb102f93307d0d64bff08ccce9e74bee7725efa7f37e3 (checked equal before this run).
Result folders (all newly computed in this run, nothing reused): `results/20261215T025834Z_full/` (full, meta.json present) and `results/20261215T025630Z_quick/` (quick, run first, same code). Entry script: `work/run_l3.sh quick|full`. Hardware: CPU only, 8 threads, container (no GPU), torch 2.15.0+cu132 run on CPU, python 3.14.10, numpy 2.4.6, sympy 1.14.0. Full run wall time 1241 s (`results/20261215T025834Z_full/meta.json`); log `logs/L3_c1c2_full_*.log`.

## Notes (brief, allowed changes, limits)
- Only C1 and C2 are marked `[x]` in the brief; the other claims (C3, C4, C5) were not tested and nothing is said about them.
- Brief "can show / cannot show" for C1: *can show* whether the identity is correct and uses the stated number of atoms, and whether the stated lower bound is consistent with flattening ranks; *cannot show* that the bound is tight, or anything outside monomials with power atoms.
- Brief "can show / cannot show" for C2: *can show* exactness and convexity on random nets at the sizes used, and how large float32 cancellation gets; *cannot show* convexity at trained weights, or all inputs (random sampling only).
- Allowed-without-asking changes used: none of the brief's list. Environment fix: `uv add sympy` and `uv sync` in `work/` (the lock was re-resolved by uv on this Linux machine; torch 2.15.0).
- Deviations that I made while applying the rule, listed so they are visible:
  1. **C2 float64 lines per block: 600, not 2000.** The rule's design (interleaved rounds, gate 500) allows stopping at the clock. The 1 h wall clock of the brief made me set a 1000 s float64 budget (script stops at the first round boundary after the budget once the gate is met); it stopped at 600. Gate (500) met on all 13 blocks. float32 convexity: 200 lines per block (script cap, rule does not fix the number).
  2. C-neg uses 20 lines per block (line indices 100000-100019, same draw scheme); the rule did not fix the number.
  3. Acc-D for the one-variable block θ4⁴: the theorem's bounds are 1 ≤ N ≤ 2 (`work/l3_c1.py`, log `(d) block th4^4 theorem N bounds (1, 2)`); the rule says "θ₄⁴ → 1", which is also obvious since θ⁴ is itself one atom. I used N=1 (the rule's value). With N=2 for θ⁴ the sum would be 7, not 6; the verdict (not 4) is the same.
  4. "Reported, not judged" item *CE decomposition |CE-(g-h)|* in float64/float32 was **not computed** (only nonnegativity/convexity of g and h per block, float64). Not part of any verdict.
  5. Constructed atom count in (c),(e) is the count of v↔b−v pairs (rule: "after pairing"); the merged-collinear count is in `c1_table.csv` and equals the pair count in the worked monomial (30).

## C1: Monomial worked example: 30 atoms for DC, 4 / 9 atoms for BDC
- **Rule:** as in `L3_rule.md` C1 (approved 2026-12-15T02:47:55Z, sha256 6e1d30bcd9eb2bf193fcb102f93307d0d64bff08ccce9e74bee7725efa7f37e3), word for word:

- **Rule (checked in this order; the first that applies decides each part):**
  1. If any reference check R1–R4 fails, or a computation errors or does not finish, or the number of monomials checked is not 93 (`full`) / 26 (`quick`): verdict **INCONCLUSIVE**.
  2. Per part:
     - (a) holds if the difference polynomial is exactly 0; otherwise does not hold.
     - (b) holds if the counts are exactly 2 and 7; otherwise does not hold.
     - (c) arithmetic and construction: holds if the theorem's bounds are both 30 and the exactly verified construction has exactly 30 atoms; does not hold if the construction has more than 30 atoms, or fewer than 30 atoms (a valid decomposition below the claimed lower bound refutes "at least 30"), or $r_f>30$ (contradicts the theorem's upper bound). **The lower bound "at least 30" is reported as "independently confirmed" only if $r_f=30$**; otherwise as "rests on the theorem, not independently confirmed, $r_f=\dots$". The latter is neither a pass nor a failure. If $r_f<30$, the first line of VERDICT.txt for (c) reads "lower bound not independently confirmed" (with $r_f$), not only "holds".
     - (d) Acc-D: holds if sum = 4; does not hold if sum ≠ 4. Acc-B: holds (4 by construction). The part (d) verdict **stands only if the two accountings agree**; if they differ the verdict for (d) is "depends on accounting: Acc-D = <sum>, Acc-B = 4" and the part counts as **not holding as stated** under the paper's own atom definition (`tex:372-377`), and is reported as such. (This agrees with the overall rule: (d) "not holding as stated" when the accountings differ is exactly what makes the overall verdict PARTLY HOLDS; with Acc-D = 6 expected, that verdict is foreseeable.)
     - (e) holds if, for all 93 monomials, constructed count is between the theorem's lower bound $\prod_{i\ge2}(b_i+1)$ and upper bound inclusive (even s), or equals $\prod(b_i+1)$ (odd s; above or below fails), and $r_f\le$ constructed count, and $r_f\le$ theorem's upper bound. Does not hold if any monomial violates one of these, including an even-s construction with fewer atoms than the lower bound (list them). Monomials with $r_f<$ the theorem's lower bound are counted and listed as "lower bound not independently confirmed", not as failures.
  3. Overall verdict, from the parts: **HOLDS** only if (a),(b),(c),(e) hold and (d) holds under both accountings. **DOES NOT HOLD** if any of (a),(b),(c),(e) does not hold. **PARTLY HOLDS** if (a),(b),(c),(e) hold and (d) differs between accountings. The first line of VERDICT.txt states the per-part results and repeats: "the size is not judged; 'exponentially' is not tested". Strength: exact symbolic results are not statistical; a "holds" for (e) covers only the 93 monomials with $n\le4$, $s\le10$, and the power-atom dictionary; and (c)'s lower bound is only as strong as $r_f$ allows, which the verdict must state.
- **Amendments:** none
- **Results:** (all newly computed; source `results/20261215T025834Z_full/c1_verdict.txt`, `c1_log.txt`, `c1_table.csv`, `c1.json`)

  | Setting / part | Paper | Ours | Source file |
  |---|---|---|---|
  | (a) identity − monomial (exact, sympy) | identity equals θ1θ2θ3²θ4⁴ | difference is the zero polynomial (R5: terms parsed from `tex:401-405` equal the transcribed list; note the θ4⁶ coefficient is −8·420 = −3360) | `c1_log.txt` |
  | (b) atoms in identity | 2 + 7 = 9 | 2 and 7 (9) | `c1_log.txt` |
  | (c) DC atoms for θ1θ2θ3²θ4⁴: theorem bounds | "at least 30", matches lower bound | lower = upper = 30; exact polarization construction has 30 atoms (60 vectors paired; merged-collinear 30), expands exactly to the monomial | `c1_log.txt`, `c1_table.csv` (row WORKED) |
  | (c) flattening rank r_f (independent lower bound) | – | **r_f = 12** (differentiation and counting formula agree) → "at least 30" is **not independently confirmed**, it rests on the theorem | `c1_log.txt` |
  | (d) "only 4 atoms", Acc-B (one term per block) | 4 | 4 | `c1_verdict.txt` |
  | (d) Acc-D (paper's own power-atom dictionary: θ1→2, θ2→2, θ3²→1, θ4⁴→1) | 4 | 6 (θ=¼[(θ+1)²−(θ−1)²] checked exactly; r_f(θ·t)=2) | `c1_log.txt` |
  | (e) 93 monomials, n≤4, s≤10: construction within theorem bounds (even) / equal to ∏(b_i+1) (odd), r_f ≤ construction, r_f ≤ upper | consistent | 0 violations in 93 | `c1_verdict.txt`, `c1_table.csv` |
  | (e) r_f below the theorem's lower bound | – | 82 of 93 ("lower bound not independently confirmed"); r_f equals the lower bound for 11 | `c1.json` (`n_rf_below_lo` 82, `n_rf_eq_lo` 11) |
  | Reference checks R1–R5 | – | all pass | `c1_log.txt` |
  | quick (26 monomials) | – | same verdict, PARTLY HOLDS | `results/20261215T025630Z_quick/c1_verdict.txt` |

- **Verdict:** **PARTLY HOLDS** (exact symbolic, no statistics). (a), (b), (c) (construction and arithmetic), (e) hold; (d) depends on accounting (Acc-D = 6, Acc-B = 4), so "only 4 atoms" does not hold as stated under the paper's own atom definition (`tex:372-377`) though it holds if each block counts as one term. Strength of the weak points: (c)'s lower bound "at least 30" is only as strong as the theorem: flattening rank gives 12, so the independent lower bound is 12, not 30. (e) covers only the 93 monomials, n≤4, s≤10. The size is not judged; "exponentially" is not tested.
- **Kind of problem:** `numerics`/measure mismatch: "4 atoms" counts the degree-1 blocks θ1, θ2 as one atom each, while the paper's atom dictionary needs two for each (odd case, N = 2); the stated "9" is the identity's own count, not shown minimal.
- **Where the claim holds:** the identity is exactly correct and has 2 + 7 atoms; the DC construction with exactly 30 atoms exists and the theorem's bounds are both 30 for this monomial; the theorem's bounds are consistent with 93 small monomials; "4" holds if a block's one-variable term counts as one atom.
- **Rerun:** `bash papers/2604.17560/work/run_l3.sh quick` (C1 and C2; `full` for the reported numbers)

## C2: ReLU-network BDC structure (A, B nonnegative, convex in each block, F = A − B)
- **Rule:** as in `L3_rule.md` C2 (approved 2026-12-15T02:47:55Z, sha256 6e1d30bcd9eb2bf193fcb102f93307d0d64bff08ccce9e74bee7725efa7f37e3), word for word:

- **Rule (checked in this order; the first that applies decides):**
  1. **INCONCLUSIVE** if C-neg or C-ref fails, or any value is NaN or inf, or the script errors.
  2. **DOES NOT HOLD** if, in float64, any of: (i) any entry of A or B is negative; (ii) any coordinate violates midpoint convexity with $\rho>10^{-6}$ (list model, block, line, scale); (iii) $e>10^{-10}\,S$ for any model. A single such counterexample suffices (the claim is universal). These thresholds are far above float64 rounding (about $10^{-15}$ relative) and so are not noise. The cutoff $10^{-6}$ and $10^{-10}$ are chosen before seeing any result.
  3. **INCONCLUSIVE (numerical band)** if, in float64, some violation has $10^{-10}<\rho\le10^{-6}$ or $10^{-12}S<e\le10^{-10}S$: this cannot be told from rounding and is not counted either way.
  4. **INCONCLUSIVE (incomplete)** if the completeness gate is not met on all 13 blocks.
  5. Otherwise **HOLDS (sampled, float64)**. Strength: no counterexample in about $13\times2000$ lines (`full`) at three architectures and one weight draw each; this is evidence from random sampling, not a proof, and it does not cover trained weights or adversarially chosen lines. In `quick` the same words with 100 lines: weak evidence.
  - Ties: n/a (no comparisons between methods). A float32 failure never changes the verdict; the verdict line states the float32 outcome.
- **Amendments:** none
- **Results:** (all newly computed; source `results/20261215T025834Z_full/c2_verdict.txt`, `c2.json`, `c2_raw.json`, `c2_log.txt`)

  | Setting | Paper | Ours | Source file |
  |---|---|---|---|
  | (iii) M1 (3072,1024,128,10) float64: e, S, e/S | A−B = F exactly | 1.75e-14, 5.095e+01, 3.4e-16 | `c2.json` exact |
  | (iii) M2 (3072,256,128,64,10) float64 | same | 3.29e-14, 1.291e+02, 2.6e-16 | `c2.json` |
  | (iii) M3 (6 linear layers) float64 | same | 7.00e-13, 3.388e+03, 2.1e-16 | `c2.json` |
  | (iii) float32 e/S (M1, M2, M3) | – (reported) | 1.97e-07, 1.22e-07, 9.08e-08 (e up to 3.08e-04 in M3) | `c2.json` |
  | (i) min of A and B, float64, over all evaluated points (13 blocks) | ≥ 0 | no negative entry (0 counterexamples) | `c2_raw.json`, `c2.json` |
  | (ii) midpoint convexity of A and B, float64, 600 lines per block × 13 blocks × 256 inputs × 10 outputs × (σ=1, σ=10) | convex | 0 violations with ρ>1e-6; 0 in band (1e-10, 1e-6]; max ρ over all = −1.99e-02 (negative = strictly convex with slack) | `c2.json` |
  | (ii) float32, 200 lines per block (reported) | – | 0 of 2600 lines with ρ>1e-6 | `c2.json` |
  | C-neg (plain logits, float64) max ρ | must be > 1e-6 | M1 0.980, M2 0.995, M3 0.991 → tester can see non-convexity | `c2_verdict.txt` |
  | C-ref (toy 16,8,5,3, float32) | 7.451e-08 (authors) | 2.235e-08 (< 1e-5) | `c2_verdict.txt` |
  | g, h (CE) midpoint ρ (reported, not judged) | – | max ρ ≈ −0.02…−0.1 on all 13 blocks (no violation) | `c2_verdict.txt` |
  | quick (100 lines, 32 inputs) | – | HOLDS, weak evidence | `results/20261215T025630Z_quick/c2_verdict.txt` |

- **Verdict:** **HOLDS (sampled, float64)**. No counterexample in 13 × 600 float64 lines (not the planned 2000; gate of 500 met) at three architectures with one weight draw each and 256 random N(0,I) inputs; exactness error is at float64 rounding (e/S ≈ 1e-16, 6 orders under the 1e-10 threshold) and the closest convexity slack is −2e-2, far from the 1e-6 threshold. This is a random-sampling result, not a proof; it does not cover trained weights, adversarial lines, or other inputs. Lines within a model share weights and inputs.
- **Kind of problem:** `numerics` hypothesis (float32 cancellation) not confirmed as a problem: in float32 e/S is about 1e-7 (rounding level) even though A and B reach 3.4e+03 in the 6-layer net; the claim is about real numbers and was not broken in float64 or in float32 (convexity).
- **Where the claim holds:** in all tested settings (3 architectures, 13 blocks, σ=1 and σ=10, N(0,1) biases).
- **Rerun:** `bash papers/2604.17560/work/run_l3.sh quick`

## Reused results
None. Everything above was computed in this run.

## Correction of earlier levels
None: no earlier level file contains a C1 or C2 number.
