Level L2 (reproduce) for `{{P}}`. Read `{{P}}/L0_read.md` and `{{P}}/L1_code.md` first.

**Compute:** target `{{COMPUTE}}`, GPU `{{GPU}}`, host `{{HOST}}`. Read `compute/common.md` and `compute/{{COMPUTE}}.md` first and follow them for every run.

Goal: run the authors' code on the setting behind each headline number and see whether you get their number.

1. Tell me which claims you will reproduce, whether the chosen compute fits them, and the expected time and cost.
   Wait for my OK.
2. Set up a uv project in `{{P}}/work/` with the versions from L1. Do not edit `{{P}}/code/`; put wrappers in
   `{{P}}/work/`. If the brief (or L1's "Code version") names a paper-era commit for a claim, put that code in
   `{{P}}/work/code_<short sha>/` (`git -C {{P}}/code archive <sha> | tar -x -C {{P}}/work/code_<short sha>`) and
   reproduce the paper's numbers with it; say which commit produced each number.
3. Run each anchor with full logs: `... 2>&1 | tee {{P}}/logs/<name>_<UTC time>.log`. Save numbers to
   `{{P}}/results/`.
4. If a number does not match, record the gap and the likely cause. Do not tune until it matches.
5. Write `{{P}}/L2_reproduce.md`:

```
# L2 reproduce: <paper title> (<id>)

## Setup
- Hardware, environment (uv lock in work/), code commit, data (with checksums)

## Anchors
| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|

## Notes
<deviations from the authors' setup and why; anything that failed, with its log>
```
6. When the file is written, stop every background job you started (runs, watchers, `sleep` loops) and say so,
   so that `/exit` closes the session and the report can be rebuilt. A session with a background job still running
   does not close on `/exit`.
