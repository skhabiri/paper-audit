# Rule review: The Multi-Block DC Function Class: Theory, Algorithms, and Applications (2604.17560)
Reviewed 2026-12-15 by a separate agent, round 1 (draft). Rule file reviewed: L3_rule.md as it stands now.

## C1: Monomial worked example (30 atoms DC, 4 / 9 atoms BDC)
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | Matches `main.tex:397-405` word for word (checked against the source); the theorem text at `main.tex:379-392` matches. This is the C1 the brief selected. I checked the identity by hand: the θ3^6, θ3^4θ4^2 and θ4^6 coefficients cancel, and the θ3²θ4⁴ coefficient is 3600, so 4·3600/14400 = 1. Directions give 2 + 7 atoms. The rule's expected (a) and (b) results are right. |
| Scope | no | The rule can never fail the "at least 30" lower bound. See R1.2. Splitting the claim into (a)–(e) is otherwise within the quoted words, and the rule explicitly excludes the abstract and "exponentially". |
| Computable | no | The identity is transcribed by hand from the TeX, and a transcription error would give a false "(a) does not hold". See R1.1. Otherwise every branch is computed; the ordering settles ties. |
| Reference | yes | R1–R4 give a wrong-identity rejection, two independent r_f implementations, hand values (r_f(xy)=2 and r_f(x²y²)=3 are right) and exact expansion of every construction. The lower bound has no independent check beyond r_f, and the rule says so. |
| Scale and noise | yes | Exact and deterministic. The unit counts are right: 1+2+3+5+6+9+11+15+18+23 = 93, and 26 for s≤6. |
| Fairness | n.a. | |
- **R1.1** [blocking] C1 (a),(b) computable: the identity is "transcribed from `tex:401-405`" and "human-checked", but no person reads the log before the verdict. A typo in the agent's transcription (a coefficient or a sign) makes (a) "does not hold" and the C1 verdict DOES NOT HOLD for a reason that is not the paper's. Change: in Rule step 1, require the script to read `paper/src/main.tex` lines 401-405 itself and extract every number and sign from the TeX text (regex or `sympy.parsing.latex`). It must assert that the extracted terms equal the transcribed list. A mismatch gives INCONCLUSIVE, not "does not hold". Alternatively, build the term list only from the parsed TeX.
- **R1.2** [blocking] C1 (c) and (e) scope/computable: the claim is a *lower* bound ("requires at least 30", "matches the lower bound"). The only way the exact computation can refute it is a valid decomposition with fewer atoms than the bound. The rule has no such failure condition. (c) is "holds if bounds both 30 and the construction has ≤ 30 atoms", so a construction with 20 atoms passes. (e) fails only on count above the upper bound, r_f above the construction, or r_f above the upper bound. Change: add to (c) "does not hold if the exactly verified construction has fewer than 30 atoms (it must have exactly 30 to hold)". Add to (e) "does not hold if, for an even-s monomial, the verified construction has fewer atoms than the theorem's lower bound $\prod_{i\ge2}(b_i+1)$; for odd s, construction count ≠ $\prod(b_i+1)$ in either direction". List any such monomials.
- **R1.3** [advisory] C1 (c): by my count of divisors, r_f for b=(1,1,2,4) is probably about 10 to 12, far below 30. If so, (c) "holds" only by arithmetic on the theorem plus a construction. State in VERDICT.txt that (c)'s "at least 30" is then unverified, and make the line the reader sees first say "lower bound not independently confirmed" rather than only "holds".
- **R1.4** [advisory] C1 overall: Acc-D gives 2+2+1+1 = 6, so (d) will differ between accountings, and the overall verdict will be PARTLY HOLDS before any run. The text also says (d) "counts as not holding as stated" while the overall rule says PARTLY HOLDS. Say in one sentence that these agree: (d) not holding as stated is what makes the verdict PARTLY HOLDS.

## C2: ReLU-network BDC structure
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | Matches Theorem `thm:bdc-struct-Relu`, `main.tex:579-582`, exactly. |
| Scope | yes | The rule judges nonnegativity, convexity in each block and A−B=F, and nothing more. It correctly keeps g, h and float32 out of the verdict. The recursion in the code matches the box at `main.tex:522-574`, including `relu(b)` / `relu(-b)` in the output layer. |
| Computable | yes | Order is INCONCLUSIVE (control/NaN), then DOES NOT HOLD, then numerical band, then gate, then HOLDS. Every branch is reachable. Counterexamples decide before the gate, which is right for a universal claim. |
| Reference | yes | The plain forward is an independent path. C-neg shows the tester can see non-convexity. |
| Scale and noise | yes | The thresholds 1e-6 and 1e-10 are far from float64 rounding, and a middle band is declared inconclusive. Lines share weights and inputs, and the rule says so. |
| Fairness | n.a. | |
- **R1.5** [advisory] C2 C-ref: the text says "float64 `relu_bdc_AB` on a 3-layer toy net … as an error below 1e-5 in float32". Say which precision the toy check runs in (float32, to compare with the authors' 7.451e-08), and how the toy weights and seed are chosen, since the authors' net at `NN:286-287` is not specified.
- **R1.6** [advisory] C2 scale: float64 on 13 blocks × 2000 lines × 3 evaluations of an unmodified `relu_bdc_AB` (for M1 about 10 TFLOP for the first block alone) will probably not fit in the 1 h wall clock together with float32 and C1. The gate at 500 lines is reachable, but to avoid INCONCLUSIVE (incomplete) interleave blocks (a round of lines across all 13 blocks) rather than finishing blocks one by one.

## Decision
Verdict: CHANGES NEEDED

Review round: draft 1
Reviewed rule sha256: 8b26292c7ecfa788b874ee03b489d31d9792c3535e153515c39f45d869c98fd4
