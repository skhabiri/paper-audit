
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
   Never run `audit.sh`. Never start anything that costs money, except Lor GPU instances and jobs when the brief's
   target is `lor`: start them only with `compute/lor-guard.sh {{P}} create ...` (an instance) or
   `compute/lor-guard.sh {{P}} job ...` (a job that ends on its own); the guard checks the money cap and sets the
   run's time limit (see `compute/lor.md`). Never use `lor compute instance create` or `lor compute create`
   directly (the `lor` on your PATH refuses them; do not look for the real one). If the guard refuses, block.
   Stop each instance as soon as its work is copied back. Fill each node: see "Fill the node" in `compute/lor.md`.
4. **Quick before full.** Run `work/run.sh quick` first. Start `full` only if quick succeeded and its time,
   scaled up, fits the brief's wall-clock cap with margin; otherwise reduce as the brief allows, or block.
5. **The script enforces the caps** (agent spend and wall clock). If you are cut off, the run counts as blocked,
   so leave the files in a state a later run can continue from: write results as they come.
6. **Memory before parallelism.** Before running jobs side by side or with several workers, measure one: run a
   single job (one worker) of the quick setting and record its peak memory (`/usr/bin/time -v`, or the peak RSS a
   script prints). Run at once only as many jobs or workers as fit in 80% of the memory available (the machine
   line in the brief; in a container also `/sys/fs/cgroup/memory.max`). By default run jobs **one at a time**.
   If a job dies without a Python error (`BrokenProcessPool`, exit 137, `Killed`), read the container's
   out-of-memory counter `oom_kill` in `/sys/fs/cgroup/memory.events` before and after; if it rose, it was memory:
   halve the workers and retry once, and record it. Save partial results often, so a killed job loses little.
7. **Keep `{{P}}/status.md` current.** Append one line per step (`<UTC time> <what started, finished or failed>`),
   so the human can see progress without reading logs. Never delete earlier lines.
8. **Times.** The container's clock can drift. For durations, use `{{P}}/logs/host_clock.txt` (written by the
   host) where it exists, and say which clock a time comes from.
9. **The L3 rule, if it exists, was fixed before L2.** In L2, save to `results/` the raw quantities that
   `{{P}}/L3_rule.md` names (per unit, per seed), but do not treat its thresholds as targets and do not compute its
   verdicts.
10. **Finish cleanly.** When the level file is written, stop every background job you started and end your turn.
