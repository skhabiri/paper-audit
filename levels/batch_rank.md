Rank the claims of a batch of audited papers by how well they can be tested. The papers' folders: {{PAPERS}}.
For each folder, read `L0_read.md` and, if it exists, `L1_code.md` (and `report.md` for the concerns). Read nothing
else, run nothing, download nothing. Write `{{BATCH}}/ranking.md` and nothing else.

For every headline claim of every paper, decide from what L0 and L1 found:
- **Testable:** `yes` (code, data and setting are all available and mapped to `file:line` in L1), `partly` (one of
  them missing or guessed: name which), or `no` (say why: no code, data behind a licence, settings not released,
  theory only).
- **Cost to reproduce:** L1's estimate of hardware and hours for the headline number at the paper's scale, and the
  smallest scale that can still show the claim's effect. Quote L1; mark your own estimates *inferred*.
- **Why it may not hold:** the flags L0/L1 confirmed or left open for it (by name, from `levels/checklist.md`), and
  the one test L1 suggests, if any.
- **Value of testing it:** how central the claim is to the paper, and whether a held-out, equal-cost or
  baseline-tuning test would decide something the paper leaves open. A claim that would likely hold is as worth
  testing as one that may fail: the aim is to check, not to refute.

Write `{{BATCH}}/ranking.md` in exactly this shape:

```
# Claims ranked for testing

| Rank | Paper | Claim (short) | Testable | Cost at paper scale | Smallest useful scale | Open flags | Suggested test |
|---|---|---|---|---|---|---|---|
| 1 | <id> | ... | yes / partly / no | <GPU type> x <h>, or CPU <h> | ... | flag, flag | ... |

## How the ranking was made
<three to five lines: testable first, then the value of the test, then cost; ties broken by lower cost>

## Not testable
- <id> C<n>: <why>
```

Rank `yes` before `partly` before `no`; within each, higher value first, then lower cost. Every claim of every paper
appears once. Keep each cell short. Quote, do not invent: if L1 gives no estimate, write "not estimated".
