Level L3, step a (the rule) for `{{P}}`, unattended. Read `{{P}}/brief.md`, `{{P}}/L0_read.md`,
`{{P}}/L1_code.md` and `{{P}}/L2_reproduce.md` first. You may read the code in `{{P}}/code/` and `{{P}}/work/`.
**Run no experiments.** A human will review and approve what you write before any test runs.

For each claim the brief lists under "Claims to test (L3)", write the pass/fail rule into `{{P}}/L3_rule.md`:

```
# L3 rule: <paper title> (<id>)
Drafted <UTC date> by the agent. Approve with ./audit.sh {{ID}} --approve rule. Changes after approval are dated
amendments at the end of this file and need a new approval before the run they affect.

## C<n>: <claim name>
- **Claim (quote):** "<exact words>" (<page/table/figure>)
- **What the claim bounds:** <the quantity and the threshold the words commit to; nothing they do not>
- **Hypothesis:** <which flag may break it, and why>
- **Test:** <what is run, against which reference; how the reference itself is checked>
- **Settings:** <sizes, seeds, hardware, as in the brief>
- **Rule:** does not hold if <exact condition on numbers in results/>; holds if <...>; inconclusive if <...>
- **Reported but not judged:** <quantities shown for context only>
- **Run:** `bash {{P}}/work/run.sh quick|full` writes `results/<UTC time>_<mode>/VERDICT.txt`
```

Check each rule against its quote before you finish: it must judge only what the claim says, and every
condition must be computable from files the test will write. If a claim cannot be tested within the brief, say so
under its heading instead of writing a rule. Do not create `L3_test.md`, and do not write `work/run.sh` yet.

When `{{P}}/L3_rule.md` is written, end your turn.
