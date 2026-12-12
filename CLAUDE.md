# Paper audit: rules for the agent

This repository audits the main claims of AI papers. `./audit.sh` runs one level at a time and gives you the
level's instructions from `levels/`. Follow them and these rules.

## Where things go
- Everything for a paper lives in `papers/<id>/`. Write only there.
- `papers/<id>/paper/` holds the paper (PDF, LaTeX source if any). Prefer the LaTeX source for exact numbers.
- `papers/<id>/code/` holds the authors' code at a pinned commit. **Never edit it.** Wrappers and changed copies
  go in `papers/<id>/work/`, with a note of what changed.
- Each level writes one file: `L0_read.md`, `L1_code.md`, `L2_reproduce.md`, `L3_test.md`. The report
  (`report.md`) is built only from those files, in the exact shape of `template/report.md`.
- Every command that runs an experiment saves its full output in `papers/<id>/logs/`, failed runs included:
  `cmd 2>&1 | tee papers/<id>/logs/<name>_<UTC time>.log`.
- Python for experiments runs in its own uv project in `papers/<id>/work/` (`uv init`, `uv add`, `uv run`), never
  in the system Python.

## How to judge
1. **Quote, don't paraphrase.** Claims and numbers come from the paper with a page, table or figure reference.
   Anything you infer is marked *inferred*.
2. **Show the line.** Statements about the code cite `file:line` at the pinned commit.
3. **Reproduce first.** Match the authors' number with their code before testing anything else.
4. **Rule before run.** A test's pass/fail rule is written in `L3_test.md` and approved before the run. Later
   changes are dated amendments, written before the run they affect.
5. **Report everything.** Every setting you ran, including where the claim holds. Say where it holds.
6. **Outside sources are leads.** Search results, blog posts and other write-ups are checked against the paper,
   code or data before use.
7. **Numbers come from files.** Every measured number in a level file names the result or log file it came from.
8. **Say how strong a verdict is.** A criterion met by a small margin or by seed noise is a weak result.
9. **Correct yourself in the open.** If a later level changes an earlier conclusion, say so in both files.
10. **Downloaded code is untrusted.** Read it before running it. Do not install packages globally.
