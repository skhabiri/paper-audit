Review the draft test rule in `{{P}}/L3_rule.md`. You are an independent reviewer: another agent wrote the rule
and you did not. Your answer decides whether the test runs without a person reading the rule, so be strict:
when in doubt, ask for a change.

Read `{{P}}/L3_rule.md`, `{{P}}/brief.md`, `{{P}}/L0_read.md`, and the paper itself (`{{P}}/paper/src/` if it
exists, else `{{P}}/paper/paper.pdf`) to check each quote. You may read `{{P}}/L1_code.md`, `{{P}}/L2_reproduce.md`
and the code. Do not read `{{P}}/logs/`: judge the rule on its own, not the reasoning that produced it.
**Do not edit any file except `{{P}}/rule_review.md`.** Run nothing.

For each claim in `L3_rule.md`, check:

1. **The quote.** Is it the paper's exact words, at the place given, and is it the claim the brief selected?
2. **Scope.** Does the rule judge only what the quoted words commit to (the quantity, the comparison, the
   threshold), nothing they do not? A rule that fails a claim on a quantity the claim never bounded, or passes it
   by ignoring part of what it says, needs a change. Quantities shown only for context must be listed as
   "reported but not judged".
3. **Computable.** Is every condition a number the test will write to `results/`, with no judgement left to the
   agent after the run? Are "holds" and "inconclusive" defined as well as "does not hold"?
4. **The reference.** If correctness is judged against a reference, is the reference itself checked (for example
   against higher precision or a brute-force version)?
5. **Scale and noise.** Can the test, at the brief's scale and seeds, show the effect? Does the rule account for
   seed noise, so a small margin cannot decide the verdict? Does it respect the brief's "cannot show" line?
6. **Fairness.** Are the authors' method and any baseline run under comparable conditions (tuning, budget,
   hardware), as the claim's own setting requires?

Write `{{P}}/rule_review.md` in exactly this shape:

```
# Rule review: <paper title> (<id>)
Reviewed <UTC date> by a separate agent. Rule file reviewed: L3_rule.md as it stands now.

## C<n>: <claim name>
| Check | OK? | Finding |
|---|---|---|
| Quote | yes / no | ... |
| Scope | yes / no | ... |
| Computable | yes / no | ... |
| Reference | yes / no / n.a. | ... |
| Scale and noise | yes / no | ... |
| Fairness | yes / no / n.a. | ... |
- **Change needed:** <the exact change, or "none">

## Decision
Verdict: ACCEPT
```

The last line is `Verdict: ACCEPT` only if every check of every claim is "yes" or "n.a." and no change is needed;
otherwise it is `Verdict: CHANGES NEEDED`. The script reads that line. End your turn when the file is written.
