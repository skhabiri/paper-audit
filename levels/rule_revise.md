You wrote the test rule `{{P}}/L3_rule.md`. Answer the points raised in `{{REVIEW_INPUT}}` (stage `{{STAGE}}`,
after round {{ROUND}}). The current status of each point is in `{{P}}/points.md`. A separate agent raised them and
judges your answers next round; see "Negotiation" below. Use your own judgement: you know why the rule says what
it says, and a point can be wrong.

Read the points, `{{P}}/points.md`, `{{P}}/L3_rule.md`, `{{P}}/brief.md`, and whatever paper, code or data you
need to settle each point. **Run no experiments** and compute no judged statistic (no wins, p-values or ratios of
outcomes): read code, field names, shapes and counts only. A short check of how a library or the code behaves
(not of outcomes) is allowed if it settles a point; keep it under `{{P}}/work/data_check/`.

You may edit only `{{P}}/L3_rule.md` and write `{{P}}/rule_response.md` (and scratch checks as above). Never edit
`{{P}}/points.md` or anything under `approvals/`.

Answer **every** point that is not closed in `points.md` (status `open`, `insist` or `ruling`): `accept`,
`counter`, `dispute` or `applied`, as the negotiation section says. For an `insist`, answer the raiser's reason;
repeating your earlier argument is not an answer. For a `ruling`, apply the text exactly.

How to edit:
- Stage `draft` (the rule is not approved yet): edit the rule in place, and add one dated line per round under a
  "Revisions" note in its header saying what changed.
- Stage `data` (the rule was approved, and the data check after L2 found it cannot be applied as written): do not
  rewrite approved text. Add **dated amendments** at the end of the file, each naming the point it answers, and
  change only what the point requires. To correct an earlier amendment, add a new one that replaces it by name.
- Keep every part of the rule computable and every branch reachable. Do not loosen a rule to make a verdict
  easier: when in doubt, pick the more conservative option (a part becomes inconclusive or reported only).

Write `{{P}}/rule_response.md`:

```
# Response to {{REVIEW_INPUT}} (stage {{STAGE}}, round {{ROUND}})
- R<k>.<m>: accept. <what changed, where in the rule>
- R<k>.<m>: counter. <the change made instead, where; why it is better; its cost>
- R<k>.<m>: dispute. <why the point is wrong, with checkable evidence>
- R<k>.<m>: applied. <where the ruling's text now is> [objection for the record: <one line>]
```

When both files are written, end your turn.
