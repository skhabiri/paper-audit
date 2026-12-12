# Paper audit

Check whether the main claims of an AI paper hold, and get a short report in a fixed format.

You give it a paper. An AI agent ([Claude Code](https://claude.com/claude-code)) reads the paper, audits the
authors' code, and, if you ask, reruns their experiments and tests the claims. Every step writes a file you can
read, and the final report always has the same sections.

## What you get

The audit goes as deep as you ask, one level at a time:

| Level | What happens | Cost | Your part |
|---|---|---|---|
| **L0 Read** | Finds the paper's main claims, what each is compared against, and the warning signs in the text | minutes, no compute | none |
| **L1 Code audit** | Finds the authors' code and checks whether it does what the paper says | under an hour, no GPU | none |
| **L2 Reproduce** | Runs the authors' code and checks whether it gives the authors' numbers | hours, maybe a GPU | approve the plan and the commands |
| **L3 Test** | Writes a pass/fail rule for each claim, then runs a fair test of it | hours to days | approve the rule before it runs |

L0 and L1 run on their own. L2 and L3 open an interactive session, because they spend compute and run code, so
you stay in control.

At the end, **`report.md`** gives, for each claim: a verdict (**holds**, **does not hold**, **inconclusive** or
**not tested**), the concerns found, the evidence (paper vs measured, with source files), where the claim does
hold, and how to rerun everything.

## What is in this repository

```
paper-audit/
  README.md              this guide
  audit.sh               the run command
  CLAUDE.md              the rules the agent follows in every level
  levels/
    checklist.md         the warning signs to look for
    L0_read.md           instructions for level L0
    L1_code.md           instructions for level L1
    L2_reproduce.md      instructions for level L2
    L3_test.md           instructions for level L3
    report.md            instructions for writing the final report
  template/
    report.md            the fixed layout every report follows
  papers/                created on first run: one folder per audited paper
  .gitignore             keeps downloaded papers and code out of git
```

| File | Purpose | How it is used |
|---|---|---|
| `audit.sh` | The only command you run. It downloads the paper, runs the levels in order up to the one you ask for, skips levels already done, and writes the report. | `./audit.sh <paper> [--level L0-L3] [--code <url or folder>] [--report-only]`. You may edit `READ_TOOLS` / `CODE_TOOLS` to change what the agent can do when it runs unattended. |
| `CLAUDE.md` | The agent's standing rules: where files go, never editing the authors' code, logging every run, quoting the paper, reproducing first, writing the rule before running. | Claude Code reads it automatically in every level. Edit it to change how strict the audit is. |
| `levels/checklist.md` | The list of warning signs (weak baselines, paper/code mismatches, numerics, weak statistics, ...), each with what to look for. | L0 flags them from the paper text; L1 confirms or clears them in the code. Add a row to teach the audit a new pattern. |
| `levels/L0_read.md` | What L0 does and the exact shape of `L0_read.md`. | Passed to the agent by `audit.sh`. `{{P}}` and `{{ID}}` are filled in with the paper's folder and ID. |
| `levels/L1_code.md` | What L1 does (find the code, map paper settings to `file:line`, check flags, plan L2) and the shape of `L1_code.md`. | Same as above. |
| `levels/L2_reproduce.md` | What L2 does (agree a plan with you, set up the environment, run the authors' code, compare numbers). | Same, in an interactive session where you approve each command. |
| `levels/L3_test.md` | What L3 does (write the pass/fail rule, wait for your OK, build and run the test, apply the rule) and the shape of `L3_test.md`. | Same, interactive. |
| `levels/report.md` | How to fill in the report: only from the level files, keep the template's layout, fixed verdict words. | Run by `audit.sh` at the end of every call, and alone with `--report-only`. |
| `template/report.md` | The report layout, with `<...>` placeholders. | Copied into `papers/<id>/report.md` and filled in. Change it to change every future report. |
| `papers/<id>/` | Everything about one paper: the paper, its code, the level files, our code, results, logs and the report. | Created by `audit.sh`; described in [Where the results go](#where-the-results-go). |

Nothing here is a program except `audit.sh`. The audit's behaviour lives in the plain-text files, so you change it
by editing text.

## Requirements

- [Claude Code](https://claude.com/claude-code) (`claude` on your PATH), signed in
- `git` and `curl`
- For L2/L3 only: [`uv`](https://docs.astral.sh/uv/) for Python environments, and whatever hardware the paper needs

## Quick start

```bash
./audit.sh 2604.17560
```

That downloads the paper from arXiv, runs L0 and L1, and writes the report. Open `papers/2604.17560/report.md`.

To go deeper on the same paper (finished levels are not repeated):

```bash
./audit.sh 2604.17560 --level L2     # reproduce the authors' numbers
./audit.sh 2604.17560 --level L3     # test the claims
```

## Usage

```
./audit.sh <paper> [--level L0|L1|L2|L3] [--code <git URL | folder>] [--report-only]
```

| Argument | Meaning |
|---|---|
| `<paper>` | an arXiv ID (`2604.17560`), an arXiv link, or a local PDF (`~/Downloads/paper.pdf`) |
| `--level` | how deep to go; default `L1` |
| `--code` | the authors' code, if you already know where it is (a git URL or a local folder). Otherwise L1 looks for it |
| `--report-only` | rebuild `report.md` from the existing level files without running anything |

To redo a level, delete its file (for example `papers/<id>/L1_code.md`) and run again.

## Where the results go

```
papers/<id>/
  paper/            the paper (PDF, LaTeX source when arXiv has it)
  code/             the authors' code at a pinned commit (never edited)
  L0_read.md        claims, comparisons, warning signs
  L1_code.md        paper vs code, flags confirmed or cleared, what L2 needs
  L2_reproduce.md   the authors' numbers vs ours
  L3_test.md        the rules, the results, the verdicts
  work/             our own code for L2/L3 (environment, wrappers, run.sh)
  results/          numbers and figures from our runs
  logs/             the full record of every step and every run
  report.md         the final report
```

`paper/`, `code/` and `logs/` are not committed to git (see `.gitignore`): the first two are other people's work and can be downloaded again, and the logs are full agent transcripts that contain local file paths. Everything else is.

## The report

Every report has the same seven sections, from [`template/report.md`](template/report.md):

1. **Summary:** one row per claim: verdict, concerns, level reached, and two or three plain sentences
2. **Claims:** each claim quoted, what it is compared against, concerns, evidence, verdict and strength, where it holds
3. **Paper vs code:** the differences that matter
4. **Reproduction:** the authors' numbers vs ours
5. **Not tested:** what was left out and why
6. **How to rerun:** the commands
7. **Provenance:** paper and code versions, where the logs are

A claim is only marked **holds** or **does not hold** after an L3 test. Before that it is **not tested**, and
anything suspicious is listed as a concern.

## What the agent looks for

The warning signs are in [`levels/checklist.md`](levels/checklist.md): weak or unequally tuned baselines,
differences between the paper and its code, float32 numerical problems, weak statistics, unstated compute
cost, hardware-dependent results, selective reporting, data leakage. Each one has changed the verdict on a real
paper.

## The rules the agent follows

From [`CLAUDE.md`](CLAUDE.md), in short: quote the paper and cite the code by `file:line`; reproduce the authors'
number before testing anything; write the pass/fail rule before running; never edit the authors' code; log every
run, including failures; report the settings where the claim holds too; every number comes from a file.

## Limits

- The agent can be wrong. Every claim in a level file cites the paper or the code, so check what matters to you.
- L0 and L1 find warning signs, not verdicts. Only an L3 test decides whether a claim holds.
- L2/L3 can need GPUs, datasets and time the paper does not mention. L1's "For L2" section estimates this first.
- Unattended levels use your Claude Code account and its usage limits.
