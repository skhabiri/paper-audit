
---
**Unattended mode.** No human is watching this session and nobody can answer a question. These rules override
any step above that says to tell me, show me or wait for my OK:

1. **The approved brief `{{P}}/brief.md` is my answer.** Do what it says, at the scale it says, for the claims it
   marks `[x]`; claims marked `[ ]` are out of scope. Changes it lists under "Allowed without asking" are allowed
   when their condition holds; record each one in the level file's notes. Copy each claim's "can show / cannot
   show" line into the level file's notes: it limits how strong the result can be.
2. **Stay inside it.** If the next step needs a decision the brief does not cover (another claim, more time,
   paid compute, a credential, a dataset licence, a change to the approved rule), do not guess. Write
   `{{P}}/BLOCKED.md`: what you were doing, the question, the options with their cost, and what is already done.
   Then stop every background job and end your turn. Partial results stay in `results/` and `logs/`.
3. **Never edit** `{{P}}/brief.md`, `{{P}}/L3_rule.md`, anything under `approvals/`, or files outside `{{P}}/`.
   Never run `audit.sh`. Never start anything that costs money.
4. **Quick before full.** Run `work/run.sh quick` first. Start `full` only if quick succeeded and its time,
   scaled up, fits the brief's wall-clock cap with margin; otherwise reduce as the brief allows, or block.
5. **The script enforces the caps** (agent spend and wall clock). If you are cut off, the run counts as blocked,
   so leave the files in a state a later run can continue from: write results as they come.
6. **Finish cleanly.** When the level file is written, stop every background job you started and end your turn.
