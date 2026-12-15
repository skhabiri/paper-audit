Draft the brief for unattended L2 and L3 of `{{P}}`. Read `{{P}}/L0_read.md`, `{{P}}/L1_code.md` and
`compute/common.md` first. No experiments, no downloads.

The brief is the only instruction the unattended agent gets from the human: everything it would otherwise ask
during the run must be decided here. **Every line must be a working default**: the human may approve it without
reading it (`--accept-defaults`), so the brief as you write it must run to the end on the machine below, at no
cost beyond the agent's own, within the caps.

**The machine the runs will use** (detected by the script): {{HARDWARE}}.
Compute target `{{COMPUTE}}`, GPU requested: `{{GPU}}`.

1. **Choose the claims** for L2 (reproduce) and L3 (test) from L1's "Suggested next step". Select (`[x]`) only
   claims that can run on the machine above within the caps; list the others unselected (`[ ]`) with the reason
   (for example "needs a GPU with 40 GB", "timing claim, needs the paper's GPU"), so the human can see what was
   left out and select it if they change the machine.
2. **Fit the scale to the machine.** Where the full setting does not fit, propose a reduced one (smaller N, fewer
   seeds, fewer epochs, a subset of the data) and say exactly what is reduced. For each reduced claim, say **what
   the reduced scale can show and what it cannot** (for example "enough to see whether the error grows with N;
   cannot confirm the value at N = 10⁷"). A test too small to show the effect is worse than leaving the claim out.
3. **Estimate the time and memory** of each run from L1's "For L2" notes and the machine; say how you estimated
   it. Memory matters as much as time: jobs that each need a few GB, run side by side, can exceed the machine and
   be killed. Say how many jobs or workers can run at once.
   **Check every flag and setting you put in the brief against the code** (file:line): what it does, its default,
   and whether a bound is inclusive or exclusive (`n < max` vs `n <= max`). A flag that silently skips a case is
   the most common brief error.
4. **Defaults for the caps: free.** Compute $0 and agent spend $0 (the agent runs on the human's Claude plan,
   with no API billing), wall clock 4 h per level run. On target `lor`, compute is paid: propose a money cap
   instead, from your estimate (whole nodes x node price x hours, `compute/lor.md`) plus a margin for a rerun, and
   show the arithmetic in a comment. Never raise the agent cap; only the human may. Raise the wall clock only if a
   selected claim needs it at the smallest scale that can still show the effect, and say why. Never above 12 h.
5. **Blockers and allowed changes:** list what could block an unattended run (gated datasets that need a token or
   a licence, missing code, memory) and what the agent may change without asking, and when.
6. **Tag the best match.** The defaults are the safe, free choice; they are often not the setting that best
   reproduces the paper. Wherever a default differs from the paper's own setup (GPU, scale, seeds, epochs, dataset,
   precision, a claim left out), add a `# best match:` comment on that line: the value closest to the paper (its
   GPU, its full scale), where it comes from (page, table or L1 note), what it would need (a target, a GPU, a
   credential), its estimated time and cost, and how to choose it (which option to pass or which line to change).
   For a claim left out (`[ ]`), the best match says what would let it run. Where the default already matches the
   paper, write `# best match: this` so the human can see nothing better is on offer. The best match is never
   selected by default: the human chooses it by editing the line and approving the brief. If it needs a
   paid or browser target (runpod, aws, azure, gcp, colab), say that unattended runs allow only local, ssh and
   lor, so it needs the interactive route, Lor, or a machine the human starts and reaches by ssh.
7. **Test the code the claim is about.** If L1's "Code version" names a paper-era commit different from the
   pinned one, the paper's numbers came from the paper-era code, and a later commit changed code a claim depends
   on. For each selected claim it affects, set `code: both` by default: run the paper-era commit (the code behind
   the paper's numbers) and the pinned commit (whether the later change matters). If only one fits the caps, run
   the paper-era commit and say what is lost. Claims no later commit touches use `code: pinned`. The agent puts
   the paper-era code in `{{P}}/work/code_<short sha>/` (`git -C {{P}}/code archive <sha> | tar -x -C ...`),
   never by checking it out in `{{P}}/code/`. If L1 left the question open, settle it here from `git log` in
   `{{P}}/code/`.
8. Write `{{P}}/brief.md` in exactly this shape. Keep the three cap lines in this exact form, one per line, the
   number right after `$` or before `h`: the script reads them. The `#` comments list the alternatives.

```
# Brief: <paper title> (<id>)
Status: draft by the agent, <UTC date>. Every value below is a default that runs as written.
Approve: ./audit.sh {{ID}} --approve brief   (or run with --accept-defaults to take it unread)

## Claims to reproduce (L2)
- [x] C<n>: "<quote>" (<page/table/figure>) | setting: ... | scale: full / reduced (<what>) | seeds: <n> | code: pinned / paper-era / both | est. time: ...
      can show: ... | cannot show: ...
      # best match: <the paper's setting, e.g. full scale, 5 seeds, A100 80GB>, <time, cost>, <how: --compute runpod --gpu "A100 80GB">
- [ ] C<n>: "<quote>" | left out: <reason>
      # best match: <what would let it run, its cost, and how to choose it>

## Claims to test (L3)
- [x] C<n>: "<quote>" | why it may not hold: <flag> ... | test idea: ... | scale: ... | code: pinned / paper-era / both | est. time: ...
      can show: ... | cannot show: ...
- [ ] C<n>: ... | left out: <reason>

## Code
- pinned: <sha> (<date>)   paper-era: <sha> (<date>) or "same as pinned"   paper date: <date>
- later commits that change a selected claim's code: <sha subject (C<n>)>, or "none"

## Compute
- target: {{COMPUTE}}          # unattended options: local | ssh <host> | lor (colab, runpod, aws, azure, gcp: interactive only)
- machine: <the detected machine, in a few words>
- GPU: <what the runs use: none (CPU) / Apple GPU (MPS) / the NVIDIA model>   # best match: <the paper's GPU, where to get it, $/h>
- money cap (compute): $0      # lor: $<n>, from the estimate: <nodes> x <node $/h> x <h> (+ margin)
- agent cap (tokens): $0        # $0 = free: Claude plan only, no API billing; $<n> allows API spending up to n per level run
- wall clock: 4 h               # per level run; options: 1 | 4 | 8 | 12. best match: <hours the paper's full setting needs>

## Known blockers
- <blocker, and what the agent does if it hits it; or "none found">

## Allowed without asking
- <change> when <condition>     # for example: 5 seeds -> 3 if quick shows one seed takes over 20 min

## Not allowed
- Editing this brief, L3_rule.md or anything outside {{P}}/; paid compute beyond the money cap, or started other than through `compute/lor-guard.sh`; tuning the authors' method until it matches.
```

The brief does not write the L3 pass/fail rules: a separate step writes them to `{{P}}/L3_rule.md` (never
`L3_test.md`) before L2 runs. Describe the L3 test idea only.

`money cap (compute)` stays `$0` unless the target is `lor`: unattended runs start paid machines only on Lor,
only through `compute/lor-guard.sh`, and only within the cap the human approves. Keep the `[x]`/`[ ]` marks, the `# best match:` comments and the
`can show / cannot show` lines: the report uses them to say how strong each verdict can be.
