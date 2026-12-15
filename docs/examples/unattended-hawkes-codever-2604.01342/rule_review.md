# Rule review: Massively Parallel Exact Inference for Hawkes Processes (2604.01342)
Reviewed 2026-12-15 by a separate agent, round 2 (draft). Rule file reviewed: L3_rule.md as it stands now.

## Earlier points
- R1.1: resolved: the decisive R1/R2 error is now the paper's formula `|a-b|/(|b|+1e-12)` over all entries with no exclusion; the filtered version is reported only (C1 Test, Reported list).
- R1.2: resolved: rules 4 and 5 now say "all cells that ran (at least the rule-2 counts plus N=1e6)", so a memory-skipped cell no longer leaves a gap.
- R1.3: resolved: rule 1 is the R1 "does not hold" test with no reference use; a reference or float64-dtype failure only gives rule 3 (R2 inconclusive).
- R1.4: noted: the epoch-10 subset statement is now in the Test.
- R1.5: noted: the reference check now writes tensor, entry index and |b| on failure.
- R1.6: noted: the C2 Test now states the scan timing includes the backward pass and the numba loop computes the same four outputs.

## C1: exactness of the scan against the sequential recurrence
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | Unchanged since round 1 (`main.tex:527`, Table at `main.tex:853-875`). |
| Scope | yes | Decisive error now uses the paper's formula with no exclusion; log-likelihood stays unjudged. |
| Computable | yes | Rules 1 to 5 are ordered and every case is reachable: R1 failure first, then coverage, then R2 inconclusive, then holds as worded / holds. |
| Reference | yes | seq-f64 is checked against naive-f64 and scan-f64 at 1e-9, with dtype checks. |
| Scale and noise | yes | Cells follow the brief; strength is defined (within 2x of the threshold). |
| Fairness | n.a. | |
| Code tested | yes | Paper-era 8b34e6a decides, with a defined fallback; B and P are reported. |
- No findings.

## C2: scan is "orders of magnitude" faster than the alternatives
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | Unchanged. |
| Scope | yes | Only a compiled CPU loop is judged; the GPU claim is excluded in the first verdict sentence. |
| Computable | yes | Branches for S1/S8, ties, "mixed" and spread are defined. |
| Reference | yes | Numba loop and scan are checked against the Python seq at N=2^12 (<= 1e-3). |
| Scale and noise | yes | Spread rule and 50-200 weak band defined. |
| Fairness | yes | The same four outputs are timed on both sides, with the same warm-up and median. |
| Code tested | yes | The pinned code, as the brief says, and the rule states this. |
- No findings.

## C3 and C4
- No findings. No rule is written, and the brief marks both as left out.

## Decision
Verdict: ACCEPT

Review round: draft 2
Reviewed rule sha256: ff17b39f808aed1f0d5f1011e47a87303506c79d27c3cb0abb9eec3b8a4066e5
