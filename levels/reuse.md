
**Earlier work and reuse.** This run's environment is in `{{ENV_FILE}}`. If `{{P}}/previous_work.md` lists earlier
level runs or result folders (from an unattended or an interactive run, or from before a `--redo`), read it before
planning any computation, and reuse what you can instead of computing it again:

1. **Record every result you make.** Each folder you create under `{{P}}/results/` gets a `meta.json` with: the
   level and the run (the first line of `{{ENV_FILE}}`), the environment lines of `{{ENV_FILE}}`, the versions of
   the packages that compute the numbers (for example python, torch, numpy, CUDA), the command, the settings, the
   seeds, the L3 rule's sha256 if one applies, and the wall time. Without it the result cannot be reused later.
2. **Reuse an earlier result only if it matches.** Its `meta.json` must show the same `where`, `code` and
   `compute` lines as `{{ENV_FILE}}`, the same package versions as the environment you run in now, and the exact
   settings and seeds this run needs. Whether it came from an unattended or an interactive run does not matter.
3. **No `meta.json`, or a mismatch: do not reuse it as a result.** You may still read it to plan (sizes, timings,
   which settings were slow). If you want to rely on it, first rerun one setting of it in this environment and
   check that the number reproduces exactly; say so where you use it.
4. **Earlier conclusions are not evidence.** Earlier level files (`logs/*_prev_*.md`) and earlier verdicts are
   leads to check, not findings to copy. Apply this run's rule to the numbers yourself.
5. **Say what you reused.** In your level file, list each reused result folder with the run it came from, and keep
   reused and newly computed numbers distinguishable in the tables.
6. **An earlier L3 rule** (`{{P}}/L3_rule.md`) was written for unattended runs. In an unattended run it is the
   approved rule. In an interactive run it is a starting point only: the rule that counts is the one the person
   approves in this session.
