# Changelog

Each version is a git tag on the commit the Docker image `ghcr.io/skhabiri/paper-audit:<version>` was built from
(linux/amd64 and linux/arm64). Pull a version with `docker pull ghcr.io/skhabiri/paper-audit:<version>`; `latest`
is the newest. The image's scripts and the repository's should match: `git describe --tags` in your clone names
the version it is at (`v1.1`), or the version it builds on (`v1.1-3-g…`, three commits later: the documentation may
be newer than that image, or build the image from the clone). Design notes: [docs/autonomy-design.md](docs/autonomy-design.md),
[docs/docker-design.md](docs/docker-design.md).

The history was rewritten on 2026-12-15 to remove co-author lines from commit messages. Commit IDs changed, the
files did not; the IDs below are the new ones. Images built before that date name the old commit in their build
labels.

## v1.1 (2026-12-15, commit d2e5587)

Lor jobs through the guard, a balance check, queue time kept out of an instance's hours, and `xz` in the
image. Only `xz` changes the image itself: the guard, the Lor wrapper and `batch.sh` run on your machine.

- **Lor jobs through the guard.** `compute/lor-guard.sh <paper> job ...` starts a Lor job (`lor compute create`):
  an image and a command that end on their own. The guard checks the same caps as for instances, sets
  `--max-runtime-seconds` from `--hours` (Lor stops the job then) and `--estimated-runtime-seconds` from
  `--estimate-hours`, and keeps jobs in `logs/lor_jobs.tsv`. `stop-all` cancels running jobs, and `spend`,
  `committed` and the batch's total count them. The agent's `lor` wrapper now also passes `compute get|logs|stop`,
  `compute exec` and `compute cp` (reading, cancelling and copying from a running job).
- **Balance check.** The guard refuses a run whose worst case is more than the Lor compute balance.
- **Fill the node** (`compute/lor.md`): how to pack several small runs per GPU, measured on a short trial first,
  since a node bills for all its GPUs. LLQR's runs used about 20-100 % of each H100.
- **Queue time no longer shortens a Lor instance.** The expiry was counted from the request, so 19 minutes in
  Lor's queue cut the 2502.01226 C4 run from up to 1000 seeds to 300. `lor-guard.sh create` now starts a background
  watcher (`logs/lor_clock_<id>.log`) that moves the expiry to running_at + hours once the node runs. Billing starts
  at running_at, so the worst case the caps checked does not change. If Lor does not confirm the move within 60 s,
  the first expiry stays. `--no-wait` skips the watcher. Tested with a stand-in `lor` only.
- **`xz` in the image** (next image): the C4 run's copy-backs failed on `tar -cJf`. Until then the runbook says to
  pack with gzip.
- **Batch summary:** verdicts of claims whose text has an escaped `\|` (such as `\|P\|`) were counted as "not
  tested"; the count now ignores escaped pipes.
- **Tested on Lor:** `--pod-config` gives the container more CPUs (192 CPUs and 512 GiB, against the default of 4
  CPUs and 16 GB per GPU).
- **Spending limit:** the `lor` command has none to set (`lor billing` only reads). The runbook says so, and names
  the hard limit that does exist: with no card on file and automatic purchases off, Lor cannot spend past the
  credit.

## v1.0 (2026-12-15, commit a3f92c7)

Batch mode, notifications, clean stops at a usage limit, and enforced Lor spending (per paper and per batch).
`batch.sh`, the Lor wrapper and the Lor guard run on your machine; in the image are `audit.sh`'s usage-limit stop and
its notification handling (inside the container it leaves notifications to `docker-audit.sh`).

- **Lor spending is enforced in unattended runs.** The agent's `lor` is a wrapper (`compute/lor-shim/lor`) that
  passes reads and instance handling to the real `lor` and refuses anything that starts, extends or approves paid
  work; `compute/lor-guard.sh` calls the real `lor`. Commands that name the real binary are denied with
  `--disallowedTools`. Needed because Lor shows no approval card for runs from your own sign-in. Tested with an
  agent: the wrapper and the deny rules both refused; not proof against an agent determined to get around them.
- **Batches of papers** (`batch.sh`, phase D of the design note). Runs `audit.sh` on a list, one call per paper and
  `--jobs` at a time; per-paper options on each line, including its own `--level`; `--docker` runs each paper in the
  container (unattended L2/L3 in a batch needs it or `--no-container`); skips papers already done at that level; writes
  `batches/<name>/summary.md` and, after a triage (L0/L1) batch, `ranking.md`, where one agent ranks every claim by
  testability, value and cost (`levels/batch_rank.md`).
- **README: a blind rule needs `--level L3` from the start.** Running L2 and L3 as separate commands writes the rule
  after L2's results exist (the LLQR report says so).
- **Notifications** (`PAPER_AUDIT_NOTIFY`). A run that ends, stops for you or fails runs your command with a one-line
  message (the paper, the level and the state; never results or paths). `docker-audit.sh` sends it from your
  machine; a batch sends one more at its end.
- **A Claude usage limit stops a run cleanly.** The agent's final error (a 429, or a usage-limit or credits message)
  now writes `BLOCKED.md` with the agent's message and stops with exit code 3 and the command to continue (with
  `--reuse` once a level has started). The rerun sets it aside with no approval. A batch starts no further papers.
- **`batch.sh --money-cap`**: the most a whole batch may spend on Lor GPUs, required when an L2/L3 paper may use Lor.
  `compute/lor-guard.sh` checks it with every new machine, under a lock; `lor-guard.sh <paper> committed` prints a
  paper's spent or at-risk total.

