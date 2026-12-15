# Response to papers/2604.01342/rule_review.md (stage draft, round 1)
- R1.1: counter. C2 rule 2 now lists every offending entry (quantity, N, seed, index, |x*|, error) before the verdict, and marks a "does not hold" weak if all have |x*| < 1e-6. I did not add a floor that drops entries, because that would loosen the rule; the cost is a weak label instead of a changed verdict.
- R1.2: accept. First line of the C2 VERDICT prints the fraction of units above the paper's 1e-5/1e-4 thresholds for B and C (reported only).
- R1.3: accept. C1 rule header and verdict sentence: the verdict is X=b only; X=c is a separate line labelled "baseline-strength check (not the paper's alternative)" and does not enter the verdict.
- R1.4: accept. Asymmetry stated in C1 after the rule.
- R1.5: accept. C3 Test: data generated in a separate process and saved to disk; the fit process only loads and fits; baseline RSS is taken after load, before the fit.
- R1.6: accept. rho_net printed next to rho (reported only).
- R1.7: counter. New Mem step 0: a cap stop at 2^19 or 2^20 with RSS(2^17) < 3 GB is "does not hold (cap reached)". The 2^19 case rests on an *inferred* assumption that peak RSS does not fall with N. If RSS(2^17) >= 3 GB it is inconclusive. Cost: relies on that monotonicity for the 2^19 case.
