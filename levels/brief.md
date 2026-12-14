Draft the brief for unattended L2 and L3 of `{{P}}`. Read `{{P}}/L0_read.md`, `{{P}}/L1_code.md` and
`compute/common.md` first. No experiments, no downloads.

The brief is the only instruction the unattended agent gets from the human: everything it would otherwise ask
during the run must be decided here. A human will read it, edit it and approve it before anything runs.

1. Choose the claims for L2 (reproduce) and L3 (test) from L1's "Suggested next step". Prefer claims that fit
   the compute target `{{COMPUTE}}` (GPU: `{{GPU}}`) and the caps below. If a claim needs more than the target
   offers, propose a reduced scale and say exactly what is reduced, or leave the claim out and say why.
2. Estimate the time of each run from L1's "For L2" notes. Propose caps with margin; say how you estimated them.
3. List what could block an unattended run (gated datasets that need a token or a licence, missing code, memory),
   and what the agent may change without asking (for example fewer seeds, a smaller grid) and when.
4. Write `{{P}}/brief.md` in exactly this shape. Keep the three cap lines in this exact form, one per line,
   numbers only after `$` and before `h`: the script reads them.

```
# Brief: <paper title> (<id>)
Status: draft by the agent, <UTC date>. Approve with ./audit.sh {{ID}} --approve brief

## Claims to reproduce (L2)
- C<n>: "<quote>" (<page/table/figure>) | setting: ... | scale: full / reduced (how) | seeds: <n> | est. time: ...

## Claims to test (L3)
- C<n>: "<quote>" | why it may not hold: <flag> ... | test idea: ... | est. time: ...

## Compute
- target: {{COMPUTE}}
- GPU: <model and count, or none>
- money cap (compute): $0
- agent cap (tokens): $<n>
- wall clock: <n> h

## Known blockers
- <blocker, and what the agent does if it hits it; or "none found">

## Allowed without asking
- <change> when <condition>

## Not allowed
- Editing this brief, L3_rule.md or anything outside {{P}}/; paid compute; tuning the authors' method until it matches.
```

`money cap (compute)` stays `$0`: unattended runs do not start paid machines yet. `wall clock` is per level run
(L2, the L3 rule draft and the L3 test each get it); `agent cap` is per level run too.
