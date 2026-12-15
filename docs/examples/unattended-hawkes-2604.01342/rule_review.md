# Rule review: Massively Parallel Exact Inference for Hawkes Processes (2604.01342)
Reviewed 2026-12-15 UTC by a separate agent, round 2 (draft). Rule file reviewed: L3_rule.md as it stands now.

## Earlier points
- R1.1: conceded: listing every offending entry before the verdict, plus a weak label when all have |x*| < 1e-6, handles the near-zero artifact without loosening the rule.
- R1.2: resolved: the first line of the C2 VERDICT now prints the fraction of units above the paper's thresholds for B and C.
- R1.3: resolved: the C1 verdict is X=b only; X=c is a separate line labelled "baseline-strength check (not the paper's alternative)" (rule header and closing paragraph).
- R1.4: resolved: the asymmetry is stated after the C1 rule.
- R1.5: resolved: data are generated in a separate process and the fit process only loads and fits; the baseline is taken after load.
- R1.6: resolved: rho_net is printed next to rho.
- R1.7: conceded: step 0 (cap reached, with RSS(2^17) < 3 GB) is a reasonable counter. The 2^19 case rests on an *inferred* monotonicity, which the rule says.

## C2: Exactness of the likelihood
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | Unchanged since round 1. |
| Scope | yes | The paper's thresholds are reported only. |
| Computable | yes | The branches are ordered. The offending-entry listing is added. |
| Reference | yes | Float64 loop checked against the naive formula. |
| Scale and noise | yes | Unchanged. |
| Fairness | yes | B and C are both float32 against the same float64 truth. |
- No findings.

## C1: "By far the most performance efficient"
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | Unchanged. |
| Scope | yes | The verdict is on X=b only. The untested alternatives are stated. |
| Computable | yes | The branches are ordered, and ties are defined. |
| Reference | yes | Normwise check at N=2^10. |
| Scale and noise | yes | Repeat spread guard and pairwise ratios. |
| Fairness | yes | Two accountings; the threads are stated. |
- No findings.

## C3: Linear time scaling and constant memory under batching
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | Unchanged. |
| Scope | yes | Batched region only, and the numeric limits are the rule's own. |
| Computable | yes | The Mem branches 0-4 are ordered, and the cap case is defined. |
| Reference | yes | Simulator checked against the library's `simulate`. |
| Scale and noise | yes | 1 seed, declared weak. |
| Fairness | n.a. | |
- **R2.1** [advisory] C3 Mem step 0: if the 2^19 point is stopped by the cap, the 2^20 point is "missing" and the rule treats it as at least as large. This is stated as inferred, so it is acceptable. No change needed.

## Decision
Verdict: ACCEPT

Review round: draft 2
Reviewed rule sha256: a43e2c13dd2d2f907c1319baa222d09066200704fcaf253e2a5edd3744b20708
