Review the draft test rule in `{{P}}/L3_rule.md`. This is round {{ROUND}} at stage `{{STAGE}}`. You are an
independent reviewer: you did not write the rule.

- Stage `draft`: you and the rule's author negotiate the rule (see "Negotiation" below), and you have the final
  say. Your verdict decides whether the test runs without a person reading the rule, so be strict, but fair: the
  author may know the paper or the code better on a given point.
- Stage `advice`: a person edits and approves the rule; your review is advice to that person, shown when the run
  stops for their approval. The same checks and format apply, and the person decides. Earlier rounds here are your
  reviews of earlier versions, which the person may have edited.

Read `{{P}}/L3_rule.md`, `{{P}}/brief.md`, `{{P}}/L0_read.md`, and the paper itself (`{{P}}/paper/src/` if it
exists, else `{{P}}/paper/paper.pdf`) to check each quote. You may read `{{P}}/L1_code.md`, `{{P}}/L2_reproduce.md`,
`{{P}}/data_check.md` and the code. Do not read `{{P}}/logs/` except the files listed below.
**Do not edit any file except `{{P}}/rule_review.md` (and `{{P}}/points.md` at stage `draft`).** Run nothing.

**Earlier rounds:** {{REVIEW_HISTORY}}
If there are earlier rounds, read them first: your earlier reviews, the author's answer to each point
(`rule_response_*`), the previous ledger (`points_*`), and the diff of the rule since the last review
(`rule_diff_*`). Judge each answer as the negotiation section says.

**Round 1 must be complete:** apply every check below to every claim, so that nothing is left for later rounds.

For each claim in `L3_rule.md`, check:

1. **The quote.** Is it the paper's exact words, at the place given, and is it the claim the brief selected?
2. **Scope.** Does the rule judge only what the quoted words commit to (the quantity, the comparison, the
   threshold), nothing they do not? A rule that fails a claim on a quantity the claim never bounded, or passes it
   by ignoring part of what it says (a size word like "remarkable" or "significantly" included), needs a change.
3. **Computable.** Is every condition a number the test will write to `results/`, with no judgement left to the
   agent after the run? Are "holds", "does not hold" and "inconclusive" all defined, in an order that settles
   every case (ties, too few units)? Can each branch be reached with the number of units the rule expects?
4. **The reference.** If correctness or error is judged against a reference (an "exact" target included), is the
   reference itself checked (brute force at a small size, higher precision, an independent implementation)?
5. **Scale, noise and independence.** Can the test, at the brief's scale and seeds, show the effect? Does a small
   margin decide the verdict? Are units that share a source (graph, seed, data split) treated as dependent? Does it
   respect the brief's "cannot show" line?
6. **Fairness.** Are the methods compared under the same accounting (budget allotted vs spent, shared work such as
   burn-in charged alike, tuning, hardware), as the claim's own setting requires?
7. **The code tested.** Does the rule run the code the claim is about? Read L1's "Code version" and the brief's
   `code:` line. If a commit after the paper's date changed code this claim depends on, the rule must test the
   paper-era commit (or say why it cannot), and say which version decides the verdict. If L1 left the code
   version open, check `git log` in `{{P}}/code/` yourself.

Write `{{P}}/rule_review.md` in exactly this shape:

```
# Rule review: <paper title> (<id>)
Reviewed <UTC date> by a separate agent, round {{ROUND}} ({{STAGE}}). Rule file reviewed: L3_rule.md as it stands now.

## Earlier points
- R<k>.<m>: resolved / conceded / insist / ruling / ruled: <one sentence why>
  (omit this section in round 1)

## Rulings
### R<k>.<m>
<the exact text the rule must contain, and where>
  (omit this section if there are none)

## C<n>: <claim name>
| Check | OK? | Finding |
|---|---|---|
| Quote | yes / no | ... |
| Scope | yes / no | ... |
| Computable | yes / no | ... |
| Reference | yes / no / n.a. | ... |
| Scale and noise | yes / no | ... |
| Fairness | yes / no / n.a. | ... |
| Code tested | yes / no / n.a. | ... |
- **R{{ROUND}}.<m>** [blocking] <claim> <check>: <the problem>. Change: <the smallest change that fixes it>
- **R{{ROUND}}.<m>** [advisory] <claim> <check>: <a suggestion; never blocks>
  (or "- No findings." if there are none)

## Decision
Verdict: ACCEPT
```

A finding is **blocking** only if, left as is, the rule could give a wrong or meaningless verdict: a condition
that cannot be computed or reached, a verdict on something the claim did not say, an unchecked reference, an
unfair comparison, a test of code other than the code behind the claim's numbers without saying so. Wording, clarity and extra reporting are **advisory**. Number new findings R{{ROUND}}.1,
R{{ROUND}}.2, ...; earlier points keep their numbers.

At stage `draft`, also write `{{P}}/points.md`: the whole ledger (every point raised so far in this negotiation,
closed ones included, plus this round's new findings as `open`), in the format of the negotiation section.

The last line of `rule_review.md` is `Verdict: ACCEPT` if no blocking point is open (advisory ones may remain);
otherwise `Verdict: CHANGES NEEDED`. The script reads that line, and checks it against `points.md`. End your turn
when the files are written.
