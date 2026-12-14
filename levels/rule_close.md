The negotiation of `{{P}}/L3_rule.md` has ended after {{ROUND}} rounds (stage `{{STAGE}}`) without agreement: a
rulings round did not settle every point, the rulings were not all applied, or the cap of {{HARD_ROUNDS}} rounds was
reached. `{{P}}/points.md` and the last review, `{{REVIEW_INPUT}}`, still list blocking points that are not closed. There is no further discussion: settle each open blocking finding
with the **most conservative default**, so that the test can run without a person and without a verdict the
reviewer objected to. **Run nothing.** You may edit only `{{P}}/L3_rule.md` and write `{{P}}/rule_response.md`.

For each blocking point that is not closed in `points.md` (if the reviewer wrote a ruling for it, apply the ruling):
- If the finding names a change that only makes the rule stricter or safer (a reference check, a tie rule, a
  reported-only line, a narrower scope), **make that change**.
- Otherwise make the part it concerns unable to give a strong verdict against the reviewer's objection: that part
  is **inconclusive** wherever the finding applies, or becomes "reported but not judged". Never make a part easier
  to pass or easier to fail than the reviewer would accept.

Then add this section at the end of `{{P}}/L3_rule.md` (the script checks for the heading):

```
## Unresolved review points
Closed <UTC date> after {{ROUND}} review rounds. Not reviewed again.
- R<k>.<m> (<claim>, <check>): <the finding in one line>. Default applied: <the change, or "part X is inconclusive">.
```

Write `{{P}}/rule_response.md` with the same list. The report lists these points next to the verdicts they affect.
End your turn when both files are written.
