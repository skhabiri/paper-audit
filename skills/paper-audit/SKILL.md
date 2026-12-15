---
name: paper-audit
description: Set up the paper-audit workspace (clone or update the repository, check Claude Code, Docker and the credential) and help the user choose how to audit a paper's claims - which levels, interactive or unattended, which options - then run the commands they choose. Use when the user wants to audit, check, reproduce or test the claims of a machine learning or other computational paper (an arXiv ID, an arXiv link or a PDF).
---

# Paper audit: set up and choose how to run

The paper-audit repository (https://github.com/skhabiri/paper-audit) checks whether a paper's main claims hold.
Its script, `audit.sh`, drives Claude Code through four levels: L0 read, L1 code audit, L2 reproduce, L3 test.
This skill prepares the workspace and helps the user pick a run. **It starts nothing on its own**: no level runs
until the user has chosen what to run and said to go.

The repository's `README.md` is the reference for every option. Read it after cloning, and quote it rather than
guessing.

## 1. Is the paper a fit?

The repository tests claims that computation can settle: machine learning and AI papers with experiments, and
computational papers in optimization, statistics, numerical methods and similar fields. If the user names a
paper, check it against this:

- Theorems and proofs are read and flagged, never verified.
- Pure mathematics, wet-lab or field science, human-subject studies, and claims on private data or closed models
  cannot be tested; only L0/L1 help there.

Say so before setting anything up if the paper is not a fit.

## 2. Set up the workspace

1. **Where.** Ask which folder to use; suggest `~/paper-audit`.
   - **No clone there:** `git clone https://github.com/skhabiri/paper-audit.git <folder>`.
   - **A clone already there** (its `origin` is that URL): run `git -C <folder> status --short` and
     `git -C <folder> fetch`. Offer `git -C <folder> pull --ff-only`. Never reset, stash or delete anything: its
     `papers/` folder holds the user's own audits.
2. **Check the requirements** and report each one as present or missing, with the fix from the README's
   Requirements section:
   - `bash`, `git`, `curl`;
   - `claude` (Claude Code), installed and signed in: `claude --version` (the user signs in by running `claude`
     once);
   - for L2/L3 on this machine: `uv`;
   - for unattended runs: Docker running (`docker info`) and an image. Offer the published one first:
     `docker pull ghcr.io/skhabiri/paper-audit:v0.9`, then `export PAPER_AUDIT_IMAGE=ghcr.io/skhabiri/paper-audit:v0.9`
     in the terminal where the user runs `docker-audit.sh`. If the clone is newer than that tag (the README's "Run
     in Docker" section lists what each tag has), offer to build it instead, which takes several minutes:
     `docker build -t paper-audit <folder>` (then no `PAPER_AUDIT_IMAGE` is needed).
     If the clone is older than the image (its README names an older tag, or `audit.sh --help` lacks an option the
     image has), the two would disagree: `--approve` and `--status` run the clone's script, the run the image's.
     Offer `git -C <folder> pull --ff-only` first, or the tag the clone's README names.
3. **The credential, for Docker runs only. Never ask for it, read it, print it or pass it on.**
   - The user makes it in their own terminal with `claude setup-token`, and saves it to
     `~/.config/paper-audit/token` with `chmod 600`. The README's "Run in Docker" section has the exact steps.
   - You may check only that the file exists and its mode is 600 or 400: `stat -f %Lp` on macOS, `stat -c %a` on
     Linux. Never open it.
4. Tell the user what is ready and what is missing.

## 3. Ask how to run: the user decides

Ask in one message. Offer the defaults, and show the README's tables when they help. Ask for:

1. **The paper:** an arXiv ID, an arXiv link or a PDF path.
   - The authors' code if the paper does not link it: `--code <git URL | folder>`.
   - Claims they want covered: `--claim "<text>"`, which can be repeated.
2. **How deep:** L0 (minutes), L1 (default, under an hour), L2 (reproduce, hours), L3 (test, hours to days).
3. **For L2/L3, the mode** (the README's "Interactive or unattended" table):
   - **Interactive** (the default). The user approves commands and the test rule in a Claude Code session. No
     brief and no wall-clock cap. Paid compute is allowed, with the user's OK.
   - **Unattended** (`--unattended`, in Docker). Decisions are made before the run, in a brief the user approves.
     - **The brief** (`brief.md`: claims, scale, seeds, caps; default 4 h of wall clock per level run). Will they
       review and edit it, or take it as drafted (`--accept-defaults`)?
     - **The L3 rule** (`L3_rule.md`) is written (or, with `--reuse`, kept) and settled by agents (an author and a
       reviewer), with no person. A user who wants to decide the rule runs L3 interactively instead.
     - Only `--compute local` or `ssh`.
4. **Compute:** `--compute local|ssh|colab|runpod|lor|aws|azure|gcp`, plus `--gpu` and `--host` where needed.
5. **Model**, if they want one other than their default: `--model`.
6. **For a paper already audited:**
   - `--status` shows where it stands.
   - A level runs from its start (its earlier file and the later levels go to `logs/`); earlier levels are kept
     as inputs. For L3 that includes writing the rule again.
   - `--reuse` builds on the earlier work instead (for example after a run that stopped halfway), reusing results
     whose environment and settings match; for L3 it keeps the rule. Suggest it when the level has earlier work.
   - The same in both modes. When an unattended run stops (`BLOCKED.md`, the wall clock, a failure), its message
     prints the command with `--reuse` that continues it; without `--reuse` the level would start fresh.

Then show the exact command or commands, what each does, how long it takes and what it may cost (from the README).
Wait for the user to say go.

## 4. Run what the user chose

Run every command from the repository folder.

- **L0/L1, `--status`, `--report-only`.** Run them when the user says go. They take minutes to an hour. If you can
  run a command in the background, do so and check progress with `./audit.sh <paper> --status`.
- **Interactive L2/L3.** These open a Claude Code session that needs the user's own terminal. Give the user the
  command to run there; do not run it yourself.
- **Unattended runs.** These take hours. Give the user the `./docker-audit.sh ...` command to run in their own
  terminal, where their credential is. Follow progress with `--status`. Never read a terminal that may show the
  token.
- **Approvals are the user's.**
  - When a run stops for an approval, show the file (`brief.md`, or `L3_rule.md` after a failed negotiation) and
    explain what it decides.
  - Run `./audit.sh <paper> --approve brief|rule` only after the user says to approve. Never on your own.
- **`--extend <hours>`** gives an unattended run in progress more wall clock. Run it only when the user asks.
- **When a run stops with `[waiting]`, `[error]` or `BLOCKED.md`,** relay the message and the fix the script
  prints. The README's "When something goes wrong" section explains each one.

## 5. After a run

- Show section 1 (the summary table) of `papers/<id>/report.md`.
- Remind the user that reports are leads, not verdicts: until a claim has an L3 test, its concerns are warning
  signs to check.
- Offer the next step: a deeper level, the same level again in the other mode (fresh, or with `--reuse`), or
  `--claim` for a claim that was missed.

## Rules

- Never `git push`, publish or share anything for the user.
- Never edit the authors' code in `papers/<id>/code/`.
- Unattended runs stay in Docker. `--no-container` lets unapproved commands reach the user's files and keys: use
  it only if the user asks after you have said so.
- Never handle the credential; never approve on the user's behalf.
- The engine is Claude Code: `audit.sh` calls `claude`, whichever assistant runs this skill.
