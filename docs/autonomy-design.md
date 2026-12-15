# Design note: running L2 and L3 without a human in the session

Status: phase A built 2026-12-14 (`--unattended`, `--approve`, `--status`, `--no-container` in `audit.sh`;
`levels/brief.md`, `levels/unattended.md`, `levels/L3a_rule.md`, `levels/L3b_run.md`; README "Run L2 and L3
unattended"). Tested with a stub in place of `claude` (every gate, the hash checks, the watchdog, blocks and
resume) and in a locally built image (read-only approvals). Since then, run with real agents: a full unattended
L3 on 2605.15018 (GPASV) and two DC reruns (2604.17560), all on 2026-12-14, and shortened end-to-end tests of the
v0.6 and v0.7 images on 2604.17560 (2026-12-15: rule settled by agents, a Docker restart that resumed, a fresh
L3, a wall-clock stop continued with `--reuse`). Phase A comparison with an interactive audit done on 2026-12-15
(Hawkes, same scale, CPU; result in section 8); at a paper's full scale on GPUs once: LLQR 2605.04230 on Lor, 2026-12-15 (L2 and L3, 0 human touches after the brief edits).
Phase B: the review pass (3.6) is built, as the negotiation described below; notifications (3.8) are built
(`PAPER_AUDIT_NOTIFY`, 2026-12-15).
Phase C: started with `lor` (2026-12-15, the LLQR audit at full scale on GPUs); other paid targets not started. Phase D: batch triage built (`batch.sh`, 2026-12-15). Versions: `CHANGELOG.md`. Tool versions checked: Claude Code 2.1.346 (`claude -p` has `--max-budget-usd`,
`--permission-mode`, `--allowedTools`; no `--max-turns` is listed), macOS has no `timeout`.

How phase A differs from the proposal below, decided while building it:

- **The brief is drafted on demand,** by its own step (`levels/brief.md`) the first time `--unattended` reaches L2,
  not by L1. Papers audited before phase A get a brief too, and the interactive route costs nothing extra.
- **The rule is a file of its own,** `L3_rule.md`, hashed whole, not a section of `L3_test.md`. L3b copies it word
  for word into `L3_test.md` with the approval time and hash.
- **Approvals live in `approvals/<id>.txt`,** outside `papers/<id>/`. `docker-audit.sh` mounts that one file
  read-only, so the agent in the container can neither write it nor run `--approve` (which also refuses to run in
  a container). On the plain route with `--no-container` this protection does not exist; the warning says so.
- **Caps apply per level run** (L2, the rule draft and the test each get the brief's caps).
- **A run whose brief or rule changed** has its level file moved to `logs/<level>_INVALID_<time>.md`.
- **Unattended L3 runs once:** an existing `L3_test.md` is kept; delete it to run the test again. (Replaced on
  2026-12-14: see "Extending a run, and running a level again" below.)
- `--compute ssh` is accepted with `--no-container` only, since the Docker route does not support `ssh` yet.
- **Defaults and `--accept-defaults`** (added 2026-12-14, after phase A). The script detects the machine and the
  agent drafts a brief whose every line runs as written: claims marked `[x]`/`[ ]`, a reduced scale with "can
  show / cannot show" per claim, a 4 h wall clock per level run, and free by default: $0 compute and $0 agent spend (Claude plan only; the
  script refuses a $0 brief on an API key, and passes `--max-budget-usd` only for a cap above $0). `--accept-defaults` approves a
  never-approved brief unread, recorded as `auto`; the report says so. It never approves the L3 rule. In Docker,
  `docker-audit.sh` makes that approval on the host and restarts the container.
- **Rule review and `--accept-rule`** (added 2026-12-14; the first piece of phase B, section 3.6; `--accept-rule`
  was removed the same day, see "Extending a run, and running a level again" below: the agents now always settle
  the rule by negotiation in unattended runs). After L3a, a
  fresh agent (`levels/rule_review.md`, read-only tools, optionally `--review-model`) reviews `L3_rule.md` and ends
  with `Verdict: ACCEPT` or `Verdict: CHANGES NEEDED`; the script appends the sha256 of the rule it reviewed and
  refuses a review that changed the rule. With `--accept-rule`, ACCEPT approves the rule as `auto-reviewed` (on
  the host, by `docker-audit.sh`, in Docker); CHANGES NEEDED waits for the person. The report labels every "does
  not hold" verdict from such a rule "check the rule before citing". The rule stays pre-registered (hash checked
  before and after the test); what moves from the person to an agent is only the fairness check.

