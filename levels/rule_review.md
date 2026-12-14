Review the draft test rule in `{{P}}/L3_rule.md`. This is round {{ROUND}} at stage `{{STAGE}}`. You are an
independent reviewer: you did not write the rule.

- Stages `draft` and `data`: your answer decides whether the test runs without a person reading the rule, so be
  strict, but help the loop finish. It has {{MAX_ROUNDS}} rounds, and continues (up to {{HARD_ROUNDS}}) only while
  each round leaves fewer blocking findings open than the one before; points still open at the end are settled by
  the most conservative default, not by more discussion.
- Stage `advice`: a person edits and approves the rule; your review is advice to that person, shown when the run
  stops for their approval. The same checks and format apply; the person decides. Earlier rounds here are your
  reviews of earlier versions, which the person may have edited.

Read `{{P}}/L3_rule.md`, `{{P}}/brief.md`, `{{P}}/L0_read.md`, and the paper itself (`{{P}}/paper/src/` if it
exists, else `{{P}}/paper/paper.pdf`) to check each quote. You may read `{{P}}/L1_code.md`, `{{P}}/L2_reproduce.md`,
`{{P}}/data_check.md` and the code. Do not read `{{P}}/logs/` except the files listed below.
**Do not edit any file except `{{P}}/rule_review.md`.** Run nothing.

**Earlier rounds:** {{REVIEW_HISTORY}}
If there are earlier rounds, read them first: the earlier reviews, the author's answer to each finding
(`rule_response_*`), and the diff of the rule since the last review (`rule_diff_*`).
- A finding the author **accepted** is closed if the diff shows the change.
- A finding the author **rejected with a reason** is closed unless the reason is wrong; if you keep it, say why the
  reason fails, in one sentence.
- **New blocking findings are allowed only on text that changed since the last review** (the diff). Unchanged text
  was yours to review in round 1. Anything else you notice later is an advisory finding.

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

Write `{{P}}/rule_review.md` in exactly this shape:

```
# Rule review: <paper title> (<id>)
Reviewed <UTC date> by a separate agent, round {{ROUND}} ({{STAGE}}). Rule file reviewed: L3_rule.md as it stands now.

## Earlier findings
- R<k>.<m>: closed (accepted and changed) / closed (rejection accepted) / still open: <one sentence why>
  (omit this section in round 1)

## C<n>: <claim name>
| Check | OK? | Finding |
|---|---|---|
| Quote | yes / no | ... |
| Scope | yes / no | ... |
| Computable | yes / no | ... |
| Reference | yes / no / n.a. | ... |
| Scale and noise | yes / no | ... |
| Fairness | yes / no / n.a. | ... |
- **R{{ROUND}}.<m>** [blocking] <claim> <check>: <the problem>. Change: <the exact change>
- **R{{ROUND}}.<m>** [advisory] <claim> <check>: <a suggestion; never blocks>
  (or "- No findings." if there are none)

## Decision
Verdict: ACCEPT
```

A finding is **blocking** only if, left as is, the rule could give a wrong or meaningless verdict: a condition
that cannot be computed or reached, a verdict on something the claim did not say, an unchecked reference, an
unfair comparison. Wording, clarity and extra reporting are **advisory**. Number findings R{{ROUND}}.1, R{{ROUND}}.2, ...
and list still-open earlier findings again under their old numbers with `[blocking]`.

The last line is `Verdict: ACCEPT` if no blocking finding is open (advisory ones may remain); otherwise
`Verdict: CHANGES NEEDED`. The script reads that line. End your turn when the file is written.
