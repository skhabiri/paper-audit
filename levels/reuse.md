
**Earlier work.** This run's environment is in `{{ENV_FILE}}`. `{{P}}/previous_work.md` lists the earlier level runs,
environments, set-aside level files and result folders, from runs in either mode. Read it before planning any
computation.

{{RUN_POLICY}}

1. **Record every result you make.** Each folder you create under `{{P}}/results/` gets a `meta.json` with: the
   level and the run (the first line of `{{ENV_FILE}}`), the environment lines of `{{ENV_FILE}}`, the versions of
   the packages that compute the numbers (for example python, torch, numpy, CUDA), the command, the settings, the
   seeds, the L3 rule's sha256 if one applies, and the wall time. Without it the result cannot be reused later.
2. **What matches.** Where reuse is allowed above, use an earlier result only if its `meta.json` shows the same
   `where`, `code` and `compute` lines as `{{ENV_FILE}}`, the same package versions as the environment you run in
   now, and the exact settings and seeds this run needs. Whether it came from an unattended or an interactive run
   does not matter.
3. **No `meta.json`, or a mismatch: do not use it as a result.** You may still read it to plan (sizes, timings,
   which settings were slow). If you want to rely on it, first rerun one setting of it in this environment and
   check that the number reproduces exactly; say so where you use it.
4. **Earlier conclusions are not evidence.** Earlier level files (`logs/*_prev_*.md`) and earlier verdicts are
   leads to check, not findings to copy. Apply this run's rule to the numbers yourself.
5. **Say what you reused.** In your level file, list each reused result folder with the run it came from, and keep
   reused and newly computed numbers distinguishable in the tables.
6. **The L3 rule** (`{{P}}/L3_rule.md`). A fresh L3 run writes it again: the earlier one is set aside in `logs/`.
   A run that builds on earlier work keeps it as the rule: in an interactive run, show it to the person and ask
   them to approve it as it is or edit it; in an unattended run it is the approved rule and you do not change it.
