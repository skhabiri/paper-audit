Level L1 (code audit) for `{{P}}`. Read `{{P}}/L0_read.md` and `levels/checklist.md` first. No experiments.

1. **Get the code** if `{{P}}/code/` does not exist: use the link in the paper; otherwise search for an official
   repository (GitHub, the OpenReview page and its supplementary material, the authors' pages). Clone it into
   `{{P}}/code/` and record the commit (`git -C {{P}}/code rev-parse HEAD`). If none exists, say so, and audit
   what the paper describes instead.
   **Date the code against the paper.** Find the paper's date (its first arXiv version, from L0 or the arXiv
   page; a stated date of the experiments wins if the paper gives one) and the pinned commit's date. List the
   commits after the paper's date (`git -C {{P}}/code log --since=<date> --format='%h %ad %s' --date=short`) and
   read the diff of each one that touches code a claim depends on: a fix, a changed formula, default or setting.
   If any does, flag `code_version` for those claims and name the **paper-era commit**: the last commit before the
   paper's date (`git -C {{P}}/code rev-list -1 --before=<date> HEAD`). Settle this here; do not leave it open.
2. **Map each stated setting to the code.** For each claim in L0: architecture, data size and split, budgets,
   learning rates, seeds, baseline set-up. Cite `file:line` for every value.
3. **Check each L0 flag** and mark it confirmed, cleared or open, with the evidence. Add flags the code reveals.
4. **Note what L2 needs:** environment (Python and key package versions), hardware, data downloads, the command
   that produces each headline number, and a rough cost.
5. Write `{{P}}/L1_code.md` in exactly this shape:

```
# L1 code audit: <paper title> (<id>)

## Code
- Source: <URL or "none found">, commit <sha>, found via <paper link / search / supplementary>

## Code version
- Paper date: <date> (<arXiv v1 / stated date of the experiments>). Pinned commit date: <date>.
- Later commits that change code a claim depends on: <sha, date, subject, what it changes (C<n>)>, or "none"
- Paper-era commit: <sha, date>, or "same as pinned" (no later commit changes a claim's code)

## Paper vs code
| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|

## Flags
- **<flag>** (C<n>): confirmed / cleared / open. <evidence with file:line>

## For L2
- Environment: ...
- Hardware: ...
- Data: ...
- Command for each headline number: ...
- Estimated cost: ...

## Suggested next step
<which claims deserve L2/L3, and why; or why the audit can stop here>
```
