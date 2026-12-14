Revise the test rule `{{P}}/L3_rule.md` in answer to the findings in `{{REVIEW_INPUT}}` (stage `{{STAGE}}`,
after round {{ROUND}}; {{MAX_ROUNDS}} rounds, more only while each leaves fewer blocking findings open, at most
{{HARD_ROUNDS}}). Each round must move toward agreement: answer every point. You are the rule's author; a separate agent reviews your
revision next. Read the findings, `{{P}}/L3_rule.md`, `{{P}}/brief.md`, and whatever paper, code or data you need
to settle each point. **Run no experiments** and compute no judged statistic (no wins, p-values or ratios of
outcomes): read code, field names, shapes and counts only.

You may edit only `{{P}}/L3_rule.md` and write `{{P}}/rule_response.md`. No other file, and nothing under
`approvals/`.

For **each** finding (blocking or advisory; `R<k>.<m>` from a review, `D<m>` from a data check):
- **accept** it and make the change in the rule, or
- **reject** it with a reason a reviewer can check (a file:line, a quote, a count). Reject only when the finding is
  wrong; a finding that is right but inconvenient is accepted.

How to edit:
- Stage `draft` (the rule is not approved yet): edit the rule in place, and add one dated line per round under a
  "Revisions" note in its header saying what changed.
- Stage `data` (the rule was approved, and the data check after L2 found it cannot be applied as written): do not
  rewrite approved text. Add **dated amendments** at the end of the file, each naming the finding it answers, and
  change only what the finding requires.
- Keep every part of the rule computable and every branch reachable. Do not loosen a rule to make a verdict
  easier: when in doubt, pick the more conservative option (a part becomes inconclusive or reported only).

Write `{{P}}/rule_response.md`:

```
# Response to {{REVIEW_INPUT}} (stage {{STAGE}}, round {{ROUND}})
- R<k>.<m>: accepted. <what changed, where in the rule>
- R<k>.<m>: rejected. <the checkable reason>
```

When both files are written, end your turn.
