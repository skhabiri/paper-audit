Level L1 (code audit) for `{{P}}`. Read `{{P}}/L0_read.md` and `levels/checklist.md` first. No experiments.

1. **Get the code** if `{{P}}/code/` does not exist: use the link in the paper; otherwise search for an official
   repository (GitHub, the OpenReview page and its supplementary material, the authors' pages). Clone it into
   `{{P}}/code/` and record the commit (`git -C {{P}}/code rev-parse HEAD`). If none exists, say so, and audit
   what the paper describes instead.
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
