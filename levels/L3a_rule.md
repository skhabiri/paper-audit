Level L3, step a (the rule) for `{{P}}`, unattended. Read `{{P}}/brief.md`, `{{P}}/L0_read.md` and
`{{P}}/L1_code.md` first. You may read the paper and the code in `{{P}}/code/` (and `{{P}}/work/` if it exists).
**Run no experiments.** A separate reviewer, or a person, approves what you write before any test runs.

**When this runs.** Normally before L2: no result exists yet, and the rule is fixed before anyone sees one. If
`{{P}}/L2_reproduce.md` already exists, the rule is written after L2's results were seen; read it, and say so in the
header (below). Since L2 may not have run, name the quantities the test will compute and where in the code they come
from (file:line); do not assume the names of files L2 has not written. A data check after L2 confirms they exist.

For each claim the brief lists under "Claims to test (L3)", write the pass/fail rule into `{{P}}/L3_rule.md`:

```
# L3 rule: <paper title> (<id>)
Drafted <UTC date> by the agent. Approve with ./audit.sh {{ID}} --approve rule. Changes after approval are dated
amendments at the end of this file and need a new approval before the run they affect.
Drafted before L2        <- exactly this line if L2_reproduce.md does not exist; otherwise "Drafted after L2 (not blind)"

## C<n>: <claim name>
- **Claim (quote):** "<exact words>" (<page/table/figure>)
- **What the claim bounds:** <the quantity and the threshold the words commit to; nothing they do not>
- **Hypothesis:** <which flag may break it, and why>
- **Test:** <what is run, against which reference; how the reference itself is checked>
- **Code:** <the commit(s) tested, as the brief's `code:` says; which one decides the verdict, and how the other is reported>
- **Settings:** <sizes, seeds, hardware, as in the brief>
- **Rule:** <conditions, checked in the order written; the first that applies decides>
- **Reported but not judged:** <quantities shown for context only>
- **Run:** `bash {{P}}/work/run_l3.sh quick|full` writes `results/<UTC time>_<mode>/VERDICT.txt`
```

Before you finish, check every rule against this list. Each item is a problem reviewers found in earlier rules:

1. **Scope.** It judges only what the quoted words commit to, and every part of it. A quantity the claim does not
   bound is "reported but not judged", never a condition.
2. **Size words.** Words like "significantly", "remarkable", "much faster", "substantially" need either a stated
   threshold (for example a ratio of at least 2) or the line "the size is not judged; '<word>' is not tested",
   which the verdict must repeat in its first line.
3. **Ties and order.** State how ties are counted (they never count for either side), and check an
   "inconclusive" condition such as too many ties *before* "holds" and "does not hold". "Does not hold" needs
   evidence against the claim (the other side winning), not merely the claim's side not winning.
4. **Counts.** Give the expected number of units (pairs, cells, seeds) and the thresholds as counts, and make sure
   each branch can be reached with that many units. A gate no unit can meet makes the rule meaningless.
5. **Independence.** Units that share a source (the same graph, dataset split, seed or initial state) are not
   independent. Resample or test at the level of the shared source, or require the result to hold within each
   source, and say what the verdict generalizes to.
6. **The reference.** If correctness or error is measured against a reference (an "exact" target, a closed form,
   a baseline implementation), check the reference itself: brute force at a small size, higher precision, or an
   independent implementation. If that check fails, the claim is inconclusive.
7. **Fair accounting.** Compare cost (time, memory, calls) under the same accounting for both sides: shared work
   (burn-in, preprocessing, caching) charged the same way. If two accountings are defensible, judge both and let a
   verdict stand only if they agree.
8. **Budgets.** "Matched budget" says which budget: allotted, or actually spent. If a method can stop early, the
   two differ; judge one and report the other, and call the part inconclusive if they point in different directions.
9. **Strict readings.** Where a share or threshold is stricter than the claim's words ("most", "could"), say so.
10. **The code tested.** Test the code the claim is about. If L1 or the brief names a paper-era commit for this
   claim, the paper-era code decides the verdict on the paper's numbers, and the verdict says so ("does not hold
   (paper-era code)"); the pinned commit's result is reported beside it. Never let a later fix decide a verdict
   about the paper's own numbers without saying so.

Every condition must be computable from files the test will write. If a claim cannot be tested within the brief,
say so under its heading instead of writing a rule. Do not create `L3_test.md` or any run script yet.

When `{{P}}/L3_rule.md` is written, end your turn.