**Lessons from the first real run** (2605.15018, GPASV, 2026-12-14, local Docker CPU, `--accept-defaults
--accept-rule`), and what changed:

- *Three reviews, three rounds of new findings.* The first review found a C2 gate that no cell could meet and
  unnamed C3 fields; the second found a tie rule that let "does not hold" fire on ties and an unfair time
  accounting; the third raised points on text that had not changed ("remarkable" untested, the exact target
  unchecked). The person approved over the third. Changes: **a bounded author-reviewer loop**
  (`converge()` in `audit.sh`; `levels/rule_revise.md`, `levels/rule_close.md`). Findings are numbered and
  blocking or advisory; the author accepts or rejects each with a checkable reason; later rounds see the history
  and the diff and may block only on changed text; at most 3 rounds (`PAPER_AUDIT_REVIEW_ROUNDS`), then open points
  are set to the most conservative default and listed in the rule ("Unresolved review points"), approved as
  `auto-closed`. The reviewer's round-1 checklist and the L3a template now carry every class of problem found.
- *The rule was written after L2 had been seen* (not blind), and its problems depended on L2's data shapes.
  Changes: **the rule is drafted and settled before L2** (preregistered; the header says "Drafted before L2"), and
  a **data check after L2** (`levels/data_check.md`) confirms the rule can be applied (quantities present,
  every branch reachable with the unit counts, field meanings, L2's statements about the code) without looking at
  outcomes. Problems are fixed by dated amendments through the same loop, at most two data checks before a person.
- *A brief flag was off by one* (`--quadratic_max_n 128` skipped n = 128: the code tests `n < max`). The brief
  step now checks every flag against the code, bounds included.
- *L2 lost about an hour to memory:* several 4 GB workers in a 7.7 GB container, three jobs started at once. The
  unattended rules now require measuring one job's peak memory first, one job at a time by default, reading the
  container's `oom_kill` counter after an unexplained crash, retrying once with half the workers, and saving
  partial results often. The machine line shows the cgroup limit and the host's memory.
- Smaller: `status.md` progress lines; `--status` shows the newest results, a stale report, the review round and
  the data check; the report states when a person approved over open review points; the host clock is logged in
  `logs/host_clock.txt`; `docker-audit.sh` reads the token from a private file (`--token-file`,
  `~/.config/paper-audit/token`) so a run can start from any shell.
- *Follow-ups (same day):* the brief tags a `# best match:` per choice (the setting closest to the paper, with
  its cost and how to choose it), never selected by default. The loop runs 3 rounds and continues while each
  round leaves fewer blocking findings open, up to 6. Without `--accept-rule` the reviewer is an **advisor**: it
  reviews each version of the rule a person is asked to approve (stage `advice`), its blocking findings are shown in
  the stop message, and the person decides; `--no-review` skips it. (Replaced: the advisor stage, `--accept-rule`
  and `--no-review` were removed with the fresh-or-`--reuse` design below.)
- *Negotiation (after the first DC rerun, 2026-12-14):* the second data check found that the amendment written to
  fix the first one was itself wrong (a claim about PyTorch's shuffle order), because the rule reviewer that
  approved it could not see the data. Now the agent that raised a point judges the answer and has the final say
  (the reviewer before L2, the data checker after), the author may accept, counter or dispute with evidence,
  and a ledger (`points.md`) tracks each point. Progress means a round closes a blocking point and reopens none;
  a round without it is followed by a rulings round. Each negotiation has 6 rounds; the run has 4 negotiations
  and 24 rounds, renewed by a person's approval of the rule or a fresh L3.
- *Extending a run, and running a level again (2026-12-14):* the second DC rerun came close to its 4 h cap, and the
  only way to give it more time was to change the brief, which invalidates the run. `--extend <hours>` now adds
  time to the run in progress through the approvals file, which the container sees read-only, so the agent cannot
  extend itself; the report records it. The brief stays the only place the cap is set, and only unattended runs
  have one. A level that runs starts in one of two ways, in both modes: fresh (from its beginning; its earlier
  file and the later levels are set aside, and for L3 the rule is written again) or with `--reuse` (building on
  the earlier work, the L3 rule included). The person chooses with the command, in either mode, and a fresh start
  with earlier work says that `--reuse` exists. A command a person types always follows its flag; an unattended run that stops prints
  the `--reuse` command that continues it, and only the restarts `docker-audit.sh` makes itself (after recording a
  brief or a settled rule) resume without one (`--resumed`, `logs/decision_<level>.txt`). (A first version had a `--redo` switch, a second continued any stopped
  level automatically, a third let an agent choose fresh or reuse in unattended runs; the same choice by the
  person in both modes is clearer.) Each L2/L3 run records its environment
  and each result folder gets a `meta.json`, so results are reused only where the image, code, compute and
  settings match (`levels/reuse.md`). `--accept-rule` and `--no-review` were removed: unattended runs always
  settle the rule by negotiation, also over a person's earlier approval (the report says so); a person who wants
  to decide the rule runs L3 interactively, and the approval made there is recorded when the session ends.

## 1. Goal

Today L0 and L1 run unattended, but L2 and L3 are interactive sessions: someone has to sit with them, answer
questions as they come and type `/exit`. The goal is to make L2 and L3 run unattended too, **for any ML paper**,
while keeping what makes a verdict credible.

The aims, in order:

1. **Decisions before the run, not during it.** Every decision the human makes today goes into a file that is
   reviewed and approved once, before the agent starts.
2. **The test rule stays pre-registered and human-approved.** The agent can draft it; only the human can approve
   it, and the script, not the agent, checks that the rule run is the rule approved.
3. **Limits are enforced by the script.** Money, wall-clock time and machine lifetime are capped by `audit.sh` and
   the compute provider, not by the agent's good behaviour.
4. **Start and walk away.** The human is notified when the audit needs them or is finished.

Non-goals: removing the human approvals of the budget and the rule; supporting targets that need a browser
(Colab stays interactive); changing the level files, the report template or the folder layout.

## 2. Where the human is needed today

From the Hawkes 2604.01342 L2 and L3 runs (2026-12-13), about eight interactions in two sessions:

| Kind | Examples | Can it move before the run? |
|---|---|---|
| Scope and plan | which claims, which settings, seeds, scale-downs to fit the hardware | yes: the brief (3.1) |
| Money and hardware | which GPU, whether a paid machine starts | yes: a budget in the brief, enforced by the script (3.4) |
| Approving the test rule | including sending it back with fixes | yes: approved as a file, outside the session (3.3) |
| Steps only the human can do | running a Colab notebook in a browser, signing in | no: such targets stay interactive (3.5) |
| Closing the session | `/exit`, background jobs blocking it | yes: unattended runs end by themselves |

Two of those interactions fixed real problems: a plan that assumed hardware the account did not have, and a draft
rule that judged a quantity the claim never bounded. The design keeps both catches: the first by reviewing the
brief before L2, the second by reviewing the rule before L3 and by an automatic review pass (3.6).

## 3. Components

### 3.1 The brief: `papers/<id>/brief.md`

L1 already lists the needs for L2 (GPU memory, framework, data, run time). L1 also writes a **proposed brief** in
a fixed format:

```
# Brief: <paper title> (<id>)
## Claims to reproduce (L2)
- C1: <quote, page/table> | setting: ... | scale: full / reduced (how) | seeds: n
## Claims to test (L3)
- C3: <quote> | why it may not hold: ... | test idea: ...
## Compute
- target: local | ssh <host> | runpod | lor | aws | azure | gcp
- GPU: <model and count, or none>
- money cap (compute): $<n>     agent cap (tokens): $<n>     wall clock: <h> h
## Known blockers
- <gated dataset needing a token, missing code, GPU memory, licence>
## Allowed without asking
- <for example: reduce seeds from 5 to 3 if quick shows a run takes over 1 h>
```

The human edits it, then approves it with `./audit.sh <id> --approve brief`. The last section matters: it is
where expected adjustments are allowed in advance, so the agent does not have to stop for them.

### 3.2 Unattended L2

With an approved brief, `./audit.sh <id> --level L2 --unattended` runs L2 as `claude -p`, like L0 and L1, with:

- the level prompt plus the brief, and the instruction: **stay inside the brief**. If something needs a decision
  outside it (more money, a different claim, a dataset that needs credentials), write `papers/<id>/BLOCKED.md`
  with the question and the options, stop every background job and end.
- `--max-budget-usd` from the brief's agent cap (it applies to API billing; with a subscription the wall-clock
  cap below is the real limit).
- a **wall-clock watchdog** in `audit.sh` (a background `sleep` plus `kill`, since macOS has no `timeout`).
- tool permissions wide enough to build environments and run code (section 4 says where that is safe).

After a block, the human answers by editing the brief, approves it again and reruns; the agent continues from the
files already in `work/`, `results/` and `logs/`.

### 3.3 L3 in two steps: draft the rule, approve it, run it

- **L3a, unattended:** the agent writes the rule section of `L3_test.md` (hypothesis, test, settings, seeds,
  "does not hold if ..."), plus the plan for `work/run.sh`, and stops. No experiment runs.
- **Approval:** the human reads it, edits it if needed, and runs `./audit.sh <id> --approve rule`. The script
  records the **sha256 of the rule section** and the UTC time in `papers/<id>/approvals.txt`.
- **L3b, unattended:** the script checks the hash first and refuses to run if the rule section changed since the
  approval. The agent builds the test, runs `quick` then `full` and applies the rule exactly as written.
  A change is possible only as a dated amendment, which needs a new `--approve rule` before the run it affects.

This keeps the pre-registration property ("rule before run", CLAUDE.md rule 4) and makes it checkable by a
script, which is stronger than today, where the approval exists only in the session transcript.

### 3.4 Limits enforced outside the agent

| Limit | Where it is enforced |
|---|---|
| Agent spend | `claude -p --max-budget-usd` (API billing) |
| Wall clock per level | watchdog in `audit.sh`; on expiry the agent is killed, background jobs are killed by process group, and a note goes to `BLOCKED.md` |
| Compute money | the brief's cap; for paid targets the agent may only start machines through a small helper that checks the cap and sets a **lifetime (TTL)** on the machine |
| Machine lifetime | the provider's own auto-stop or termination time where it exists; otherwise a remote `shutdown` scheduled at start, so the machine dies even if the agent and the laptop do not come back |

The rule in `compute/common.md` ("nothing paid starts without my OK") becomes: nothing paid starts outside the
approved brief.

### 3.5 Which compute targets can run unattended

| Target | Unattended? | Why |
|---|---|---|
| `local` | yes | no money; wall clock only |
| `ssh` (a machine the human started) | yes | no money spent by the agent |
| `lor` | yes, outside Docker (2026-12-15) | `compute/lor-guard.sh` checks the cap and sets the expiry (instances) or the maximum runtime (jobs); no Lor approval card for runs from the human's own sign-in. Used for the LLQR audit (2605.04230), $34.80 |
| `runpod`, `aws`, `azure`, `gcp` | yes, with a cap and a TTL | they have command line tools and APIs; this is Docker phase 3 |
| `colab` | no | needs the human's browser and Google sign-in |

L1 says in the brief which targets fit the paper; `audit.sh` refuses `--unattended` with `colab`.

### 3.6 Automatic review before results count

After L2 and after L3b, a fresh agent with **read-only tools** checks the level file against a checklist and
writes `papers/<id>/review_<level>.md`:

- Does each rule test what the quoted claim says, and only that?
- Does every number name a results or log file, and does that file contain it?
- Is the reference used for correctness itself checked (for example against a float64 or brute-force version)?
- Do the files contain personal paths, tokens or hostnames?
- Were all runs reported, including failed ones and those where the claim holds?

A finding marked "blocking" sends the level back once, with the review as input; if it is still blocking, the
audit stops with `BLOCKED.md`. The report includes the review's findings. This is a cheap second look, not a
replacement for the human approving the rule.

### 3.7 A fixed run contract

Every L2 and L3 provides `work/run.sh quick|full`, writing `results/<UTC time>_<mode>/` with `result.json` (a
fixed schema: claim, setting, metric, value, seeds, source log) and, for L3, `VERDICT.txt`. The script always
runs `quick` first and starts `full` only if `quick` succeeded and its time and memory, scaled up, fit the brief's
caps. All three papers already tested followed this pattern by hand.

### 3.8 Notifications

When an audit ends, blocks or needs an approval, `audit.sh` runs the command in `PAPER_AUDIT_NOTIFY` (if set)
with a one-line message, for example a desktop notification or an `ntfy` push. Nothing is sent by default; the
message names the paper ID and the state, never results or paths.

### 3.9 Later: batch triage

Built 2026-12-15 as `batch.sh` (a separate script, so each paper runs in its own `audit.sh` call):
`./batch.sh papers.txt` runs L0 and L1 on a list and writes `batches/<name>/summary.md` and `ranking.md`, an
agent's table ranking every claim by testability, value and cost. The human picks from it, and the picks become
each paper's brief. The same script runs a list to L2/L3 with `--unattended` (each brief still approved per paper).

## 4. Safety: unattended means commands nobody approves

In an interactive session the human approves each command. Unattended L2/L3 removes that, while running the
authors' downloaded code. So:

- **Docker by default.** `--unattended` for L2/L3 runs only through `docker-audit.sh`, where the container sees
  only `papers/<id>/` (Docker design note, section 6). Inside the container, wide tool permissions are acceptable.
- **The plain route needs an explicit opt-in** (`--unattended --no-container`), with a warning that the agent and
  the authors' code then have the user's home directory, SSH keys and credentials within reach.
- **The credential in the container** is exposed to the authors' code either way. Recommend an API key with a
  spending limit for unattended runs, as the Docker note does.
- **Network stays open** (packages and datasets must download). Restricting it is an open question (section 9).

## 5. What stays human

1. Approving the brief: claims, scale, money and time caps.
2. Approving the L3 rule, and every amendment.
3. Anything that needs the human's accounts or browser.
4. Reading the report before citing any verdict.

These are sign-offs at fixed points, not interruptions during a run.

## 6. Command line changes

| Option | Meaning |
|---|---|
| `--unattended` | run L2 / L3a / L3b with `claude -p` instead of an interactive session |
| `--approve brief` / `--approve rule` | record the sha256 and time of the brief or rule section in `approvals.txt` |
| `--status` | print the state: which levels are done, what waits for approval, the contents of `BLOCKED.md` |
| `--no-container` | allow `--unattended` outside Docker, with a warning |

Without `--unattended`, everything works as today; the interactive route stays the default until the unattended
one has been tested on several papers.

## 7. Files to change

| File | Change |
|---|---|
| `audit.sh` | `--unattended`, `--approve`, `--status`; hash check before L2 and L3b; watchdog; review step; `PAPER_AUDIT_NOTIFY` |
| `levels/L1_code.md` | write `brief.md` in the format of 3.1 |
| `levels/L2_reproduce.md` | an unattended variant: stay inside the brief, `BLOCKED.md`, quick before full |
| `levels/L3_test.md` | split into L3a (rule only) and L3b (run against the approved rule) |
| `levels/review.md` | new: the checklist of 3.6 |
| `compute/common.md` | "inside the approved brief" instead of asking; TTL required for paid targets |
| `docker-audit.sh` | pass `--unattended` through; the container is the default place for it |
| `README.md` | a section on unattended runs, the approvals and their limits |

## 8. Phases

1. **A: brief, approvals, limits, on `local`.** Sections 3.1–3.4 and 3.7, unattended only for `local` and `ssh`
   and only in Docker. No paid compute.
2. **B: review pass and notifications** (3.6, 3.8).
3. **C: paid cloud targets** with cap and TTL (3.4, 3.5). This is the same work as Docker phase 3.
4. **D: batch triage** (3.9).

**Test for phase A:** rerun a paper already audited by hand (DC 2604.17560 C4 or Hawkes C3, both CPU-feasible)
from a fresh folder with `--unattended`, and compare: the same verdict, the number of human touches (target: two
approvals), the time, and anything the review pass caught or missed compared with the interactive run.

**Result (2026-12-15, Hawkes 2604.01342, `v0.7` image, 8-core CPU, brief approved unedited).** Files and a
side-by-side table: [docs/examples/unattended-hawkes-2604.01342/](examples/unattended-hawkes-2604.01342/).

| Criterion | Result |
|---|---|
| Same verdict | **No.** Exactness: holds (unattended, current commit `52b7bbf`) against does not hold (interactive, paper-era code). Both runs found the same root cause: the authors' sequential reference computes the γ gradient from absolute times. The verdicts differ because the runs tested different code. |
| Human touches | **1** (the brief), under the target of two. The rule was settled by the agents in 2 rounds (2 blocking points resolved, 2 advisory conceded by the reviewer). |
| Time | About 1 h from the approval to the report (L2 21 min, L3 32 min), against an estimate of 5 to 6 h. |
| Caught or missed | Caught: the weak baseline (a compiled loop is 6–7× faster than the scan on CPU), the paper's error thresholds not reproduced at L2, and every CPU-only limit stated. Missed: L1 flagged that the pinned commit may postdate the paper's runs ("gamma grad fix" near the head) and left it open; neither the brief nor the review acted on it. A person reading L1 would have asked for the older commit. |

This is risk 1 below (fewer mid-course catches) in a concrete form: an open question in L1 does not reach the brief.
Fix, added after this test (in the level instructions, commit `f14033e`): L1 dates the code against the paper
and names the paper-era commit, instead of leaving the question open (flag `code_version`); the brief gets a
`## Code` section and a `code: pinned / paper-era / both` setting per claim, `both` by default for a claim a later
commit changed; L2 reproduces with the paper-era code; the rule names the code it tests and lets the paper-era code
decide a verdict about the paper's numbers; the rule review has a "Code tested" check, blocking when the test runs
other code without saying so. Scope of the test: one paper, one run, at the interactive audit's scale,
not the paper's (A100).

**Rerun with the fix (2026-12-15, same paper, a locally built image from `f14033e`, 8-core CPU, brief approved
unedited).** Files: [docs/examples/unattended-hawkes-codever-2604.01342/](examples/unattended-hawkes-codever-2604.01342/).
The fix worked as written, and the run surfaced new caveats:

| Criterion | Result |
|---|---|
| Code version settled in L1 | **Yes.** L1 dated the paper (v1 2026-04-01, v3 2026-11-07) against the pinned commit (2026-11-26), found `858dc43` ("gamma grad fix", 2026-11-02) and named the paper-era commit `8b34e6a` (2026-03-17). |
| Brief and rule | The brief ran exactness on the paper-era and current code. The rule, settled by the agents in 2 rounds (3 blocking points resolved), made `8b34e6a` decide the verdict. The agent found `858dc43` has the same tree as the pinned commit and ran two versions, not three. |
| Same verdict as the interactive audit | **Yes, in name:** exactness "does not hold (paper-era 8b34e6a)", against "does not hold (paper-era code)". The γ-gradient error reached 1.35 at N=10⁶ on `8b34e6a` (limit 1e-4; interactive: up to 8.1e-2). |
| Human touches | **1** (the brief). |
| Time | About 1.5 h from the approval to the report (L2 47 min, L3 34 min). |
| New caveats | (1) The current code also fails here (26 of 76 gradient checks), where phase A found it holds: the data, the epoch-10 fitted parameters and larger N matter, not only the code version, and many large errors sit on small gradient entries. (2) The α gradient also fails (up to 1.2); the interactive audit flagged only γ, so part of this verdict rests on a finding it did not make. The weakest violations are 1.0–1.1× the limit at N=100. (3) The report's summary table leaves "(paper-era 8b34e6a)" off the verdict; `L3_test.md` has it. |

Speed changed from inconclusive to "does not hold on CPU against a compiled loop (current code)": the agent's own
numba loop was 3–5.5× faster than the scan. This says nothing about the paper's A100 timing.

## 9. Risks and open questions

1. **Fewer mid-course catches.** A human who sees a bad plan or a misread claim mid-run stops it at once; an
   unattended agent may spend its whole budget first. The brief review, the quick-before-full gate and the review
   pass reduce this; how much is what the phase A test measures.
2. **Subscription usage limits.** With a Claude plan token, a long run can stop at the usage limit. `audit.sh`
   should detect this, write `BLOCKED.md` and allow a resume, not lose the work. Built 2026-12-15: the agent's
   final error (`"is_error":true` with a 429 or a usage-limit or credits message) writes a `BLOCKED.md` that needs
   no approval and is set aside by the rerun; a batch stops starting papers. Tested with a stand-in `claude`.
3. **`--max-budget-usd` covers API billing only.** With a subscription, the wall clock is the only spend limit on
   the agent's side.
4. **Is a hash of the rule enough?** It proves the rule file did not change after approval. It does not prove the
   code implements the rule; that is the review pass's job, and a human reading `work/` remains the strongest check.
5. **Network restriction.** An allowlist of package and dataset hosts would make the container safer, but each
   paper needs different hosts. Open.
6. **Review agent quality.** The same model reviewing its own kind of work may share its blind spots. A different
   model for the review is worth testing.
