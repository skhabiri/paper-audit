Level L3 (test) for `{{P}}`. Read `{{P}}/L0_read.md`, `{{P}}/L1_code.md` and `{{P}}/L2_reproduce.md` first.

**Compute:** target `{{COMPUTE}}`, GPU `{{GPU}}`, host `{{HOST}}`. Read `compute/common.md` and `compute/{{COMPUTE}}.md` first and follow them for every run.

Goal: a fair test of each chosen claim, with the pass/fail rule fixed before any run.

1. **The rule first, in `{{P}}/L3_rule.md`.**
   - **If it exists** (a run with `--reuse`), it is the basis, whichever mode wrote it. Show it to me with a short
     check against the claims, the L2 results and the checklist in `levels/L3a_rule.md`, and ask me to approve it
     as it is or edit it. Edits are dated amendments at its end, each with the reason.
   - **If it does not exist** (a fresh run), write it there in the format and with the checklist of
     `levels/L3a_rule.md`: for each claim, the hypothesis (which flag you think breaks the claim), the exact test,
     the settings, the number of seeds, and the rule ("does not hold if ...").
   - Wait for my OK before any test runs. Changes after that are dated amendments, written before the run they
     affect, and need my OK too. After the session the script asks me to record the approval, so that a later run
     with `--reuse` (in either mode) starts from this rule.
2. **Build the test** in `{{P}}/work/` (for example a properly implemented baseline, a fairer search space,
   the setting the paper states). The authors' code stays unedited.
3. **Write one entry script** `{{P}}/work/run.sh [quick|full]` that reruns the test from scratch and writes
   `{{P}}/results/<UTC time>_<mode>/VERDICT.txt`. `quick` should finish in under an hour on a laptop if possible.
4. **Run it** with full logs, then apply the rule exactly as written.
5. Complete `{{P}}/L3_test.md`:

```
# L3 test: <paper title> (<id>)

## C<n>: <claim name>
- **Rule:** as in `L3_rule.md` C<n> (approved <date>; quote its rule line)
- **Amendments:** <dated, as in `L3_rule.md`, or "none">
- **Results:**
  | Setting | Paper | Ours | Source file |
  |---|---|---|---|
- **Verdict:** holds / does not hold / inconclusive, and how strong (margin, seed noise)
- **Kind of problem:** <flag name and one sentence>
- **Where the claim holds:** ...
- **Rerun:** `bash {{P}}/work/run.sh quick`
```
6. When the file is written, stop every background job you started (runs, watchers, `sleep` loops) and say so,
   so that `/exit` closes the session and the report can be rebuilt. A session with a background job still running
   does not close on `/exit`.
