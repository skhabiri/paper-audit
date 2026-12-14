Data check for `{{P}}` (round {{ROUND}}), after L2 and before the L3 test. The approved rule
`{{P}}/L3_rule.md` was written before (or without regard to) the data L2 produced. Check that it **can be applied
as written** to that data, and that L2's statements about the code are right. You are not running the test.

Read `{{P}}/L3_rule.md`, `{{P}}/L2_reproduce.md`, `{{P}}/brief.md`, and look at `{{P}}/results/`, `{{P}}/work/`
and `{{P}}/code/`. You may run short read-only scripts (`uv run` in `{{P}}/work/`) that load results files.
Write only `{{P}}/data_check.md` (and scratch scripts under `{{P}}/work/data_check/`), plus `{{P}}/points.md` when a
negotiation section follows.

**If a negotiation section follows**, you raised the open points in an earlier round and now judge the author's
answers (stage `data`; earlier rounds: {{REVIEW_HISTORY}}). Read your earlier checks, the author's answers
(`rule_response_data_*`), the previous ledger (`points_data_*`) and the diff of the rule. Check every amendment
against the data and the code as carefully as the first time: run a short scratch check where an amendment states
how the code or a library behaves. Apply the checks below to the changed text; earlier text was checked already.
Write the whole ledger to `{{P}}/points.md`, and any rulings under "## Rulings" in `data_check.md`.

**Blind to outcomes.** Read field names, shapes, counts of units, budgets, seeds and settings. Do **not** compute
or look at the statistics the rule judges (who wins, error ratios, p-values, verdict quantities), and do not open
L2's summary tables of them unless needed to find a field. If you must load a judged quantity to check that it
exists, report only that it exists and its shape.

For each claim's rule, check:
1. **Every quantity it names exists** in what L2 wrote (or what the test would compute from the code, with the
   file:line), under the name the rule uses, for every unit the rule expects.
2. **Counts.** The number of units (pairs, cells, seeds, graph draws) matches what the rule expects, and every
   gate and threshold can be met with those counts: no branch is impossible by construction. Where you can, run
   the rule's logic on the real data with the outcome values **randomly permuted** (seed 0) and confirm each
   branch (holds / does not hold / inconclusive) is reachable; report only reachability, not the permuted verdicts.
3. **Meaning.** The fields mean what the rule assumes (for example, an allotted budget vs a spent budget; a time
   that includes or excludes shared work), checked in the code with file:line.
4. **L2's statements about the code.** Check each statement in `L2_reproduce.md`'s notes that says what the code
   does (budgets, flags, bounds, what a field contains) against the code. List the wrong ones.

Write `{{P}}/data_check.md`:

```
# Data check: <paper title> (<id>), round {{ROUND}}
## C<n>
- quantities: <present / missing: ...>
- counts: <units per cell/pair; every branch reachable: yes / no, why>
- meaning: <ok / differs: ...>
## L2 statements checked
- "<statement>" (L2 note <k>): correct / wrong: <what the code does, file:line>
## Findings
- **D{{ROUND}}.1** [blocking] <claim>: <what cannot be applied as written, and the smallest change to the rule that fixes it>
- **D{{ROUND}}.2** [advisory] <claim>: <a wrong figure or wording that changes no verdict>
  (or "- None.")

Data check: OK
```

A finding is **blocking** if it makes a rule impossible or wrong to apply as written; otherwise it is advisory. The
last line is `Data check: OK` if no blocking point is open; otherwise `Data check: PROBLEMS`. A wrong L2 statement
that does not affect any rule is listed (advisory) but is not a problem. End your turn when the files are written.
