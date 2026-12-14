Level L3 (test) for `{{P}}`. Read `{{P}}/L0_read.md`, `{{P}}/L1_code.md` and `{{P}}/L2_reproduce.md` first.

**Compute:** target `{{COMPUTE}}`, GPU `{{GPU}}`, host `{{HOST}}`. Read `compute/common.md` and `compute/{{COMPUTE}}.md` first and follow them for every run.

Goal: a fair test of each chosen claim, with the pass/fail rule fixed before any run.

1. **Write the rule first.** For each claim, create or extend `{{P}}/L3_test.md` with: the hypothesis (which
   flag you think breaks the claim), the exact test, the settings, the number of seeds, and the rule
   ("does not hold if ..."). Show it to me and wait for my OK. Changes after that are dated amendments, written
   before the run they affect.
2. **Build the test** in `{{P}}/work/` (for example a properly implemented baseline, a fairer search space,
   the setting the paper states). The authors' code stays unedited.
3. **Write one entry script** `{{P}}/work/run.sh [quick|full]` that reruns the test from scratch and writes
   `{{P}}/results/<UTC time>_<mode>/VERDICT.txt`. `quick` should finish in under an hour on a laptop if possible.
4. **Run it** with full logs, then apply the rule exactly as written.
5. Complete `{{P}}/L3_test.md`:

```
# L3 test: <paper title> (<id>)

## C<n>: <claim name>
- **Rule (written <date>, before any run):** ...
- **Amendments:** <dated, or "none">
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
