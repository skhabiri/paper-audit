# Rule review: Generalized Priority-Aware Shapley Value (2605.15018)
Reviewed 2026-12-14 by a separate agent. Rule file reviewed: L3_rule.md as it stands now.

## C1: GPASV is the unique ROV satisfying GSCF + GWP + PVF, and reduces to PASV on a DAG
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | "The only ROV satisfying GSCF + GWP + PVF is GPASV." is `main.tex:386` (Thm 1). The DAG sentence is `main.tex:437` and matches word for word. The Sec. 3.2 "equal nonzero ω's" sentence (`main.tex:306`) is correctly kept as context only. |
| Scope | yes | The rule judges PVF, the Thm 2 limit and the DAG→PASV reduction. It says Thm 1 uniqueness is not testable, which matches the brief's "cannot show" line. The quote allows any DAG, so testing unequal weights is in scope. |
| Computable | yes | Every condition is a TV or a max abs difference with a numeric threshold. "Holds", "does not hold" and "inconclusive" are all defined. With integer weights the gaps are at least 1, so β=50 gives a margin of about e^-50 against the 1e-6 threshold. |
| Reference | yes | R is written fresh from the paper. It is checked by hand cases (r1) and by the appendix example (r2), whose ratio 2λ5/(λ3+λ5) and edge list match `appendix.tex:153-186` and the tikz file. The authors' `log_unnormalized_pmf` (`sampler.py:142-173`) with lam=-log λ matches the paper's formula. |
| Scale and noise | yes | The check is deterministic brute force at n≤6, within the brief's scale. There is no seed noise. The TV decrease check has a slack. |
| Fairness | n.a. | No baseline is being compared. |
- **Change needed:** none. A suggestion, not a requirement: the first line of the C1 verdict should read "Thm 1 uniqueness: not tested", as the rule already requires in prose.

## C3: surrogate methods improve accuracy in most cases but carry runtime and memory overhead
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | The "Key takeaway" sentence is at `main.tex:546`. The Table 1 caption wording ("matched utility budgets", "Permutation reports runtime only") is at `main.tex:521-523`. The Table 1 values cited for Q vs L (26.51 vs 26.49 s; 46.72 vs 46.89 s) match `main.tex:536-537`. |
| Scope | no | (1) The claim says "*remarkable* runtime and memory overhead". Part B only tests direction (surrogate mean time greater, intervals not overlapping). A surrogate 1.05× slower would count as "slower", and the rule lets it pass a claim about remarkable overhead. The rule also never lists the magnitude as "reported but not judged". (2) Part B' is the only memory test. It is quad vs lin only, and the surrogate-vs-permutation memory overhead is not stated as judged or not judged. (3) The rule says "most" is read as a share of at least 0.6 (20/32), but B' needs 13/16 = 0.81, which is not the stated reading, and its "does not hold" side (lin-larger ≥ 9, i.e. 0.56) is stricter than the 0.6 reading from the other side. |
| Computable | yes | Counts, thresholds, the order of checks and the tie limits are all fixed. A mixed result is reported part by part. |
| Reference | no | Errors are `final_are` against the "exact target" (the closed-form GPASV of the synthetic games). The rule checks that two pickles agree with each other, but nothing checks the closed-form target itself, for example against R's brute-force GPASV at small n for both scenarios (line DAG and DAG of cycles). A wrong target changes the accuracy ordering. |
| Scale and noise | yes | 5 reps, t-intervals with df=4, and non-overlap are required for any win. Ties and weak margins (within 2 of a threshold) are handled. The rule discloses that it was written after the L2 summaries were read and caps the strength at moderate. The n≤128 scope is stated. |
| Fairness | no | (1) Under the "uncharged" time accounting the permutation time includes the value chain's burn-in and sampling, while the surrogate time excludes it. That is not a like-for-like comparison, so it cannot be a co-equal gate: it can only make B "faster" for reasons of bookkeeping. The "charged" accounting is the comparable one and is the one that mirrors the paper's Table 1. (2) The allotted budget B is judged, but the surrogates spend only 1–17% of B. If part A would flip under the spent-budget comparison, the claim ("matched utility budgets") is not settled, yet that comparison is reported only. |
- **Change needed:**
  1. Part B: make the *charged* accounting the judged one and report the uncharged one as "reported but not judged". Or, if both stay, state why the uncharged one is comparable.
  2. Part B: add a magnitude condition so that "remarkable" is judged, for example a pair counts as "slower" only if the mean ratio (surrogate/permutation, charged) is at least 2 and the intervals do not overlap. Or add to "Reported but not judged" the sentence "the size of the overhead is not judged; 'remarkable' is not tested", and have the verdict file say so in its first line.
  3. B': align the thresholds with the stated 0.6 reading (holds at quad-larger ≥ 10 of 16), or give the reason for 13. State that surrogate-vs-permutation memory is not judged (the paper's table shows no permutation memory).
  4. Add a reference check of the exact target: for both scenarios at small n (n ≤ 7), compare the code's closed-form target against brute-force GPASV (R from C1) to 1e-8. If it fails, part A is inconclusive.
  5. Part A: if the verdict on the allotted budget and the verdict on the spent-budget comparison (when it reproduces) point in different directions, part A is *inconclusive*. Otherwise state that A is a verdict on the allotted budget only, in its first line.

## C2: greedy initialization significantly speeds up mixing
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | "In particular, we find that our greedy initialization method (Algorithm 1) can significantly speed up mixing." is `main.tex:492`. The "competitive" sentence is correctly left unjudged. |
| Scope | yes | The rule judges direction and statistical distinguishability per cell, not the size of the speed-up. The "can" and "representative setting" issue is handled by judging breadth across cells. This is a reading of the claim, and it is disclosed. The conditional-on-graph-draws limit is stated. |
| Computable | yes | Per-record win/loss/tie, an exact binomial p, and k/m thresholds. All three outcomes are defined. A reference check reproduces L2's medians and counts. |
| Reference | yes | The L2 medians and record counts are reproduced from the pickles (a loading check). There is no other reference. |
| Scale and noise | yes | The 1–3 graph draws per cell limit what can be shown, and the rule says so. The consistency-across-graphs condition and the weak-strength triggers (p near 0.05, single-graph cells, over 25% censored) account for the noise. m=11 is expected, and m<6 is inconclusive. |
| Fairness | yes | Greedy and random are matched per record (same graph, λ, ω, init rep), with the same chains and horizon. |
- **Change needed:** none.

## Decision
Verdict: CHANGES NEEDED

Reviewed rule sha256: bf6e84cf6fc1cf5f041012da067467d32972c3ebba6a49967417f09277c9b9cc