## v0.9 (2026-12-15, commit 4423fa4)

- **Unattended runs on Lor.** `--unattended --compute lor --no-container` lets L2/L3 start paid Lor GPU instances,
  only through the new `compute/lor-guard.sh`: it refuses when the worst case (whole nodes x node price x hours) plus
  earlier spend would pass the brief's money cap, sets each instance's expiry, and keeps a ledger; `audit.sh` stops
  any instance left running when a level ends and notes the spend. Runs outside Docker (the image has no `lor`).
  First used for a full audit: 2605.04230 (LLQR), L2 and L3 at the paper's scale (200 epochs, 5 seeds, full data) on
  8x H100, $34.80; C1 holds on held-out data. Lessons in `compute/lor.md`: no approval card for runs from your own
  `lor login`; ship data from the Mac in parallel chunks.
- **Example audits marked as mostly reduced scale.** `papers/README.md` and the README say the examples were run to
  show the route, mostly at reduced scale, not as exhaustive audits. LLQR (2605.04230) added as the seventh, with a
  showcase next to DC's sample report in the README.

- **Lor compute runbook rewritten and smoke-tested.** Lor bills whole nodes, so the runbook asks for the whole node
  and runs work in parallel, one process per GPU. GPU instances are driven with `instance ssh` and `instance cp`; the
  container runs as root with `/usr/local/bin` missing from PATH. Tested once on 8 H100s from the `v0.8` image ($1.06),
  then used for the LLQR audit (above).

- **Report keeps a verdict's qualifiers.** The report copies each L3 verdict with the code it was tested on and the
  setting it is limited to, in the summary table as well as the claim's section. In the code-version rerun, the
  summary table had dropped "(paper-era 8b34e6a)". First used in the LLQR report, whose summary row keeps "(pinned =
  paper-era code, held-out copy)".

## v0.8 (2026-12-15, commit 3ecf74e)

- **Code version** (from the phase A comparison, `docs/autonomy-design.md` section 8). L1 dates the authors' code
  against the paper and names the paper-era commit when a later commit changed code a claim depends on (new flag
  `code_version`). The brief gets a `## Code` section and a `code: pinned / paper-era / both` setting per claim;
  L2 reproduces with the paper-era code (extracted to `work/code_<sha>/`, never checked out in `code/`); the L3
  rule names the code it tests; the rule review has a "Code tested" check. Tested once (Hawkes, CPU, a local image): L1 named the paper-era
  commit and the exactness verdict was decided on it ("does not hold (paper-era 8b34e6a)"), matching the
  interactive audit. Caveats in `docs/autonomy-design.md` section 8.

## v0.7 (2026-12-15, commit adf0bfa)

- A wall-clock `BLOCKED.md` says to rerun with `--reuse` to continue (without it, the level starts fresh). In
  v0.6 only the stop message said so.
- `--status` says a draft rule is settled by the agents in the next unattended run, or approved by a person.
- README cleanup: the unattended section in subsections (the brief; the rule, its review, negotiation and data
  check; caps, time and `--extend`; when a run stops; Docker), and lines left from before the shared
  `L3_rule.md` and agent-settled rules fixed.
- The setup skill offers the published image first, and warns when the clone is older than the image.
- Tested end to end with real agents on 2604.17560 with a shortened brief: the rule settled by agents, the Docker
  restart that resumed, a fresh L3, and a wall-clock stop continued with `--reuse`.

## v0.6 (2026-12-14, commit bef429b)

- **Fresh or `--reuse`, chosen by the command, in both modes.** Without `--reuse` a level runs from its start
  (its earlier file and the later levels go to `logs/`; for L3, the rule is written again). With `--reuse` it
  builds on the earlier work, keeping the L3 rule. Replaces `--redo`.
- A stopped unattended run prints the `--reuse` command that continues it. Restarts that `docker-audit.sh` makes
  itself (after recording the brief or a settled rule) resume, with the internal `--resumed`.
- In unattended runs the agents always settle the L3 rule by negotiation. `--accept-rule` and `--no-review` are
  removed (ignored, with a warning). To decide the rule yourself, run L3 interactively; the script offers to
  record that approval when the session ends.

## v0.5 (2026-12-14, commit 579c509)

- The review and data-check points are negotiated: the author accepts, counters or disputes with evidence; the
  agent that raised the point judges and may rule; a ledger (`points.md`) tracks each point.
- `--extend <hours>` adds wall clock to an unattended run in progress.
- `--redo` with reuse of earlier results (`meta.json` per result folder); a modes table in the README; the setup
  skill (`skills/paper-audit/SKILL.md`); `/usr/bin/time` in the image.

## v0.4 (2026-12-14, commit fe5dd21)

- Unattended L2/L3 (`--unattended`): a brief you approve (`--approve brief`, or `--accept-defaults`), working
  defaults fitted to the machine, free by default ($0 compute, $0 agent spend), a wall clock per level run.
- The L3 rule is drafted before L2 and settled by a bounded author-reviewer loop; a data check after L2.
- Memory rules for jobs run side by side.

## Earlier images

`v0.3` (2026-12-14, commit 5a30fd7): the current `audit.sh` and level prompts, with the step that stops background
jobs before `/exit`. `v0.2` (2026-12-13, commit 6c5c73c): an entry script and `gpu-check`. `v0.1` (2026-12-13,
commit 4db7e31): the first published image. These predate unattended runs.
