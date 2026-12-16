<div align="center">

# Paper audit

**Agentic reproducibility and falsification audits for ML and computational research papers.** An AI agent reads
the paper, audits the authors' code, reruns their experiments and tests each claim against a pre-registered
pass/fail rule, then writes a structured report.

[![License: MIT](https://img.shields.io/badge/license-MIT-2ea44f)](LICENSE)
[![Docker image](https://img.shields.io/badge/image-ghcr.io%2Fskhabiri%2Fpaper--audit%3Av1.1-2496ED?logo=docker&logoColor=white)](https://github.com/users/skhabiri/packages/container/package/paper-audit)
[![Platforms](https://img.shields.io/badge/platforms-amd64%20%7C%20arm64-6e7781)](CHANGELOG.md)
[![Agent: Claude Code](https://img.shields.io/badge/agent-Claude%20Code-D97757)](#which-agent-and-model)
[![Changelog](https://img.shields.io/badge/changelog-v1.1-8250df)](CHANGELOG.md)
[![Example audits](https://img.shields.io/badge/example%20audits-7-bf8700)](papers/README.md)

[Features](#features-at-a-glance) ·
[Quick start](#quick-start) ·
[In depth](#in-depth) ·
[Examples](#examples) ·
[Reference](#reference) ·
[Troubleshooting](#when-something-goes-wrong)

</div>

You give it a paper. An AI agent reads it, audits the authors' code, and, as far as you ask, reruns their
experiments and tests each claim: human-in-the-loop when you want to steer, fully autonomous when you want a quick
review. You get the same report every time, with an audit trail that traces every number to a result file.

## Features at a glance

| Feature | What it gives you |
|---|---|
| 🎚️ **Choose how deep** | Four audit levels: claim extraction (L0), a code-to-paper consistency audit (L1), reproduction (L2) and a falsification test (L3), from minutes to hours. Stop at any level: each leaves a file you can read. |
| 🤖 **Autonomous mode for a quick review** | An unattended, agentic pipeline takes a paper from reading to a tested report with one command, within the budget and time caps you set. |
| 📚 **Batch mode: triage many papers, then test the best** | [`./batch.sh papers.txt`](#a-batch-of-papers) audits a list of papers, several at a time, each at its own level (`--level` on its line). It writes a summary table per paper and a ranking of every claim by testability, value and cost, so you pick what to test next. Papers already done are skipped, and one that fails does not stop the rest. See the [sample batch](batches/mixed-levels/summary.md). |
| 👤 **Human-in-the-loop when you want to steer** | Interactive mode: you approve the plan, the hardware, the cost and the pass/fail rule, in a session with the agent. |
| 📝 **A run spec with a free default and a best match** | Before an unattended run, a short brief (the run specification) lists what will run. The default is the simple, zero-cost option; next to it, the brief names the setting closest to the paper (its GPU, its full scale) with its time and cost, for a cost-aware choice. |
| 🤝 **Multi-agent orchestration** | The pass/fail rule is pre-registered: written before any result exists. A reviewer agent challenges it (adversarial review) and the two negotiate every point in a tracked ledger, in a bounded number of rounds; a data-checker agent validates it against the reproduced data. The script orchestrates the turns. |
| ♻️ **Resume, or start from a clean slate** | Resume interrupted or unfinished work (`--reuse`), reusing a cached result only when its provenance matches: environment, package versions, code commit, settings, seeds. Or rerun a level from scratch, with earlier files archived. |
| ☁️ **Multi-cloud compute, with cost estimates** | Your machine (CPU or Apple GPU), Google Colab, RunPod, Lor, AWS, Azure, GCP or any SSH host, on GPU or TPU. The agent estimates runtime and cost before anything is spent. |
| ⏱️ **Budget guardrails** | Wall-clock and spending caps enforced by the script for autonomous runs; `--extend` gives a running audit more time. |
| 🐳 **Containerized and isolated** | A multi-arch Docker image (amd64, arm64) with pinned dependencies gives a reproducible environment on any machine, and filesystem isolation: the authors' code sees only its paper's folder. Each paper also gets its own locked Python environment (uv). For lower-level control, run [`./audit.sh`](audit.sh) directly. |
| 📋 **A report you can check** | A structured report: a verdict per claim, each concern with its page or `file:line`, the evidence with its provenance, and the commands to rerun everything. [Seven example audits](papers/README.md), run mostly at reduced scale to show the route, not as exhaustive audits. |

```mermaid
flowchart LR
    P[/"📄 Paper"/] --> L0["<b>L0 Read</b><br/>claims and<br/>warning signs<br/>⏱ minutes"]
    L0 --> L1["<b>L1 Code</b><br/>paper ↔ code<br/>⏱ under 1 hour"]
    L1 --> L2["<b>L2 Reproduce</b><br/>same numbers?<br/>⏱ hours"]
    L2 --> L3["<b>L3 Test</b><br/>rule, then test<br/>⏱ hours to days"]
    L3 --> R[["📋 <b>report.md</b><br/>rebuilt after<br/>every level"]]
    classDef paper fill:#6e7781,stroke:#57606a,color:#fff
    classDef l0 fill:#0969da,stroke:#0550ae,color:#fff
    classDef l1 fill:#1a7f37,stroke:#116329,color:#fff
    classDef l2 fill:#bf8700,stroke:#9a6700,color:#fff
    classDef l3 fill:#cf222e,stroke:#a40e26,color:#fff
    classDef rep fill:#8250df,stroke:#6639ba,color:#fff
    class P paper
    class L0 l0
    class L1 l1
    class L2 l2
    class L3 l3
    class R rep
```

Verdicts: 🟢 **holds** · 🔴 **does not hold** · 🟡 **inconclusive** · ⚪ **not tested** (no L3 test yet).

> [!IMPORTANT]
> **Read reports as leads, not verdicts.** An AI agent writes them. Until a claim has an L3 test it is "not tested",
> and its concerns are warning signs to check against the cited page or `file:line`. The agent can be wrong. Contact a
> paper's authors before citing a concern publicly.

## Quick start

You need Docker, git and a Claude subscription (or an Anthropic API key).

```bash
git clone https://github.com/skhabiri/paper-audit.git
cd paper-audit
docker pull ghcr.io/skhabiri/paper-audit:v1.1
export PAPER_AUDIT_IMAGE=ghcr.io/skhabiri/paper-audit:v1.1
```

Load your credential: run `claude setup-token` in a terminal and copy the token it prints. Then, on a Mac:

```bash
export CLAUDE_CODE_OAUTH_TOKEN=$(pbpaste | tr -d '[:space:]') && pbcopy </dev/null
```

Audit a paper:

```bash
./docker-audit.sh 2604.01342                                             # read it, audit the code
./docker-audit.sh 2604.01342 --level L3 --unattended --accept-defaults   # on to tested claims
```

The report is in `papers/2604.01342/report.md`. For more commands, see [Examples](#examples). To run on Linux, use
an API key or load the credential another way, see [Run in Docker](#run-in-docker).

<details>
<summary><b>📋 See a sample report</b> (an unattended run on the DC paper, 2026-12-15)</summary>

<br/>

The summary table from a real [`report.md`](docs/examples/negotiation-2604.17560/report.md), copied as written. L0–L2 were done earlier; this run
tested only C1 and C2, the two quick claims the brief selected.

| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1a: Monomial θ1θ2θ3²θ4⁴: the explicit identity is correct, uses 2+7 atoms, and the DC count is 30 | **holds**, strong for the exact algebra; the "at least 30" lower bound is not independently confirmed (our own rank bound gives 12, so it rests on the theorem) | Abstract claims more than the theorem covers (L0, open). Cannot show: that the bound is tight, or anything outside monomials with power atoms. "Exponentially smaller" was not tested | L3 |
| C1b: "only 4 atoms" for the BDC form | **does not hold** as stated under the paper's own atom definition (needs 6), moderate: exact count, but it is a counting convention (rule reviewed by an agent, not a person: check the rule before citing) | Holds if each block's one-variable term counts as one atom | L3 |
| C2: ReLU-network BDC structure (A, B nonnegative and convex per block, F = A − B) | **holds**, moderate: no counterexample in random sampling, not a proof | Float32 cancellation: cleared on tested nets. Cannot show: convexity at trained weights, or all inputs | L3 |
| C3: Convergence rates for BDCA | **not tested** | Theory assumes exact block solves, the experiments use fixed inner steps (L0/L1, confirmed); ℓ-smoothness figure has no code | L1 |
| C4: Stochastic BDCA beats SGD on CIFAR10 and matches it on FashionMNIST | **not tested** | ~151× more backward passes than SGD (confirmed); SGD untuned and without momentum (confirmed); text states a different CIFAR10 network than the code (confirmed); bs 1024/2048 runs not reported (confirmed); no FashionMNIST code (confirmed) | L2 |
| C5: ℓ1−ℓQ gives lower error and sparser codes than ℓ1; BDCA beats GD | **not tested** | Q set to the true sparsity (confirmed); sparsity cutoff 0.01 unstated (confirmed); error definition differs from text (confirmed); GD comparison has no code (open); BSDS500 not run | L2 |

Each claim then gets its own section: the exact quote, what it is compared against, the concerns, an evidence table
(paper vs measured, with the result file for each number), the verdict and where the claim does hold. The report
also says how the brief and the rule were approved. More reports: [`papers/`](papers/README.md).

</details>

<details>
<summary><b>📋 See a full-scale GPU report</b> (an unattended run on the LLQR paper, 2026-12-15, Lor 8x H100, $34.80)</summary>

<br/>

The C1 row of a real [`report.md`](papers/2605.04230/report.md), copied as written. The brief selected one claim, C1
(Table 1, CIFAR-100), at the paper's own scale: 200 epochs, 5 seeds per arm, the full dataset. C2-C5 were read and
flagged at L1 but not tested (ImageNet, missing code or unreleased settings).

| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: ResNet-18 / CIFAR-100: SGDM+LLQR (E-KFAC, NGD) beats SGDM, 79.96 ± 0.10 vs 78.97 ± 0.22 | **holds** (moderate) on held-out train[45000:], final eval (pinned = paper-era code, held-out copy); size vs +0.99: consistent; 'small' and 'consistent' are not tested; the overhead part is not tested. "Moderate" misses "weak" by 0.002 pp (L3_test.md). Brief's "cannot show": "a held-out gap precisely: ... it can separate "about 1 pp" from "about 0", not 1.0 from 0.6; results at 50k train size" | `data_leakage`: confirmed in code, but the gain survives on held-out data (L3); `paper_code_mismatch` confirmed (docs/presets do not launch the paper config); `unequal_tuning` open (no SGDM sweep); `unstated_cost` (×1.32 at equal epochs, not tested); `weak_statistics` (seeds vary init only); `selective_reporting` (best of 6 variants) | L3 |

What the levels found:

| Level | Setting | Paper | Measured |
|---|---|---|---|
| L2: reproduce | authors' code at the paper's config, test set, 5 paired seeds | +0.99 pp (79.96 vs 78.97) | +0.58 ± 0.21 pp (79.79 vs 79.21) |
| L3: test | train on 45k, score the 5,000 images the authors' test-set tuning never saw | (none) | +0.79 pp, 90% interval [+0.20, +1.38], LLQR ahead in 5 of 5 seeds: **holds**, size consistent with +0.99 |

The L3 rule was written before any held-out number existed and settled by a reviewing agent and a data checker.
The run started three Lor instances through the money-cap guard and stopped each one itself; the human approved the
brief and edited it twice (to add a data host and to add L3).

</details>

---

## In depth

The sections below explain each feature in detail, for when you want to know exactly what happens. Commands are
written with `./audit.sh`; `./docker-audit.sh` takes the same arguments.

- **What it does:** [Which papers it is for](#which-papers-it-is-for) · [The four audit levels](#the-four-audit-levels)
- **Modes and controls:** [Interactive or unattended mode](#interactive-or-unattended-mode) · [Run L2 and L3 unattended](#run-l2-and-l3-unattended) (the brief, the
  rule's negotiation, caps and `--extend`) · [Resume with --reuse, or start from a clean slate](#resume-with---reuse-or-start-from-a-clean-slate) · [Compute for L2 and L3](#compute-for-l2-and-l3)
- **Setup:** [Run in Docker](#run-in-docker) (recommended) · [Run audit.sh directly, without Docker](#run-auditsh-directly-without-docker) · [Set up with an AI assistant](#set-up-with-an-ai-assistant) ·
  [Audit a new paper, step by step](#audit-a-new-paper-step-by-step)
- **Internals:** [How it works: orchestration script, agents, instructions](#how-it-works-orchestration-script-agents-instructions) · [Where the results go](#where-the-results-go) · [The report](#the-report) ·
  [What the agent looks for](#what-the-agent-looks-for) · [The rules the agent follows](#the-rules-the-agent-follows) · [Design decisions](#design-decisions) · [What has been tested](#what-has-been-tested)

## Which papers it is for

It tests claims that **computation can settle**: a number, a comparison or a property that you get by running
code. The agent reads any paper, but it can only test what it can run.

| Fit | Papers | What you get |
|---|---|---|
| **Good** | Machine learning and AI papers with experiments; computational papers in optimization, statistics, numerical methods and similar fields. Public code helps a lot, but L3 can build its own test without it | all levels; verdicts from L3 tests |
| **Partial** | Papers that mix theory and experiments (the DC example has theorems and experiments) | the experiments are tested; theorems and proofs are read and flagged (L0, L1) but never verified, so they stay "not tested" |
| **Partial** | Claims that need far more compute than you allow (large-scale pretraining, weeks of GPU time) | tested at a reduced scale the brief states, with what that scale can and cannot show |
| **Not a fit** | Pure mathematics or theory (proofs only); wet-lab or field science (chemistry, biology, physics experiments); human-subject studies; claims that rest on private data, closed models or hardware you cannot get | L0 and L1 still run and list the warning signs, but nothing can be tested |

The examples in [papers/](papers/README.md) show the range: point processes, optimization, bilevel learning,
satellite networks, reservoir computing and data valuation, all with computational claims.

## The four audit levels

The audit goes as deep as you ask, one level at a time:

| Level | What happens | Cost | Your part: interactive | Your part: unattended |
|---|---|---|---|---|
| **L0 Read** | Finds the paper's main claims, what each is compared against, and the warning signs in the text | minutes, no compute | none | none |
| **L1 Code audit** | Finds the authors' code and checks whether it does what the paper says | under an hour, no GPU | none | none |
| **L2 Reproduce** | Runs the authors' code and checks whether it gives the authors' numbers | hours, maybe a GPU | approve the plan (hardware, time, cost) and the commands, in the session | approve the brief once, before L2; it covers L2 and L3 (or nothing, with `--accept-defaults`) |
| **L3 Test** | Writes a pass/fail rule for each claim, then runs a fair test of it | hours to days | approve the rule before it runs, in the session | none: the agents settle the rule; you answer only if a run stops with a question |

L0 and L1 run on their own. By default L2 and L3 open an interactive session, because they spend compute and run
code, so you stay in control (to run them without a session, see [Run L2 and L3 unattended](#run-l2-and-l3-unattended)):

- The first interactive session asks whether you trust the `paper-audit` folder. Answer yes; it is this repository.
- The agent first proposes a plan (which results, on what hardware, how long, what it costs) and waits for your
  answer in the session.
- Whether it then asks before each command depends on Claude Code's permission mode, which you can switch with
  Shift+Tab in the session. In the default mode you approve each command. In auto mode it runs them without asking,
  but the rules in [`compute/common.md`](compute/common.md) still require your OK before anything that costs money.
- Long runs go to the background with their logs. Keep the session open until it says the level file is written
  and its background jobs are stopped, then type `/exit`; the script then rebuilds the report.

At the end, **`report.md`** gives, for each claim: a verdict (🟢 **holds**, 🔴 **does not hold**, 🟡 **inconclusive** or
⚪ **not tested**), the concerns found, the evidence (paper vs measured, with source files), where the claim does
hold, and how to rerun everything.

## Interactive or unattended mode

L0, L1 and the report always run on their own. L2 and L3 spend compute and run the authors' code, so they run in
one of two modes, and the difference is **when you decide, and who checks the agent**:

- **Interactive** (the default, human-in-the-loop): you sit with the agent in a Claude Code session. It proposes a plan, the hardware
  and the cost; you approve them, and each command if you like; you approve the pass/fail rule before the test.
  You are the check, so there are no caps: you stop the session when you want.
- **Unattended** (`--unattended`, autonomous): you decide **before** the run, in a short brief: which claims, at what scale, on
  which machine, with which caps. Then no one needs to be there. The script orchestrates three agent roles: an
  author drafts the test rule, a reviewer challenges it and the two negotiate it, and a data checker validates it
  against L2's data; the script enforces the caps and the approvals, and stops with
  a question in a file if the agents need you.

```mermaid
flowchart TB
    IH(["👤 <b>Interactive</b><br/>you decide<br/>as it goes"]) --> i1["agent proposes<br/>a plan"]
    i1 --> i2["you approve<br/>plan, commands"]
    i2 --> i3["you approve<br/>the rule"]
    i3 --> i4["the test runs"]
    UH(["🤖 <b>Unattended</b><br/>you decide<br/>first"]) --> u1["you approve<br/>the brief"]
    u1 --> u2["agents settle<br/>the rule"]
    u2 --> u3["script enforces<br/>caps, approvals"]
    u3 --> u4["the test runs"]
    classDef head fill:#6e7781,stroke:#57606a,color:#fff
    classDef you fill:#bf8700,stroke:#9a6700,color:#fff
    classDef agent fill:#D97757,stroke:#b35d3f,color:#fff
    classDef run fill:#1a7f37,stroke:#116329,color:#fff
    classDef script fill:#0969da,stroke:#0550ae,color:#fff
    class IH,UH head
    class i2,i3,u1 you
    class i1,u2 agent
    class u3 script
    class i4,u4 run
```

**Which to choose.** Interactive when you want to steer: a new kind of paper, paid GPUs, or a rule you want to
write yourself. Unattended when the decisions can be made up front and the run is long: it goes on without you,
within caps you set, and its report says exactly what an agent decided and what a person approved. You can switch
between level runs: an interactive run can build on unattended work, and the other way round. Each mode keeps its
own controls; nothing from one is enforced in the other.

| | Interactive (default) | Unattended (`--unattended`) |
|---|---|---|
| Where the decisions are made | in the session, as the agent asks | before the run, in `brief.md` (approved with `--approve`); the agents settle the L3 rule |
| `brief.md` (claims, scale, seeds, caps) | **not used**: the agent proposes a plan in the session and you answer there | required; the run waits until it is approved |
| Wall clock cap | **none**: you are there and stop the session when you want | `wall clock` in the brief, per level run (default 4 h); the script stops the agent at the cap. Raise it in the brief and approve again, or give more time to a run in progress with `--extend <hours>` |
| Agent spend cap | your Claude Code plan's own limits | `agent cap (tokens)` in the brief (default $0: Claude plan only) |
| Paid compute (RunPod, clouds) | allowed; the agent asks before anything that costs money | only on Lor (`--compute lor --no-container`), within the money cap you approve; otherwise `local` or `ssh`, money cap $0 |
| Commands | approved by you (or not, if you switch the session to auto mode) | run without approval, in Docker by default |
| Fresh start or `--reuse` | you choose with the command; a fresh start tells you it can build on earlier work instead | the same. When a run stops (a question, the wall clock, a failure), the stop message prints the command with `--reuse` that continues it |
| The L3 rule (`L3_rule.md`) | fresh: written in the session; `--reuse`: the existing one shown to you to approve or edit. You approve it there before the test runs, and the script offers to record that approval | fresh: written before L2 runs (after it, if L2 was already done); reuse: the existing one. Either way a separate agent reviews it and they settle it by negotiation, with no person |
| Data check of the rule after L2 | no separate check: problems come up in the session and you decide | `data_check.md`, by a separate agent; problems are settled by negotiation with the rule's author |
| A question from the agent | asked in the session | written to `BLOCKED.md`; the run stops until you answer and rerun |
| What the report says about approvals | the level ran interactively, approved by a person | how the brief and the rule were approved (by you, as drafted, or by the agents, also when they changed a rule a person had approved), and any `--extend` |

`--status` shows the mode of each level run so far.

## Run L2 and L3 unattended

> [!NOTE]
> Newer than the interactive route: tested on real papers at reduced scale, and once at a paper's full scale on GPUs (LLQR on Lor; see
> [What has been tested](#what-has-been-tested); phase A of [docs/autonomy-design.md](docs/autonomy-design.md)).
> In the one side-by-side test, the unattended run reached the same verdict as the interactive audit with one human
> touch (on the paper the code-version step was made from). Part of its evidence differed, most likely because the
> agent chose its own test data and sizes: the errors are relative, and many of the large ones fall on small
> gradient entries ([the comparison](docs/examples/unattended-hawkes-codever-2604.01342/)).
> Use it for a quick triage, and the interactive route when a verdict matters.

```mermaid
flowchart TB
    subgraph before["Before L2: you, then the agents"]
        direction LR
        B["📝 <b>brief.md</b><br/>you approve it"] --> RD["✍️ <b>rule</b><br/>drafted<br/>before L2"]
        RD --> NG["🤝 <b>review</b><br/>negotiated<br/>points.md"]
    end
    subgraph run["The run: no person needed"]
        direction LR
        L2["▶️ <b>L2</b><br/>reproduce"] --> DC["🔎 <b>data check</b><br/>can the rule<br/>be applied?"]
        DC --> L3["🧪 <b>L3</b><br/>test"]
        L3 --> REP[["📋 <b>report</b>"]]
    end
    before --> run
    run -.->|"cap, question<br/>or failure"| BL(["⏸ <b>BLOCKED.md</b><br/>rerun with<br/>--reuse"])
    classDef you fill:#bf8700,stroke:#9a6700,color:#fff
    classDef agent fill:#D97757,stroke:#b35d3f,color:#fff
    classDef check fill:#0969da,stroke:#0550ae,color:#fff
    classDef runc fill:#1a7f37,stroke:#116329,color:#fff
    classDef out fill:#8250df,stroke:#6639ba,color:#fff
    classDef stop fill:#cf222e,stroke:#a40e26,color:#fff
    class B you
    class RD agent
    class NG,DC check
    class L2,L3 runc
    class REP out
    class BL stop
    style before fill:transparent,stroke:#6e7781
    style run fill:transparent,stroke:#6e7781
```

If the data check finds a problem, the rule's author amends it and the data checker judges the amendment, in the
same negotiation as the review.

**How a run goes.**

1. The first `--unattended` command runs L0 and L1 if they are missing, has the agent draft `brief.md`, and stops.
2. You read and edit the brief, then approve it (`--approve brief` records its sha256 in `approvals/<id>.txt`).
3. The same command again runs the rest: the rule and its negotiation, L2, the data check, L3 and the report.
   `--status` shows where it is at any point.

With `--accept-defaults` the brief is taken as drafted, so one command goes from the paper to the report. The
commands are in [Examples](#hands-off-from-the-paper-to-a-tested-report).

### The brief

**How the brief is drafted.** The script detects the machine (CPU cores, memory, GPU or
Apple GPU, free disk; inside Docker, the container's limits) and the agent fits the brief to it: it selects
(`[x]`) only the claims that can run there, lists the others unselected (`[ ]`) with the reason, reduces the
scale where needed and says for each claim what that scale **can and cannot show**. Default caps: 4 h of wall
clock per level run, and **free**: $0 of compute and $0 of agent spend, meaning the agent runs on your Claude plan
and the script refuses to start if the run would be billed to an `ANTHROPIC_API_KEY`. To allow API spending, set
`agent cap (tokens): $<n>` in the brief and approve it. Colab is never a default: it needs your browser.

**The knobs in the brief.** Everything an unattended run may do is in `papers/<id>/brief.md`, which you edit and
approve (`--approve brief`). Each line is a working default, so you change only what you want:

| Knob | In `brief.md` | Default | What it controls |
|---|---|---|---|
| Claims to reproduce | `## Claims to reproduce (L2)`, `[x]` or `[ ]` per claim | the claims that fit the machine | which of the authors' results L2 reruns |
| Claims to test | `## Claims to test (L3)`, `[x]` or `[ ]` | as above | which claims get an L3 test, and the test idea |
| Setting, scale, seeds | on each claim's line | reduced to fit, with what that scale **can and cannot show** | how close to the paper each run is |
| Code version | `## Code`, and `code:` on each claim's line | `both` (the paper-era commit and the current one) for a claim a later commit changed; otherwise `pinned` | which version of the authors' code each claim runs on; the paper-era code decides a verdict about the paper's numbers |
| Best match | a `# best match:` comment under a line | never selected | the paper's own setting, its time and cost, and how to choose it |
| Target and GPU | `## Compute`: `target`, `GPU` | `local`, the detected machine | where it runs (`local` or `ssh <host>`) |
| Money cap (compute) | `money cap (compute)` | `$0` | must stay `$0`, except on `lor`: the agent proposes a cap from its estimate and you approve it |
| Agent cap (tokens) | `agent cap (tokens)` | `$0`: your Claude plan only | `$<n>` allows API spending up to n per level run |
| Wall clock | `wall clock` | `4 h` per level run | when the script stops the run; more time for a run in progress with `--extend` |
| Allowed without asking | `## Allowed without asking` | changes tied to timings | what the agent may change on its own, for example "seeds 5 → 3 if one seed takes over 20 min" |
| Not allowed | `## Not allowed` | fixed | editing the brief or the rule, paid compute, tuning the authors' method |
| Known blockers | `## Known blockers` | what L1 found | what the agent does if it hits one (skip the claim, note it) |

**Defaults and the best match.** Each default is the safe, free choice. Where it differs from the paper's own
setup (its GPU, full scale, seeds), the brief adds a `# best match:` comment with the setting closest to the paper,
its time and cost, and how to choose it (for example `--compute runpod --gpu "A100 80GB"`, which runs
interactively). Nothing is chosen for you: edit the line and approve the brief to use it.

**Skipping the review of the brief** (`--accept-defaults`). The approval is recorded as `auto` in
`approvals/<id>.txt`, `--status` shows "as drafted, not reviewed", and the report says that the scope and scale
were chosen by the agent and not reviewed by a person, and gives each claim's "cannot show" limit next to its
verdict. `--accept-defaults` only takes a brief that was never approved. In Docker, the brief is drafted inside the
container and approved by [`docker-audit.sh`](docker-audit.sh) on your machine, which then starts the container again.

### The test rule: pre-registered, reviewed, negotiated

**The rule is written before L2**, so it is fixed before any result is seen (a preregistration): the report says
so. This needs `--level L3` on the run that does L2. If you run `--level L2` first and `--level L3` later, the
rule is written after L2's results exist, and the report says it is not blind (as in the
[LLQR](papers/2605.04230/report.md) audit). To add L3 later without that, decide on it in the brief before L2 and
start with `--level L3`. A fresh L3 writes a new rule; a run with `--reuse` keeps the existing one, whichever mode wrote it (see
[Resume or start clean](#resume-with---reuse-or-start-from-a-clean-slate)).

**An independent review.** A fresh agent that sees the paper and the rule, but not the drafting agent's log,
reviews it ([`levels/rule_review.md`](levels/rule_review.md)): the exact quote, that the rule judges only what the quote commits to (size
words such as "remarkable" included), that every condition is a number the test writes and every branch can be
reached, that any reference is itself checked, that units sharing a source are not counted as independent, and
that the comparison is fair. It writes `papers/<id>/rule_review.md` with numbered findings, each **blocking** or
**advisory**, ending `Verdict: ACCEPT` (no blocking finding open) or `Verdict: CHANGES NEEDED`. `--review-model
opus` (for example) runs the review on a different model from the drafting agent, so the two are less likely to
share a blind spot.

**The negotiation**, run by the script ([`levels/negotiation.md`](levels/negotiation.md)). The author does not
simply apply every request, and the agent that raised a point has the final say:

```mermaid
sequenceDiagram
    autonumber
    participant Au as ✍️ Rule author
    participant Sc as ⚙️ audit.sh
    participant Rv as 🔍 Reviewer / data checker
    Au->>Sc: L3_rule.md
    Sc->>Rv: review the rule
    Rv->>Sc: points, blocking or advisory (points.md)
    loop each round, at most 6
        Sc->>Au: the open points
        Au->>Sc: accept, counter or dispute, with evidence
        Sc->>Rv: the answers and the rule diff
        Rv->>Sc: resolved, conceded, insist or ruling
        Note over Sc: progress = a blocking point closed,<br/>none reopened
    end
    alt no progress
        Sc->>Rv: rulings round: concede or rule on every open point
    end
    Sc->>Sc: settled: the rule is recorded as auto-reviewed
```

1. **The author answers each point** ([`levels/rule_revise.md`](levels/rule_revise.md), in `rule_response.md`): `accept` (and change the
   rule), `counter` (a different change, with its pros and cons), or `dispute` (change nothing, with evidence the
   reviewer can check: a quote, a `file:line`, a count, a short check).
2. **The raiser judges each answer** in the next round: `resolved`, `conceded` (the author is right), `insist` (one
   sentence why, with evidence; once per point), or `ruling`: after a second disagreement it writes the exact text
   the rule must contain, and the author applies it (`ruled`). New blocking points are allowed only on text that
   changed; round 1 must cover everything.
3. **The ledger, `papers/<id>/points.md`,** holds every point and its status. Only the raiser writes it; the script
   reads it, undoes any edit by the author, and overrides a verdict that says "settled" while the ledger still has
   blocking points open.
4. **Progress** is measured from the ledger: a round makes progress if it closes at least one blocking point and
   reopens or drops none. A round without progress is followed by a **rulings round**: the raiser must concede or
   rule on every open point, and the author applies the rulings.
5. **Closing without agreement.** If the rulings round does not settle it, or after 6 rounds
   (`PAPER_AUDIT_REVIEW_HARD_ROUNDS`), the draft is closed with the **most conservative default** for each
   unsettled point ([`levels/rule_close.md`](levels/rule_close.md): the change the reviewer asked for when it only makes the rule stricter,
   otherwise the part becomes inconclusive or reported only, listed under "Unresolved review points").

**The life of one point** in the ledger, as [`levels/negotiation.md`](levels/negotiation.md) defines it:

```mermaid
stateDiagram-v2
    [*] --> open: raiser raises it
    open --> answered: author accepts,<br/>counters or disputes
    answered --> resolved: the change fixes it
    answered --> conceded: the author is right
    answered --> insist: not fixed (once)
    insist --> ruling: author disagrees again
    ruling --> ruled: author applies<br/>the exact text
    open --> noted: advisory point
    resolved --> [*]
    conceded --> [*]
    ruled --> [*]
    noted --> [*]
```

Blocking points must all be closed before the rule is accepted; advisory points never block.

**A real negotiation.** From the unattended run in the sample report above (all files in
[`docs/examples/negotiation-2604.17560/`](docs/examples/negotiation-2604.17560/)). The rule author drafted the C1 and C2 tests; the reviewer raised 2 blocking and 4 advisory points in
round 1, the author accepted all six and changed the rule, and round 2 closed both blocking points:

| Round | Reviewer's verdict | Blocking open | Advisory open | What happened |
|---|---|---|---|---|
| 1 | `CHANGES NEEDED` | 2 | 4 | R1.1: the identity was transcribed by hand from the TeX, so a typo would give a false "does not hold"; the script must parse `main.tex:401-405` itself. R1.2: the rule could never fail the "at least 30 atoms" bound; add a failure condition |
| 2 | `ACCEPT` | 0 | 1 | both blocking points `resolved`; two new advisory points, one left open (contradictory float wording) |

The ledger after round 2 ([`points_draft_r2.md`](docs/examples/negotiation-2604.17560/points_draft_r2.md)), as the reviewer wrote it:

```
- **R1.1** [blocking] resolved: C1 (a),(b): script now parses `main.tex:401-405` and asserts equality with the transcription (R5); mismatch gives INCONCLUSIVE.
- **R1.2** [blocking] resolved: C1 (c),(e): fewer-than-bound constructions now fail in (c) and (e); odd-s counts must equal prod(b+1).
- **R1.3** [advisory] noted: C1 (c): VERDICT first line states "lower bound not independently confirmed" when r_f < 30; applied.
- **R1.4** [advisory] noted: C1 overall: sentence reconciling (d) with PARTLY HOLDS added.
- **R1.5** [advisory] noted: C2 C-ref: precision, seed, init and inputs specified.
- **R1.6** [advisory] noted: C2 scale: float64 lines interleaved across all 13 blocks; float32 after gate.
- **R2.1** [advisory] noted: C1 (d): PARTLY HOLDS is foreseeable from Acc-D = 6; the rule says so; no change needed.
- **R2.2** [advisory] open: C2 C-ref: wording "float64 relu_bdc_AB ... run in float32" is contradictory; say "run in float32".
```

The whole negotiation took about 2.5 minutes (`negotiation.log`: start 02:45:23, round 1 at 02:46:59, round 2 at
02:47:54). Both blocking points made the test able to fail where it could not before: a misread identity now gives
"inconclusive" instead of a false verdict, and too few atoms now fails the lower-bound part. The test then ran
under the settled rule; its **does not hold** for C1b ("4 atoms" needs 6 under the paper's own definition) is
flagged in the report as resting on a rule reviewed by an agent, not a person.

**The data check after L2.** A separate agent ([`levels/data_check.md`](levels/data_check.md)) confirms the rule can be applied to the data
L2 produced: every quantity it names exists, every gate can be met with the number of units there are, and L2's
statements about the code are right. It reads field names, shapes and counts, never the outcomes the rule judges,
and ends `Data check: OK` or `Data check: PROBLEMS`. Problems are fixed by dated amendments, negotiated the same
way, with the **data checker** as the judge (it can run short checks on the code and the data, never on the
outcomes), so a wrong amendment is caught. If that negotiation ends without agreement, the run stops for a person.

**Limits.** Each negotiation has its own 6 rounds. The whole run has at most 4 negotiations and 24 rounds
(`PAPER_AUDIT_NEGOTIATIONS`, `PAPER_AUDIT_NEGOTIATION_ROUNDS`); then it stops for you. A person's approval of the
rule (`--approve rule`), or a fresh L3, renews them.

**What the report says.** Every round's judgement, answers, ledger and rule diff are kept in `logs/`. The settled
rule is recorded as `auto-reviewed` (settled) or `auto-closed` (no agreement); in Docker, [`docker-audit.sh`](docker-audit.sh) records
it on your machine and starts the container again. No person read the rule, so the report puts "rule reviewed by
an agent, not a person: check the rule before citing" next to every **does not hold** verdict, names every point
the raiser **ruled over the author's objection**, with the objection, and says when the agents changed a rule a
person had approved.

**To decide the rule yourself,** run L3 interactively (`./audit.sh <id> --level L3`, or with `--reuse` to start
from the rule the agents settled). A rule you approve there is the starting point of a later unattended run with
`--reuse`. If the agent review of a version you approved had open points, `--status` and the report say you
approved over them and list them.

### Caps, time and progress

What the script enforces, not the agent:

| Check | What happens |
|---|---|
| The brief is approved | the run waits (exit code 3) until you `--approve` it; a brief edited after its approval needs a new one |
| The rule is settled | the rule is recorded only as the negotiation settled it (`auto-reviewed` or `auto-closed`), or as a person approved it |
| Neither file changes during a run | if one does, the level file written in that run is moved to `logs/..._INVALID_...md` and does not count |
| Agent spend | `agent cap (tokens)` in the brief. `$0` (the default) = free: Claude plan only, refused on an API key; the plan's own usage limits and the wall clock bound it. Above `$0`, passed to `claude -p --max-budget-usd` |
| Wall clock | `wall clock` in the brief, per level run. At the cap the script stops the agent and every job it started, and writes `BLOCKED.md` |
| Paid compute | only on Lor: machines and jobs start through `compute/lor-guard.sh`, which checks the brief's money cap and the Lor balance and sets each run's time limit; `audit.sh` stops any left running when a level ends. Lor shows no approval card for these machines, so the cap and expiry are the limits; the agent's `lor` is a wrapper that refuses to start, extend or approve paid work, and commands naming the real `lor` are denied. Used for the [LLQR](papers/2605.04230/report.md) audit. Other paid targets: not allowed (money cap `$0`, `--compute local` or `ssh`) |
| Batch spend on Lor | `batch.sh --money-cap <usd>`, required when an L2/L3 paper of a batch may use Lor: the guard checks every new machine against the batch's total as well as the paper's brief, under a lock, and the batch starts no further Lor paper once it is used up. See [A batch of papers](#a-batch-of-papers) |
| Claude usage limit | when the plan's usage limit (or credits) runs out, the script stops the run cleanly: `BLOCKED.md` with the agent's message (when it resets), exit code 3, and the command to continue; the rerun needs no approval. A batch starts no further papers. See [When a run stops](#when-a-run-stops) |
| Where it runs | in Docker by default; the approvals file is mounted read-only, so nothing in the container can approve itself |

**More time for a run in progress.** If a level run looks likely to hit its wall clock, give it more from another
terminal, without stopping it:

```bash
./audit.sh 2604.01342 --extend 2     # 2 more hours for the run in progress; --status shows the new cap
```

At most 24 h each time. The script reads it from the approvals file, which the container sees read-only, so the
agent cannot extend its own run. It applies to the level run in progress only (the next run uses the brief's cap
again) and is recorded in `approvals/<id>.txt`, `status.md` and the report. Do not edit `brief.md` during a run:
that makes the run invalid.

**Progress and memory.** The agent appends one line per step to `papers/<id>/status.md`, and the script adds a
line when each step starts and ends; `--status` shows the last lines, the level runs in progress, the review round,
the negotiation and the data check. Before running jobs side by side, the agent measures one job's peak memory and
runs only as many at once as fit (by default one at a time); a job killed for memory (the container's `oom_kill`
counter) is retried once with half the workers. In Docker Desktop the container gets only the memory set in
Docker's settings, and `--status`'s machine line shows both that limit and the Mac's memory. [`docker-audit.sh`](docker-audit.sh)
records the host's clock for every container start and end in `logs/host_clock.txt`, since the container's clock
can drift.

### When a run stops

A run stops (exit code 3, `[waiting]`) when it needs you, and with an error when something failed. Every stop after
a level has started prints the command that continues it, which is the same command with `--reuse`; without
`--reuse`, the level would start fresh (see [Resume or start clean](#resume-with---reuse-or-start-from-a-clean-slate)).

- **A question.** The agent writes `papers/<id>/BLOCKED.md` (what it was doing, the question, the options) and
  stops; `--status` shows it. Answer in `brief.md` (or `L3_rule.md`), approve again and rerun with `--reuse`: the
  agent gets the question back and continues from the files already written. To retry without changes, delete
  `BLOCKED.md`.
- **The wall clock.** Raise `wall clock` in the brief, approve it and rerun with `--reuse`; finished results are
  kept.
- **A Claude usage limit** (or no credits left). The script recognises it, writes `BLOCKED.md` saying so with the
  agent's message (for example when the limit resets) and stops with exit code 3. Nothing needs changing: when the
  limit resets, run the command it prints (with `--reuse` once a level has started). The rerun sets `BLOCKED.md`
  aside by itself; no approval is needed.
- **A failure** (not signed in, spend cap): fix the cause and rerun with `--reuse`.
- **A rule negotiation that needs a person** (no agreement after L2, or the run's negotiation limits): read
  `points.md` and the judge's file, edit the rule, `--approve rule`, and rerun with `--reuse`.

**To run the unattended test again** later, run the same command: L3 starts fresh, with a new rule. Add `--reuse`
to build on the earlier work, with the same rule. The interactive route is unchanged and stays the default.

### Get notified

Set `PAPER_AUDIT_NOTIFY` to a shell command, and every run that ends, stops for you or fails runs it with a one-line
message in `$PAPER_AUDIT_MESSAGE` (also its first argument), such as `paper-audit 2605.04230 L3: done`,
`... waiting for you`, `... waiting: Claude usage limit` or `... failed`. The message names the paper, the level and
the state only, never results or paths. Nothing is sent unless it is set; `--status` and `--approve` send nothing.

```bash
# a macOS notification
export PAPER_AUDIT_NOTIFY='osascript -e "display notification \"$PAPER_AUDIT_MESSAGE\" with title \"paper-audit\""'
# a push to your phone with ntfy (pick a topic name nobody will guess)
export PAPER_AUDIT_NOTIFY='curl -s -d "$PAPER_AUDIT_MESSAGE" https://ntfy.sh/<your-topic>'
```

It runs on your machine, in the background, so a slow command does not hold the run; with Docker, `docker-audit.sh`
sends it when the container ends. A batch also sends one line at its end:
`paper-audit batch <name>: 3 done, 1 waiting for you, 0 failed`.

### Docker or not

> [!WARNING]
> **Outside Docker** you must add `--no-container`: the agent then runs commands nobody approves, with access to
> your user account's files, keys and credentials.

**Why `--no-container` exists.** In an unattended run nobody approves the agent's commands, so `audit.sh` runs
unattended L2/L3 only inside the container by default, where the agent and the authors' code see only that paper's
folder. `--no-container` is how you accept running them on your own machine instead. It changes where the run
happens and what it can reach, not how the audit works:

| | In Docker (default) | `--no-container` |
|---|---|---|
| Where the agent's commands run | the container | your machine, as your user |
| What they can reach | that paper's folder | anything your account can: home folder, SSH keys, cloud sign-ins, other repositories |
| Tools | what the image holds (uv, Claude Code, git) | what is installed on your machine, including `lor` and its sign-in |

Use it only for papers and code you are willing to let near your home folder. The wall-clock cap, the brief's "Not
allowed" list and the agent's instructions still apply; none of them is a sandbox.

**Unattended on Lor needs `--no-container`, and gets a `lor` wrapper.** The `lor` command and your `lor login` live
on your machine, not in the image, so `--compute lor --unattended` runs outside Docker (`audit.sh` refuses it
inside). That puts a signed-in `lor` within reach of an agent nobody watches, and Lor shows **no approval card** for
runs started from your own sign-in: a machine the agent created directly would start, and bill, at once. So in these
runs:
- the agent's `lor` is a wrapper, [`compute/lor-shim/lor`](compute/lor-shim/lor), first on its PATH. It passes
  reads and handling of the paper's instances and jobs (`clusters`, `usage`, `billing get`, `get`, `logs`,
  `instance get|list|ssh|cp|stop`, `exec`, `cp`, a job's `stop`) to the real `lor`, and refuses anything that
  starts, extends or approves paid work;
- machines and jobs start only through [`compute/lor-guard.sh`](compute/lor-guard.sh) (`create` for an instance,
  `job` for a job that ends on its own), which checks the brief's money cap (whole nodes x node price x hours, plus
  what the paper already spent) and the Lor balance, and sets each run's time limit (an instance's expiry, a job's
  maximum runtime);
- commands that name the real `lor` binary are denied (`--disallowedTools`), and `audit.sh` stops any machine left
  running when a level ends.

Tested with an agent: a direct create was refused, and commands naming the real binary were denied. It is not a wall
against an agent set on getting around it; the expiry time, Lor's idle-machine message and your credit are the
backstops ([`compute/lor.md`](compute/lor.md)). The authors' code itself runs on the Lor machine, not on yours.

**In Docker** you need an image with these files: build it from this
repository (`docker build -t paper-audit .`), or pull the published `v1.1` ([CHANGELOG.md](CHANGELOG.md) lists
what each version changed). Older tags predate parts of this:
`v0.6` says only "rerun" in a wall-clock `BLOCKED.md` (its stop message prints the right `--reuse` command); `v0.5` has `--redo` and `--accept-rule` instead of fresh starts and `--reuse` for both modes; `v0.4` also has no
negotiation of the rule and no `--extend` (with it, `--extend` is recorded but not applied, because the script
inside the image enforces the cap).

## Resume with --reuse, or start from a clean slate

A level that runs starts in one of two ways. Both modes use the same two:

```mermaid
flowchart TB
    C["./audit.sh ‹id›<br/>--level L3"] --> Q{"--reuse?"}
    Q -->|no| F["🆕 <b>fresh</b><br/>earlier files<br/>move to logs/<br/>L3: a new rule"]
    Q -->|yes| U["♻️ <b>reuse</b><br/>continues the<br/>earlier file<br/>keeps the rule<br/>reuses results<br/>that match"]
    classDef fresh fill:#0969da,stroke:#0550ae,color:#fff
    classDef reuse fill:#1a7f37,stroke:#116329,color:#fff
    class F fresh
    class U reuse
```

| Without `--reuse` | With `--reuse` |
|---|---|
| **fresh**: the level runs from its start, using only the earlier levels' files as inputs. Its earlier file, and the later levels built on it, go to `logs/`; for L3 that includes the rule, which is written again | **builds on the earlier work**: the script shows what was decided so far, and the agent continues the level from its earlier file, reusing results that match. For L3 the existing rule is kept |

You choose with the command, in either mode, each time you start a level. You can switch modes between runs: an
interactive run can build on unattended work, and the other way round.

- **When the level has earlier work** and you leave out `--reuse`, the script says so before anything runs, and an
  interactive agent repeats it in its first message: stop (Ctrl-C, or `/exit`) and run the same command with
  `--reuse` to build on it instead.
- **Every command you type follows its flag.** In a session, a pause for your input happens inside the session,
  which goes on when you answer. An unattended run that stops (a question in `BLOCKED.md`, the wall-clock cap, a
  failure such as a usage limit, a rule negotiation that needs a person) prints, in its stop message, the command
  that continues it: the same command with `--reuse`. Without `--reuse`, the level starts fresh and what the
  stopped run made moves to `logs/`, unused. You can also continue it interactively (`./audit.sh <id> --level L3
  --reuse`).
- **Restarts you did not type resume.** When [`docker-audit.sh`](docker-audit.sh) itself starts the container again, after recording
  the brief taken as drafted (`--accept-defaults`) or the rule the agents settled, the run resumes where it was
  (`logs/decision_<level>.txt` holds how the level started, until it finishes).

What happens to the earlier work:

- **What is set aside.** Files move to `logs/` with a `_prev_<time>` suffix, so the report never mixes a new level
  with an old one built on it. Running L2 again also sets aside the data check, and the whole of L3 if it was done
  (L3 then starts fresh, because its inputs changed). Earlier levels stay; they are the inputs. Nothing is deleted:
  `results/`, `work/` and `logs/` stay.
- **Fresh means fresh.** A fresh level does not use results made before its start, except those the earlier levels
  cite. If [`docker-audit.sh`](docker-audit.sh) restarts it (above), it uses what it made after its start. A later run with `--reuse`
  builds on all of it.
- **What the agent sees.** Before each L2/L3 run the script writes `papers/<id>/previous_work.md`: the earlier
  level runs with their modes, their environments, the set-aside files, and the result folders, each marked if it
  was made before the level's fresh start. [`levels/reuse.md`](levels/reuse.md) tells the agent what it may use in this run.
- **What counts as a match** (for `--reuse`). Each L2/L3 run records its environment in
  `logs/env_<time>_<level>.txt`: where it ran (the Docker image and its ID, or this machine), the authors' code
  version, and the compute target and GPU. Each result folder gets a `meta.json` with that environment, the
  package versions (Python, PyTorch, CUDA...), the settings, the seeds and the rule's sha256. A result is reused
  only if all of these match what the run needs; the mode it came from does not matter.
- **A mismatch means computing again.** A different image, package version, code commit, GPU or setting gives
  different numbers, so a result from it is not reused. The agent may still use it to plan (sizes, timings), or
  rerun one setting to confirm it reproduces exactly before relying on it. So moving from Docker to your own
  machine, or from CPU to a GPU, starts the computation over. Results without a `meta.json` (made before this
  feature) are treated the same way.
- **Earlier verdicts are leads, not evidence.** A run applies its own rule to the numbers, and with `--reuse` its
  level file opens with what it continued from and lists every result folder it reused.
- **The L3 rule follows the same choice.** A fresh L3 writes a new rule; with `--reuse` the existing one is the
  basis, whichever mode wrote it. In an interactive run you approve it, or edit it, in the session, and when the
  session ends the script asks whether to record that approval (`[y/N]`). In an unattended run the agents settle
  any change by negotiation, also over a rule a person approved; the report says so.
- **Keep the folder.** All of this lives in `papers/<id>/`. Results and logs are not all committed to git (large
  files and pickles are ignored), so to continue on another machine, copy the whole folder rather than cloning.

## Compute for L2 and L3

L0 and L1 run on your computer with no GPU. L2 and L3 run the paper's code, which often needs a GPU. You choose
where with `--compute` and, optionally, which GPU with `--gpu`:

| `--compute` | What it is | How the agent reaches it | You need |
|---|---|---|---|
| `local` (default) | this computer (NVIDIA GPU, Apple GPU or CPU) | directly | nothing extra |
| `ssh` | any machine you can SSH into: a lab server, a Slurm cluster, Lambda, Vast.ai, a cloud VM you started | `ssh`, `rsync` | the host in `~/.ssh/config`, passed with `--host` |
| `colab` | Google Colab, GPU (T4, L4, A100, H100) or TPU | no direct access: the agent builds a notebook and a bundle, you run them and return the results file | a Google account; a paid plan for the larger GPUs |
| `runpod` | RunPod GPU pods | `runpodctl`, then SSH | a RunPod account; `runpodctl` signed in, or a pod you start |
| `lor` / `mirendil` | Mirendil's Lor Compute | `lor compute` jobs or GPU instances | `lor` signed in (`lor login`); runs from your own sign-in start without an approval card |
| `aws` | Amazon EC2 (T4 g4dn, A10G g5, L4 g6, A100 p4d, H100 p5) | `aws` CLI, then SSH | `aws` signed in and GPU quota in the region |
| `azure` | Azure GPU VMs (NC T4, NC A100, NC/ND H100) | `az` CLI, then SSH | `az` signed in and GPU quota |
| `gcp` | Google Cloud GPU VMs (T4, L4, A100, H100) and TPU VMs | `gcloud`, then SSH | `gcloud` signed in, billing and quota |

How it works: the script checks the target and passes it to the agent, which follows
[`compute/common.md`](compute/common.md) and the target's runbook. The script itself creates nothing and spends
nothing. The rules that matter most:

- **Nothing paid starts without your OK.** Before creating or starting a machine, the agent shows the target, GPU
  and count, price per hour, estimated hours and total, and how it will stop. You can also start the machine
  yourself and use `--compute ssh`.
- **The fit is checked first.** The agent compares L1's needs (GPU memory, CUDA or TPU support, data size) with your
  choice. TPUs run only JAX, TensorFlow or PyTorch/XLA code; most papers' PyTorch code is CUDA-only. If the claim is
  about speed or a time budget, a GPU different from the paper's changes what the test shows, and the report says so.
- **Machines are stopped when the work is done**, the final cost is recorded, and the hardware (`nvidia-smi`, driver,
  package versions) is saved in `logs/`.
- **The same `work/run.sh` runs everywhere**, so a result from the cloud can be rerun locally or on another provider.

Another provider: add `compute/<name>.md` (start, connect, run, stop, GPU names) and pass `--compute <name>`.

### Accelerators: GPU, TPU, Apple GPU, CPU

`--gpu` says what to run on, in plain words. The agent maps it to the provider's own name and shows you the exact
machine and price before starting anything.

| Target | What you can ask for | Notes |
|---|---|---|
| `local` | nothing to choose: the machine's own NVIDIA GPU, Apple GPU (MPS) or CPU | `--gpu` is only a note here. The agent records what it found and uses the best device the code supports |
| `ssh` | whatever that machine has | `--gpu` is a note; on a Slurm cluster it becomes the `--gres` request |
| `colab` | T4 (free tier); L4, A100, H100 (paid plans); TPU (v5e or v2-8, whatever Colab offers) | you pick it yourself under *Runtime > Change runtime type*; the agent tells you which |
| `runpod` | RTX 4090, RTX A6000, L40S, A100 40/80GB, H100 80GB, ... | availability changes by region and hour |
| `lor` | the GPU types of your organization's clusters (`lor compute clusters`) | no TPUs |
| `aws` | T4, A10G, L4, L40S, A100, H100, H200 | needs GPU quota in the region |
| `azure` | T4, A100, H100 | needs GPU quota in the region |
| `gcp` | T4, L4, A100 40/80GB, H100; TPU VMs (for example v5e) | needs GPU or TPU quota in the zone |

- **More than one GPU:** write the count in `--gpu`, for example `--gpu "2x A100 80GB"` or `--gpu "8x H100"`.
  Without a count the agent proposes one from L1's needs.
- **No `--gpu`:** the agent reads L1's "For L2" section (GPU memory, framework, run time), proposes a GPU type, count,
  price and estimated total, and waits for your OK.
- **Apple GPU (MPS):** often several times faster than the CPU, but it runs no CUDA kernels and no float64 on the
  GPU, so numbers can differ slightly from a CUDA run. The agent checks one seed on both before relying on MPS, and
  the report names the device.
- **TPU:** only for code written for JAX, TensorFlow or PyTorch/XLA. Most papers' PyTorch code is CUDA-only and will
  not run on a TPU; the agent says so instead of porting it, unless you agree to a port (which then counts as our
  own code, not the authors').
- **Speed and time-budget claims:** these depend on the hardware. A test on a GPU other than the paper's still
  counts, but the report says which GPU each number comes from and how that affects the comparison.

### Running on Colab

Colab has no command line the agent can reach, so a Colab run is a hand-off between the agent and you:

1. Start it as usual: `./audit.sh 2604.01342 --level L2 --compute colab --gpu A100`. The agent agrees the plan with
   you, then builds two files in `papers/<id>/work/colab/`: `bundle.tar.gz` (our code, the needed parts of the
   authors' code, the environment lock and a checksum) and `run_colab.ipynb`.
2. Open https://colab.research.google.com, upload `run_colab.ipynb`, and set the runtime under
   *Runtime > Change runtime type* to the GPU or TPU the agent asked for.
3. Run the cells in order. They record the hardware, ask you to upload `bundle.tar.gz` (or read it from your Google
   Drive), check it, install the environment, run `work/run.sh`, and download `colab_results.tar.gz` at the end.
4. Put `colab_results.tar.gz` in `papers/<id>/` and tell the agent in the session. It unpacks it, checks the logs
   and writes the level file.

Colab disconnects idle sessions and ends long ones after some hours (sooner on the free tier). The agent splits long
work into runs that fit, with checkpoints, so a disconnect loses at most one part: rerun the notebook and it
resumes.

## Run in Docker

The recommended way to run an audit: containerized execution. The multi-arch image (linux/amd64, linux/arm64) holds
every tool at a pinned version, so you install only Docker and the environment is reproducible on any machine. The
authors' code runs inside the container with filesystem isolation: it sees only its paper's folder. It is not a
full sandbox (see "What it isolates" below). Inside, the image runs the unchanged [`audit.sh`](audit.sh), so the levels, rules, report and
`papers/<id>/` are the same as without Docker. Design and reasons: [`docs/docker-design.md`](docs/docker-design.md).

```bash
docker build -t paper-audit .                  # once, from this folder; or use the published image:
# docker pull ghcr.io/skhabiri/paper-audit:v1.1 && export PAPER_AUDIT_IMAGE=ghcr.io/skhabiri/paper-audit:v1.1
# your credential (the image has none): see "Load your credential safely" below
export CLAUDE_CODE_OAUTH_TOKEN=$(pbpaste | tr -d '[:space:]') && pbcopy </dev/null   # Claude plan token, from the clipboard
./docker-audit.sh 2604.01342                   # same arguments as ./audit.sh
./docker-audit.sh 2604.01342 --level L2        # L2/L3: the container sees only papers/2604.01342/
```

**What the image holds.** The image is the audit's engine: the script, the rules and the level instructions, with
pinned tools. Everything about a paper stays outside it.

| | What | Where it comes from |
|---|---|---|
| **In the image:** the engine | [`audit.sh`](audit.sh), [`CLAUDE.md`](CLAUDE.md) (the rules), [`levels/`](levels/) (the level instructions), [`template/`](template/), [`compute/`](compute/) (the runbooks), the entry script, `gpu-check` | copied at build time, fixed for each version |
| **In the image:** the tools, pinned | Node 22 base, Claude Code 2.1.346, uv 0.13.10, git, poppler (to read PDFs), rsync, an SSH client, `time`; a non-root user | the [`Dockerfile`](Dockerfile) |
| **Not in the image** | `papers/`, `docs/`, `approvals/`, `skills/`, [`docker-audit.sh`](docker-audit.sh), the git history, any credential; no Python and no CUDA toolkit | left out by `.dockerignore`, or never copied |
| **Passed in at run time** | mounted: `papers/`, or only the paper's own folder for L2/L3, plus a local PDF or `--code` folder, read-only; your credential, as an environment variable | [`docker-audit.sh`](docker-audit.sh) |
| **Fetched at run time, kept in volumes** | each paper's Python and packages (PyTorch brings its own CUDA runtime); Claude Code's settings and history | uv and Claude Code, in the `paper-audit-*` volumes |

So one image version always runs the same instructions with the same tools: a change to the instructions reaches
Docker users only in a new version (the [changelog](CHANGELOG.md) says what each one adds). And the image holds no
paper, result or credential, so publishing it shares none of yours.

- **The image.** Build it yourself from this folder, or pull the published one,
  [`ghcr.io/skhabiri/paper-audit`](https://github.com/users/skhabiri/packages/container/package/paper-audit)
  (tag `v1.1`, for linux/amd64 and linux/arm64). [`docker-audit.sh`](docker-audit.sh) uses `paper-audit` unless
  `PAPER_AUDIT_IMAGE` names another image.
- **What it isolates.** The container sees only `papers/` (L0, L1, `--report-only`) or only the paper's own folder
  (L2, L3, where the authors' code runs), plus a local PDF or `--code` folder you pass, read-only. It cannot see
  your home folder, SSH keys or other credentials. The network stays on, and your credential is inside the
  container, where the authors' code could read it: an API key with a spending limit is the safest choice.
- **Needs:** Docker, and your own credential: either your Claude subscription, through a long-lived token that
  `claude setup-token` prints (export it as `CLAUDE_CODE_OAUTH_TOKEN`; usage counts against your plan's limits), or
  an API key in `ANTHROPIC_API_KEY` (billed per token). If both are set, the subscription token is used. Each user
  passes their own; publishing the repo or the image shares none. Keep the token out of files and chat, and revoke
  it from your Claude account settings if it leaks.
- **Load your credential safely.** Typing `export CLAUDE_CODE_OAUTH_TOKEN=<token>` saves the token in your shell
  history. Instead:
  1. Run `claude setup-token` **in a terminal** (not through an AI assistant's command input, which may record its
     output), and copy the token it prints. It may be wrapped over two lines; copy both.
  2. In the terminal where you will run [`docker-audit.sh`](docker-audit.sh), load it from the clipboard and clear the clipboard. On a
     Mac: `export CLAUDE_CODE_OAUTH_TOKEN=$(pbpaste | tr -d '[:space:]') && pbcopy </dev/null`. On Linux or WSL:
     `read -rs CLAUDE_CODE_OAUTH_TOKEN && export CLAUDE_CODE_OAUTH_TOKEN`, then paste at the hidden prompt (the
     token must be on one line). For an API key, the same with `ANTHROPIC_API_KEY`.
  3. The variable lives only in that terminal tab: run [`docker-audit.sh`](docker-audit.sh) there, and close the tab (or
     `unset CLAUDE_CODE_OAUTH_TOKEN`) when you are done.
  4. Or, to start runs from any terminal tab, keep the token in a file only you can read:
     `mkdir -p ~/.config/paper-audit && pbpaste > ~/.config/paper-audit/token && chmod 600 ~/.config/paper-audit/token && pbcopy </dev/null`.
     [`docker-audit.sh`](docker-audit.sh) reads it when neither variable is set (another path: `--token-file <path>` or
     `PAPER_AUDIT_TOKEN_FILE`), and refuses a file other users can read. Delete the file to stop using it.
  Never run `claude setup-token` through a chat window's command input (such as a `!` prompt): the token is then
  shown in the chat. If that happens, revoke it in your Claude account settings and make a new one.
- **What stays on your disk:** everything under `papers/`, as without Docker. Claude Code's settings and session
  history, the uv download cache and each paper's Python environment are kept in Docker volumes
  (`paper-audit-claude`, `paper-audit-uv-cache`, `paper-audit-venvs`), so a later run reuses them.
- **Clean up.** Remove the volumes with
  `docker volume rm paper-audit-claude paper-audit-uv-cache paper-audit-venvs` (this also forgets the
  container's Claude settings), and the image with `docker image rm paper-audit` or
  `docker image rm ghcr.io/skhabiri/paper-audit:v1.1`. One paper's environment alone:
  `docker run --rm -v paper-audit-venvs:/v --entrypoint rm paper-audit -rf /v/<id>`.
- **Update.** If you pulled the image, pull the newer tag and point `PAPER_AUDIT_IMAGE` at it; tags are listed on the
  package page. If you built it, run `git pull` and then `docker build -t paper-audit .` again: the image holds a
  copy of [`audit.sh`](audit.sh) and the prompts, so it does not change when the repository does.
- **Run other commands in the image.** The entry point runs [`audit.sh`](audit.sh), unless the first argument is a program:
  `docker run --rm -it paper-audit bash` opens a shell in the image (no folders mounted), and
  `docker run --rm paper-audit gpu-check` runs the GPU check.
- **Limits of this first version:**
  - CPU only. On a Mac, Docker cannot use the Apple GPU, so for MPS [run `./audit.sh` directly](#run-auditsh-directly-without-docker).
    NVIDIA GPU support is the next step.
  - `--compute local` and `colab` only. For `ssh`, `runpod` and the other cloud targets, run `./audit.sh` directly.
  - The first interactive session may ask once whether to use the credential and whether to trust the folder;
    the answers are kept in the `paper-audit-claude` volume.
- **Tested so far:** see [What has been tested](#what-has-been-tested). One finding from the Docker L2 test: Docker's
  64 MB `/dev/shm` is too small for PyTorch data loaders, so [`docker-audit.sh`](docker-audit.sh) passes
  `--shm-size=2g`.
- **Check a GPU.** `gpu-check` in the image prints the GPU and whether PyTorch can use it, e.g.
  `docker run --rm --gpus all ghcr.io/skhabiri/paper-audit:v1.1 gpu-check` on a Linux machine with an NVIDIA GPU,
  or `gpu-check --wait` as a cloud pod's start command (it then stays up so you can read the logs; remove the pod
  after). [`docker-audit.sh`](docker-audit.sh) does not pass `--gpus` yet.

## Run audit.sh directly, without Docker

The lower-level route: the same audit without a container, with [`./audit.sh`](audit.sh) in place of
`./docker-audit.sh` (same arguments). Use it for what Docker does not do yet: an Apple GPU, cloud GPU targets
(`runpod`, `lor`, `aws`, `azure`, `gcp`) and `ssh` servers, or to work on the scripts themselves. You then
install the tools yourself:

- **Platform:** macOS is tested, and Linux inside the Docker image, where [`audit.sh`](audit.sh) runs on every Docker
  audit. Linux outside Docker should work as is (plain bash with standard tools) but has not been run there. On
  Windows, use [WSL](https://learn.microsoft.com/windows/wsl/) (not tested yet, nor Git Bash). See
  [What has been tested](#what-has-been-tested). On a Mac, `--compute local` has no CUDA
  (CPU or Apple GPU only), so papers that need an NVIDIA GPU need another target for L2/L3.
- [Claude Code](https://claude.com/claude-code) installed (`claude` on your PATH) and signed in (run `claude` once)
- `git` and `curl`
- For L2/L3 only: [`uv`](https://docs.astral.sh/uv/) for Python environments, and the hardware the paper needs: your own machine, or a cloud account and its command line tool (see [Compute for L2 and L3](#compute-for-l2-and-l3))

**Python environments.** [`audit.sh`](audit.sh) uses no Python, and L0/L1 need none. For L2/L3 the agent builds one uv project
per paper in `papers/<id>/work/`, with the Python and package versions L1 found (uv downloads that Python, so you
do not need it installed), and runs everything with `uv run`, never with your system Python. Where the authors pin
no versions, the agent picks them and lists them as deviations. The project's `uv.lock` is committed, so
`uv sync --frozen` rebuilds the same environment on another machine (cloud and Colab runs ship it in their bundle).
Each paper has its own `work/.venv/` (not committed), so papers with conflicting versions do not clash.

This isolates Python packages only. It is not a sandbox: the authors' code runs as your user, with access to your
files and the network. What protects you is that L1 reads the code before anything runs, nothing runs without your
approval, and the authors' code is never edited; for stronger separation, use [Docker](#run-in-docker) or run
L2/L3 on a cloud machine. System
parts (GPU driver, CUDA, compilers for C++/CUDA extensions) and non-pip tools (conda-only packages, R, Julia) are not
managed by uv: the agent records them, and proposes another setup in its plan if the paper needs one.

## Set up with an AI assistant

`skills/paper-audit/SKILL.md` is a skill for an AI assistant. It does the setup for you and then asks what you want:

- clones this repository (or updates your clone without touching your audits);
- checks Claude Code, Docker, the image and the credential file, without ever reading the credential;
- asks which paper, how deep, interactive or unattended (and then whether you review the brief yourself), fresh
  or `--reuse` for a paper already audited, and which compute;
- shows the exact commands and runs the ones you say go for.

It starts no level on its own and never approves for you. Interactive and unattended L2/L3 runs are commands it
gives you to run in your own terminal.

To install it in Claude Code:

```bash
mkdir -p ~/.claude/skills/paper-audit && curl -fsSL https://raw.githubusercontent.com/skhabiri/paper-audit/main/skills/paper-audit/SKILL.md -o ~/.claude/skills/paper-audit/SKILL.md
```

Then ask Claude to "audit arXiv 2604.01342" (or any paper). The file is plain instructions in the `SKILL.md`
format, so an assistant that reads skills from another folder can use the same file there; one that does not can
be given its text as instructions. Whichever assistant runs the skill, the audit itself runs on Claude Code:
[`audit.sh`](audit.sh) calls `claude`.

## Audit a new paper, step by step

The whole path for a paper you have not audited before. It works with whatever agent and hardware you have; each
step says what to choose and links to the details.

1. **Set up once.**
   - `git clone https://github.com/skhabiri/paper-audit.git && cd paper-audit`, then follow
     [Run in Docker](#run-in-docker) (pull the image, load your credential). Use `./docker-audit.sh` in place of
     `./audit.sh` in every command below.
   - **Or without Docker,** for an Apple GPU, cloud GPUs or `ssh` servers: install the tools in
     [Run audit.sh directly](#run-auditsh-directly-without-docker) and use `./audit.sh` as written.
   - **The agent.** [`audit.sh`](audit.sh) calls Claude Code (`claude`), the supported agent. Run `claude`
     once to sign in. Any model it offers works: add `--model <name>` to every command below (for example
     `--model sonnet` for a cheaper L0/L1 pass); without it, your Claude Code default is used.
   - Other agents are not supported; see [Which agent and model](#which-agent-and-model).
2. **Read and audit the code (L0 + L1).** Point to the paper in one of three ways:
   ```bash
   ./audit.sh 2604.01342                             # an arXiv ID
   ./audit.sh https://arxiv.org/abs/2604.01342       # an arXiv link (abs/ or pdf/)
   ./audit.sh ~/Downloads/my_paper.pdf               # a PDF on your disk
   ```
   - **arXiv ID or link:** the script downloads the PDF and, when arXiv has it, the LaTeX source, which the agent
     quotes from. A version suffix (`v2`) is dropped and arXiv's current version is fetched; to audit one specific
     version, download that PDF and pass its path.
   - **Other links do not work** (OpenReview, a journal or conference page): download the PDF in a browser and pass
     its path.
   - **A local PDF:** it must be one PDF file, not a folder. The audit folder is named after the file
     (`papers/my_paper/`), so give it a meaningful name first. There is no LaTeX source and no arXiv ID to search
     with, so add `--code` if you know where the code is.
   - The code is not linked from the paper (for example, it is only in an OpenReview supplementary)? Download it
     yourself and add `--code <folder or git URL>`.
   - You care about a claim in an appendix, or a specific table? Add `--claim "<text or Table 3>"`. Repeat for
     several.
   - This needs no GPU and asks no questions. It runs on any computer, usually in under an hour, and ends by writing
     `papers/<id>/report.md`. If it stops, the `[error]` line says why; see
     [When something goes wrong](#when-something-goes-wrong).
3. **Read the report, then decide whether to go on.** Every claim is "not tested" at this point, and the concerns are
   leads to check against the cited page or `file:line`. Stopping here is a complete audit at L1. To go deeper, read
   the "For L2" section at the end of `L1_code.md` (what the authors' runs need: GPU type and memory, data, hours)
   and compare it with what you have in step 4.
4. **Reproduce (L2) on the hardware you have.** Pick the row that matches you
   ([Compute for L2 and L3](#compute-for-l2-and-l3) has every target):

   | What you have | Add to the command |
   |---|---|
   | only this computer (CPU or Apple GPU, no NVIDIA GPU) | nothing: `local` is the default (in Docker: CPU only) |
   | an NVIDIA GPU in this computer | nothing, or `--gpu "<its name>"` as a note |
   | a lab server, cluster or VM you can SSH into | `--compute ssh --host <name in ~/.ssh/config>` |
   | a Google account (Colab; free T4, paid larger GPUs) | `--compute colab --gpu <T4, A100, ...>` |
   | credit or an account with RunPod, AWS, Azure, GCP or Lor | `--compute runpod` (or `aws`, `azure`, `gcp`, `lor`) |

   ```bash
   ./audit.sh <id> --level L2 [what the table says]
   ```
   - `--gpu` is optional everywhere. Give the GPU you have or want in plain words (`T4`, `RTX 4090`,
     `"2x A100 80GB"`); without it, the agent proposes one from L1's needs and waits for your OK.
   - **The paper needs more than you have?** The agent says so in its plan, before running anything. Your choices:
     a smaller part of the paper (one claim, fewer seeds, a smaller model or dataset), another target from the table,
     or stopping at L1. A result on other hardware still counts, but the report names the hardware, and a claim
     about speed or a time budget may not carry over.
   - This opens an interactive session. Answer yes to the folder trust question, then read the agent's plan
     (which results, which hardware, how long, what it costs) and approve it, or narrow it in your reply.
   - **Machines the agent cannot start itself** (a cloud pod you start in a console, Colab): start it when the agent
     asks, and paste back what it asks for, usually the SSH command and the price per hour. Each target's runbook in
     [`compute/`](compute/) says what to paste (for example [`compute/runpod.md`](compute/runpod.md)); for Colab,
     follow [Running on Colab](#running-on-colab).
   - When the agent says `L2_reproduce.md` is written, type `/exit`. The script then rebuilds `report.md`
     (one more short agent run). `/exit` does not close a session while a background job is still running (the
     footer shows "1 shell" or similar, and you land on a screen saying "session still running"): ask the agent to
     stop its background jobs and type `/exit` again, or press Ctrl-X on that screen to stop the session. If you close the session another way (for example Ctrl-C twice), there is no
     rebuild; run `./audit.sh <id> --report-only` later.
5. **Test (L3).** `./audit.sh <id> --level L3` (the target from L2 is reused, from `compute.txt`; add `--compute`
   to change it).
   - In your first message, say how far to go and how much you can spend, for example: "C1 only, one test, at most
     1 hour on this machine". Without this, the agent plans a test for every claim.
   - The agent writes the pass/fail rule in `L3_rule.md` and waits. **Approve it yourself, in that session**: it
     does not accept an approval passed on from somewhere else. After that, changes to the rule are dated
     amendments. When the session ends, the script asks whether to record your approval (`[y/N]`), so a later run
     with `--reuse` starts from the same rule.
   - It runs the test, applies the rule exactly as written, and gives each claim **holds**, **does not hold** or
     **inconclusive**. Type `/exit` when `L3_test.md` is written, as in step 4.
6. **Check the result.** Compare the verdict table in `report.md` with `L2_reproduce.md` and `L3_test.md`: every
   number should come from a file in `results/`. If you used a paid machine, check in the provider's console that it
   is removed (not only stopped) and what it cost. Every rebuild (`/exit` after L2/L3, or `--report-only`) replaces
   `report.md`; the old one is kept only if the rebuild fails. Commit or copy a report you have checked or edited
   before running anything that rebuilds it.

   If something fails, see [During a level run](#during-a-level-run).
7. **Before you share or commit.** `paper/`, `code/`, `logs/`, downloaded data and environments are not committed
   ([Where the results go](#where-the-results-go)). Still check the rest:
   - search the files for your home folder path, user name and email (`grep -rn "/Users/\|/home/" papers/<id>`);
   - commit under the identity you want to publish, and look at the size of `results/` before you push;
   - read the report's "About this report" note before quoting a concern, and contact the authors before citing one
     publicly.

## How it works: orchestration script, agents, instructions

The work is split three ways, each part doing what it is good at: a deterministic shell script orchestrates the
run, LLM agents make the judgment calls, and plain-text instructions define each level's task and output format.

```mermaid
flowchart TB
    you(["👤 <b>You</b>"]) -->|"./audit.sh ‹paper›<br/>--level L3"| S
    S["⚙️ <b>audit.sh</b><br/><i>the mechanics</i><br/>gets the paper<br/>makes folders<br/>picks the levels<br/>checks each file"]
    S -->|"one level<br/>at a time"| A{{"🤖 <b>Agent</b><br/>Claude Code<br/><i>the judgment</i>"}}
    I["📝 <b>Instructions</b><br/><i>plain Markdown</i><br/>levels/*.md<br/>CLAUDE.md<br/>checklist.md<br/>report template"] -.->|"read by"| A
    A <-->|"reads, runs"| PC[("📄 paper<br/>💻 code<br/>🖥 compute")]
    A -->|writes| F["📁 <b>papers/‹id›/</b><br/>L0_read.md<br/>L1_code.md<br/>L2_reproduce.md<br/>L3_test.md"]
    F -->|"summarized into"| R[["📋 <b>report.md</b>"]]
    classDef you fill:#bf8700,stroke:#9a6700,color:#fff
    classDef script fill:#0969da,stroke:#0550ae,color:#fff
    classDef agent fill:#D97757,stroke:#b35d3f,color:#fff
    classDef text fill:#1a7f37,stroke:#116329,color:#fff
    classDef out fill:#8250df,stroke:#6639ba,color:#fff
    classDef ext fill:#6e7781,stroke:#57606a,color:#fff
    class you you
    class S script
    class A agent
    class I text
    class F,R out
    class PC ext
```

| Part | What it does | What it never does |
|---|---|---|
| **The script** ([`audit.sh`](audit.sh)) | The mechanical, repeatable steps: downloads the paper, creates `papers/<id>/`, copies or clones the code, decides which levels to run and skips those already done, limits what the agent may do in unattended levels, saves the agent's full log, checks that each level wrote its file, and stops with a clear message if anything fails. | Judge the paper. It has no knowledge of any paper. |
| **The agent** (Claude Code) | The judgment: reads the paper, picks the claims, finds the code online, maps paper settings to `file:line`, decides which warning signs are real, plans and runs experiments (L2/L3, with your approval), writes the level files and the report. | Decide the report's layout, change the rules, or edit the authors' code. |
| **The instructions** (plain text) | Tell the agent what each level must do and the exact shape of its file (`levels/`), the warning signs ([`levels/checklist.md`](levels/checklist.md)), the standing rules ([`CLAUDE.md`](CLAUDE.md)) and the report layout ([`template/report.md`](template/report.md)). | Nothing on their own: they are read by the agent. |

Each level reads the files of the levels before it, so the work builds up: L1 checks L0's claims in the code, L2
uses L1's notes on the environment, L3 tests what L1 flagged, and the report only summarizes the level files.
Because each level is a file, you can read, correct or delete one and rerun from there.

### Which agent and model

- **Claude Code is the supported agent,** and every audit so far ran on it (see
  [What has been tested](#what-has-been-tested)). [`audit.sh`](audit.sh) calls the `claude` command. Claude Code also
  reads [`CLAUDE.md`](CLAUDE.md) automatically, which is how the standing rules reach the agent.
- **Any model Claude Code offers** can be used with `--model` (for example `--model sonnet` for a cheaper L0/L1
  pass). Without it, your Claude Code default is used.
- **Other agents are not supported.** The instructions are plain Markdown and do not depend on Claude, so another
  coding agent that can read files, search the web, run shell commands and write files could in principle run them
  (the calls are in the functions `unattended` and `interactive` in [`audit.sh`](audit.sh)), but none has been tried.
- **A plain chat model without tools will not work.** The levels need to open files, clone repositories and run
  code.

## Where the results go

```
papers/<id>/
  paper/            the paper (PDF, LaTeX source when arXiv has it, SOURCE.txt: where and when it was fetched)
  code/             the authors' code at a pinned commit (never edited)
  focus.md          the claims you asked for with --claim
  compute.txt       the --compute, --gpu and --host saved for L2/L3
  L0_read.md        claims, comparisons, warning signs
  L1_code.md        paper vs code, flags confirmed or cleared, what L2 needs
  L2_reproduce.md   the authors' numbers vs ours
  L3_test.md        the rules, the results, the verdicts
  work/             our own code for L2/L3 (environment, wrappers, run.sh)
  results/          numbers and figures from our runs, each folder with a meta.json (its environment and settings)
  logs/             the agent's full log for every level, and every experiment run
                    (also levels.log: each L2/L3 run and its mode; env_<time>_<level>.txt: its environment)
  previous_work.md  written before each L2/L3 run: earlier work the agent may reuse (not committed)
  report.md         the final report
```

`paper/`, `code/` and `logs/` are not committed to git (see `.gitignore`): the first two are other people's work
and can be downloaded again, and the logs are full agent transcripts that contain local file paths. Everything
else is.

## The report

Every report has the same seven sections, from [`template/report.md`](template/report.md):

1. **Summary:** one row per claim: verdict, concerns, level reached, and two or three plain sentences
2. **Claims:** each claim quoted, what it is compared against, concerns, evidence, verdict and strength, where it holds
3. **Paper vs code:** the differences that matter
4. **Reproduction:** the authors' numbers vs ours
5. **Not tested:** what was left out and why
6. **How to rerun:** the commands
7. **Provenance:** paper and code versions, where the logs are

| Verdict | Meaning |
|---|---|
| 🟢 **holds** | an L3 test ran and the claim passed the rule written before it |
| 🔴 **does not hold** | an L3 test ran and the claim failed that rule |
| 🟡 **inconclusive** | an L3 test ran, but the result met neither answer's conditions (too many ties, too little data), or a check of the test itself failed |
| ⚪ **not tested** | no L3 test: the concerns are warning signs to check, not findings |

A claim is only marked **holds** or **does not hold** after an L3 test. Before that it is **not tested**, and
anything suspicious is listed as a concern. See [`papers/2604.01342/report.md`](papers/2604.01342/report.md)
for an L1 example, and [`papers/2604.17560/report.md`](papers/2604.17560/report.md) for one that reaches L3, with a
"holds" verdict.

## What the agent looks for

The warning signs are in [`levels/checklist.md`](levels/checklist.md). Examples from the test papers:

| Warning sign | Example |
|---|---|
| weak baseline | Hawkes: the sequential baseline is an uncompiled Python loop, so the "64-core CPU" does nothing for it |
| unequal tuning | HRF-Res: the method searches connectivity and input density; the LIF baseline has them fixed |
| paper/code mismatch | bilevel: the paper says 500 validation images, the code uses 100 |
| numerics | Hawkes: a float32 gradient computed from absolute times loses precision as sequences grow |
| unstated cost | DC: each method update takes 50-150 inner gradient steps, compared per epoch against one SGD step |
| weak statistics | bilevel: single seeds, and margins inside the confidence intervals |
| code elsewhere | DC: no link in the paper; the code is only in the OpenReview supplementary |
| code version | Hawkes: the current code has a later "gamma grad fix", so testing it alone misses the flaw behind the paper's numbers |

## The rules the agent follows

From [`CLAUDE.md`](CLAUDE.md), in short: quote the paper and cite the code by `file:line`; reproduce the authors'
number before testing anything; write the pass/fail rule before running; never edit the authors' code; log every
run, including failures; report the settings where the claim holds too; every number comes from a file.

## Design decisions

The goal is an audit you can trust as far as it goes, and whose limits are clear. Each design choice serves that:

- **Levels, cheapest first.** Reading costs minutes, a code audit under an hour, reproducing and testing hours of
  compute. You stop as soon as you have learned enough, and every deeper level builds on the files of the ones before.
- **Script for the mechanics, agent for the judgment.** Fetching, folders, keeping finished levels as inputs and checking
  that each file was written are the same for every paper, so a script does them, the same way each time. The model
  only does what needs judgment: reading, mapping paper to code, planning and interpreting runs.
- **One file per level.** Every step leaves something a person can read, correct or delete. The report summarizes
  only those files, so each statement in it can be traced back to a level file and from there to the paper, the
  code or a log.
- **Instructions in plain text.** The levels, the checklist, the rules and the report layout are Markdown files.
  You change how the audit behaves by editing text, and the approach is not tied to one agent or vendor.
- **"Not tested" until tested.** A warning sign in the text or code is a lead, not a finding. Only an L3 test
  gives a verdict, so an AI's suspicion is never presented as proof that a paper is wrong.
- **Reproduce before testing.** If the authors' own numbers do not come back, a failed test could be the setup's
  fault rather than the claim's. L2 separates the two before L3 starts.
- **Rule before run.** The pass/fail rule is written and approved before any test runs, and later changes are dated
  amendments. This stops the test being adjusted until it gives the answer someone wanted. Interactively you approve
  the rule; unattended, a separate agent reviews it and the report says no person read it.
- **You approve what costs money or runs code.** The agent proposes plans, hardware and spending; you decide. It
  never edits the authors' code, so a result is about their method, not our changes.
- **A fixed report format.** Every report has the same sections and the same four verdict words, so audits of
  different papers can be read quickly and compared. Settings where a claim holds are reported too, not only those
  where it fails.

The rules behind these choices are in [`CLAUDE.md`](CLAUDE.md), summarized in
[The rules the agent follows](#the-rules-the-agent-follows).

## What has been tested

Everything below ran with real papers and a real agent (Claude Code), not only with stand-ins. The audits are in
[`papers/`](papers/README.md); the version history is in [`CHANGELOG.md`](CHANGELOG.md).

| Part | Status | Evidence |
|---|---|---|
| **The agent: Claude Code, interactive L0–L3** | ✅ tested | five audits. Three reached L3 with experiments: [Hawkes](papers/2604.01342/report.md) (Colab T4 and CPU), [DC](papers/2604.17560/report.md) (CPU), [bilevel](papers/2605.09209/report.md) (RunPod H100); two stopped at L1 ([ASTRA](papers/2609.33993/report.md), [HRF-Res](papers/2610.37906/report.md)) |
| **Unattended L2/L3** | ✅ tested, once at full scale | [LLQR](papers/2605.04230/report.md) at the paper's scale on 8x H100 (Lor, $34.80); the [GPASV](papers/2605.15018/report.md) audit (L2–L3, in Docker); two DC reruns; end-to-end tests of the `v0.6` and `v0.7` images (the brief, the rule settled by agents, the Docker restart that resumes, a fresh start, a wall-clock stop continued with `--reuse`) |
| **Unattended vs interactive, same paper and scale** | 🟡 tested once, same verdict | [Hawkes](docs/examples/unattended-hawkes-codever-2604.01342/) (CPU, an image built from `f14033e`, the code-version step now in `v0.8`): 1 human touch, about 1.5 h; exactness **does not hold** on the paper-era code (`8b34e6a`), as in the interactive audit, pointing to the same cause (absolute times in the γ gradient) without pinning it on one side. The fix was made from this paper, so this shows it works as written, not that it carries over to other papers. Part of the evidence differed: the α gradient also failed, and so did the current code. Most likely cause: the agent's own generated data, fitted parameters and larger N, with many large relative errors on small gradient entries (*inferred*, not tested) |
| **Docker** (macOS, Apple Silicon) | ✅ tested | L0–L3 and the report in the container, interactive (L2) and unattended; `gpu-check` on an NVIDIA GPU (RunPod) |
| **Compute targets** | ✅ `local`, `colab`, `runpod`, `lor` | each ran an audit end to end (see the table above) |
| **Platforms** | ✅ macOS; Linux in Docker | `audit.sh` runs on Linux inside the image; L2/L3 also ran on Linux machines (RunPod, Colab) |

Not tested yet:

| Part | Status | What is missing |
|---|---|---|
| Compute targets `ssh`, `aws`, `azure`, `gcp` | 🟡 instructions written, not run yet | an audit run on each |
| An audit on a GPU **inside Docker** | 🟡 | the image found and used a GPU (`gpu-check`), but no audit ran there |
| Linux outside Docker; Windows (WSL, Git Bash) | 🟡 | a run of `audit.sh` directly on those systems |
| **Agents other than Claude Code** | ⛔ not supported | see [Which agent and model](#which-agent-and-model) |

---

## Examples

Each one is a single command, run from the `paper-audit` folder. Finished audits to look at are in
[`papers/`](papers/README.md). They were run mostly at reduced scale to show the route, not as exhaustive audits;
each report states its scale.

### Read a paper and audit its code

```bash
./docker-audit.sh 2604.01342                           # an arXiv ID
./docker-audit.sh https://arxiv.org/abs/2604.01342     # or its link
./docker-audit.sh ~/Downloads/my_paper.pdf             # or a PDF on your disk
```

### Point it at the code, or at a claim

```bash
./docker-audit.sh 2604.17560 --code ~/Downloads/dc_supplementary
./docker-audit.sh 2605.09209 --claim "MNIST hyper-cleaning, 60 s budget"
./docker-audit.sh 2610.37906 --model sonnet            # a cheaper model
```

### A batch of papers

[`batch.sh`](batch.sh) audits a list of papers: it runs `audit.sh` once per paper, `--jobs` at a time, so a paper
that fails or stops for you does not stop the others. A real sample, four papers at three levels, is in
[`batches/mixed-levels/`](batches/mixed-levels/summary.md) and shown below.

**1. Write the list.** One paper per line: an arXiv ID, an arXiv link or a PDF path, then that paper's own
`audit.sh` options, quoted as in a shell. Blank lines and lines starting with `#` are skipped (a `#` later in a
line is not a comment).

The sample's list, [`batches/mixed-levels/papers.txt`](batches/mixed-levels/papers.txt):

```text
# Triage (L1, the batch default). Both were triaged in an earlier batch, so they are skipped.
2110.01950
2502.01226
# A new paper, read only: L0.
2502.03503 --level L0
# Tested at L3: audited earlier, unattended on Lor GPUs, so it is skipped.
2605.04230 --level L3
```

Other options go on a paper's line the same way, e.g. `papers/pdfs/my-paper.pdf --code https://github.com/someone/repo`
or `2605.04230 --level L3 --claim "Table 1: ResNet-18 on CIFAR-100"`.

**Choosing the level per paper.** A `--level` on a paper's line is that paper's level. A paper without one gets the
level given on the command line (`./batch.sh papers.txt --level L0`), or L1 if none is given. Levels run in order
up to the one asked for, so `--level L3` on a new paper runs L0, L1, L2 and L3.

**2. Triage.** Run the list at L0/L1 (free of compute: the agent reads the paper and the code):

```bash
./batch.sh papers.txt --jobs 2
```

The sample ran with:

```bash
./batch.sh batches/mixed-levels/papers.txt --name mixed-levels --unattended --no-container --jobs 2
```

```text
[batch] mixed-levels: 4 paper(s) (1 at L0, 2 at L1, 1 at L3), 2 at a time, with ./audit.sh. Summary: batches/mixed-levels/summary.md
[batch] 2110.01950: L1_code.md exists, skipped
[batch] 2502.01226: L1_code.md exists, skipped
[batch] 2502.03503: started at L0 (log: batches/mixed-levels/logs/2502.03503.log)
[batch] 2605.04230: L3_test.md exists, skipped
[batch] 2502.03503: done
[batch] ranking the claims of 3 paper(s): batches/mixed-levels/ranking.md
[batch] done. Summary: batches/mixed-levels/summary.md
```

(`--unattended --no-container` are there only because a line asks for L3; that paper was done, so nothing ran
unattended. Only the L0 paper ran: $2.03 of agent use, plus $1.28 for the ranking.) Its
[`summary.md`](batches/mixed-levels/summary.md):

| Paper | Asked | Reached | Outcome / next step | Verdicts |
|---|---|---|---|---|
| 2110.01950 spiked-covariance classification | L1 | L1 | already done (--redo to run again) | 5 not tested |
| 2502.01226 prior selection in GP bandits | L1 | L1 | already done (--redo to run again) | 5 not tested |
| 2502.03503 transformers and in-context learning | L0 | L0 | done | 5 not tested |
| 2605.04230 LLQR | L3 | L3 | already done (--redo to run again) | 1 holds, 4 not tested |

Its [`ranking.md`](batches/mixed-levels/ranking.md) ranks the 15 claims of the three papers run to L0/L1; first is
2502.01226's C4 (regret does not grow with the number of candidate priors), testable at a smaller scale.

In general it writes, in `batches/<name>/` (the name is the list file's, or `--name`):
- `summary.md`: one row per paper, with the level asked for and reached, what to do next (done, review the brief,
  blocked, failed), the verdicts from its report, and the agent's cost;
- `ranking.md`: one agent reads the L0 and L1 of the papers run to L0/L1 and ranks every claim by whether it can be
  tested, the value of testing it, and the cost (a claim likely to hold is as worth testing as one that may fail),
  with the claims that cannot be tested listed apart.

**3. Test the ones you pick.** Add `--level L3` (or `L2`) to those papers' lines and run the same list again. Papers
already done at their level are skipped (`--redo` runs them again), so only the picks run:

```bash
./batch.sh papers.txt --unattended --docker --jobs 2
```

L2 and L3 in a batch run unattended, so they need `--unattended` and where to run: `--docker` (each paper in the
container through `docker-audit.sh`, recommended; see [Docker or not](#docker-or-not)) or `--no-container` (your
machine). Each paper still needs its brief approved: its first run drafts `brief.md` and stops; the summary says
`review papers/<id>/brief.md, then ./audit.sh <id> --approve brief`. Approve them, then run the list again. With
`--accept-defaults`, briefs are approved as drafted.

**Lor GPUs in a batch.** Each paper's brief caps its own Lor spending. When any L2/L3 paper of the batch may use Lor
(`--compute lor`, for the batch or on its line), the batch also needs `--money-cap <usd>`: the most all its papers
together may spend. [`compute/lor-guard.sh`](compute/lor-guard.sh) checks every new machine against both caps,
under a lock, so two papers running at once cannot both pass; the batch starts no further Lor paper once the total
is used up, and the summary shows what was spent.

**If the Claude usage limit is reached,** the paper that hit it stops (see [When a run stops](#when-a-run-stops))
and the batch starts no further papers, since they would stop the same way. Run the batch again after the limit
resets: finished papers are skipped and the stopped ones continue.

**4. Check progress** at any time, from what is on disk: `./batch.sh papers.txt --status`. With
`PAPER_AUDIT_NOTIFY` set ([Get notified](#get-notified)), each paper and the batch send a message when they end.

| `batch.sh` option | Meaning | Default |
|---|---|---|
| `--level` | the level for papers whose line gives none | `L1` |
| `--jobs <n>` | papers run at the same time | `1` |
| `--name <name>` | the folder under `batches/` | the list file's name |
| `--redo` | run papers already done at their level again | off |
| `--no-rank` | skip `ranking.md` | off |
| `--docker` | run each paper with `docker-audit.sh` (the container) | off |
| `--money-cap <usd>` | the most the whole batch may spend on Lor GPUs; required when an L2/L3 paper may use Lor | none |
| `--status` | rewrite and print `summary.md`; run nothing | off |
| `--model`, `--compute`, `--gpu`, `--host`, `--unattended`, `--no-container`, `--accept-defaults`, `--reuse`, `--review-model` | passed to every paper's `audit.sh` | |

`--code` and `--claim` are per paper: put them on its line. The batch exits 1 if any paper failed.

### Hands-off: from the paper to a tested report

```bash
./docker-audit.sh 2604.01342 --level L3 --unattended --accept-defaults
```

Or read the brief first:

```bash
./docker-audit.sh 2604.01342 --level L3 --unattended   # writes brief.md, then stops
./docker-audit.sh 2604.01342 --approve brief           # once you have read it
./docker-audit.sh 2604.01342 --level L3 --unattended   # runs to the report
```

Check on it, or give it more time:

```bash
./docker-audit.sh 2604.01342 --status
./docker-audit.sh 2604.01342 --extend 2
```

### Steer it yourself

```bash
./docker-audit.sh 2604.17560 --level L2                # you approve the plan
./docker-audit.sh 2604.17560 --level L3                # you approve the pass/fail rule
```

### Pick up where you left off, or start clean

```bash
./docker-audit.sh 2604.01342 --level L3 --unattended --reuse   # continue
./docker-audit.sh 2604.01342 --level L3                        # start L3 again
./docker-audit.sh 2604.01342 --report-only                     # rebuild the report
```

### On a GPU

```bash
./docker-audit.sh 2604.01342 --level L2 --compute colab --gpu A100
./audit.sh 2605.09209 --level L2 --compute runpod --gpu "H100 80GB"
./audit.sh 2610.37906 --level L3 --compute ssh --host gpu-box
```

Cloud GPUs and your own servers run with [`./audit.sh`](audit.sh) for now, outside Docker.

---

## Reference

The options, the error messages and what to do about them, the limits, and the files in this repository.

## Usage

```
./audit.sh <paper> [--level L0|L1|L2|L3] [--code <git URL | folder>] [--claim "<text>"]...
                   [--model <name>] [--report-only]
                   [--compute <target>] [--gpu <model>] [--host <ssh host>]
                   [--unattended [--no-container] [--accept-defaults] [--review-model <name>]]
                   [--reuse] [--approve brief|rule] [--extend <hours>] [--status]
```

[`docker-audit.sh`](docker-audit.sh) takes the same arguments as [`audit.sh`](audit.sh).
For a list of papers, [`batch.sh`](batch.sh) runs either one per paper: see [A batch of papers](#a-batch-of-papers).

| Option | Meaning | Default |
|---|---|---|
| `<paper>` | an arXiv ID (`2604.01342`), an arXiv link, or a local PDF | required |
| `--level` | how deep to go; earlier levels run first if they are missing | `L1` |
| `--code` | the authors' code: a git URL or a local folder. Use it when the code is not linked from the paper | L1 searches for it |
| `--claim` | a claim you want covered, in your words or as a table/figure reference. Included even if it is in an appendix. Repeat for several | the agent picks the 1-5 main claims |
| `--model` | the Claude model for every level (`opus`, `sonnet`, or a full model name) | your Claude Code default |
| `--report-only` | rebuild `report.md` from the existing level files; run no level | off |
| `--compute` | where L2/L3 run: `local`, `ssh`, `colab`, `runpod`, `lor` (Mirendil; `mirendil` also works), `aws`, `azure`, `gcp`. See [Compute for L2 and L3](#compute-for-l2-and-l3) | `local` |
| `--gpu` | the GPU (or TPU) you want, in plain words: `T4`, `A100 80GB`, `H100`, `TPU v5e`. The agent maps it to the provider's name | chosen from L1's needs, with your OK |
| `--host` | for `--compute ssh`: a host name from `~/.ssh/config` | none |
| `--unattended` | run L2 and L3 without a session, inside an approved brief; the agents settle the L3 rule. See [Run L2 and L3 unattended](#run-l2-and-l3-unattended) | off (interactive) |
| `--no-container` | allow `--unattended` outside Docker | off |
| `--accept-defaults` | with `--unattended`: take the brief as the agent drafted it, unread (marked as such in the report) | off |
| `--review-model` | with `--unattended`: the model of the agent that reviews the L3 rule, for example a different one from the drafting agent's | as `--model` |
| `--approve brief` / `--approve rule` | approve `papers/<id>/brief.md` or `papers/<id>/L3_rule.md` as they are now (the rule: to record your approval outside a session) | none |
| `--reuse` | build on earlier work: the level continues from what it decided and computed (for L3, its rule), reusing results whose environment and settings match, instead of starting over, in either mode. See [Resume or start clean](#resume-with---reuse-or-start-from-a-clean-slate) | off: the level runs from its start |
| `--extend <hours>` | give an unattended run in progress more wall clock (at most 24 h each time). Run it on your own machine, in another terminal, while the run goes; recorded in the approvals file and the report. The brief is not changed | none |
| `--status` | show what is done, what waits for your approval, and any question from a stopped run | none |

Earlier levels that are done are kept and used as inputs. The level you ask for runs from its start (its earlier
file and the later ones go to `logs/`), or with `--reuse` builds on the earlier work. To rebuild only the report,
use `--report-only`. `--compute`, `--gpu` and `--host` are saved in `papers/<id>/compute.txt`, so a later
`--level L3` uses the same machine unless you give new values.

## When something goes wrong

[`audit.sh`](audit.sh) stops at the first problem and prints `[error]` with the cause and what to do. The common cases:

| Message starts with | Cause | Fix |
|---|---|---|
| `the claude command was not found` | Claude Code is not installed or not on PATH | install it from https://claude.com/claude-code, then run `claude` once to sign in |
| `not a file or an arXiv ID` | the paper argument is neither an existing file nor an ID like `2604.01342` | check the ID or the file path |
| `could not download arXiv ...` / `... is not a PDF` | wrong ID, no network, or arXiv sent a block page | check the ID on arxiv.org; or download the PDF yourself and pass its path |
| `could not clone ...` | wrong URL, a private repository, or no network | check the URL in a browser; for private code, clone it yourself and pass the folder |
| `--code folder does not exist` | a typo in the folder path | check the path |
| `L1_code failed` / `did not write ...` | the agent stopped: not signed in, usage limit reached, or it ran out of turns | the message shows the agent's last words and the log path; fix the cause and rerun (finished levels are kept) |
| `[waiting] ... Claude usage limit reached` (exit code 3) | your Claude plan's usage limit (or credits) ran out during a run | nothing to change: when it resets, run the command the message prints. `BLOCKED.md` holds the agent's message, and the rerun sets it aside |
| `report failed` | same causes as above, for the report step | fix and rerun with `--report-only`; the previous report is kept (`[warn] previous report kept`) |
| `[waiting] ...` (exit code 3) | an unattended run needs you: a brief to approve, or a question in `BLOCKED.md` | do what the message says. For the brief, rerun the same command; once a level has started, rerun with `--reuse`, as the message prints. `--status` shows the state |
| `--unattended runs L2/L3 commands nobody approves` | `--unattended` outside Docker | use `./docker-audit.sh`, or add `--no-container` knowing what it exposes |
| `... was changed during the run` | the brief or the rule changed while the agent ran | check the change; approve again if you made it; rerun with `--reuse` (the invalid level file is in `logs/`) |
| `[waiting] the data negotiation ended without agreement` | a rulings round did not settle the amendments after L2 | read `points.md` and `data_check.md`, amend the rule yourself, `--approve rule`, rerun with `--reuse` |
| `[waiting] the agents used the run's negotiation allowance` | 4 negotiations or 24 rounds since a person last approved the rule (or L3 last started fresh) | read `points.md`, edit the rule as needed, `--approve rule`, rerun with `--reuse` (that renews the allowance) |
| `report.md: out of date` (in `--status`) | a level finished after the report was written | `./audit.sh <paper> --report-only` |
| `[resume] ... resumes from what it made` | [`docker-audit.sh`](docker-audit.sh) started the container again after recording the brief or the settled rule | nothing to fix: the run goes on where it was |
| `[fresh] ... runs from its start` | you ran a level without `--reuse` | nothing to fix: it starts over. To build on the earlier work instead, stop (Ctrl-C) and add `--reuse` |
| `--accept-rule is no longer needed` | an older command | nothing to fix: unattended runs settle the rule by agent negotiation; drop the option |
| `no unattended run of ... is in progress` (from `--extend`) | the run ended, was stopped, or has not started | for the next run, raise `wall clock` in the brief and `--approve brief` |
| `[waiting] ... Blocked: wall-clock cap reached` | the level run reached the brief's cap (plus any `--extend`) | raise `wall clock` in the brief, `--approve brief`, rerun with `--reuse` (the message prints the command); finished results are kept |
| `unknown --compute target` | a target with no runbook in `compute/` | use one of the listed targets, `ssh` with `--host`, or add a runbook |
| `--compute ssh needs --host` | no machine named | add it to `~/.ssh/config` and pass `--host <name>` |
| `TPUs are not available on ...` | `--gpu` names a TPU on a target without TPUs | use `--compute colab` or `gcp` |
| `nothing to report` | `--report-only` with no level files | run a level first |
| `... needs a value` / `unknown option` / `--level must be ...` | a typing mistake in the options | the usage text is printed above the message |

**In Docker** (`./docker-audit.sh`), these come first:

| Message starts with | Cause | Fix |
|---|---|---|
| `the docker command was not found` / `Docker is not running` | Docker is not installed or not started | install Docker, or start Docker Desktop |
| `the image 'paper-audit' was not found` | the image was neither built nor pulled | `docker build -t paper-audit .`, or pull the published image and set `PAPER_AUDIT_IMAGE` (the message shows both) |
| `no credential set` | neither `CLAUDE_CODE_OAUTH_TOKEN` nor `ANTHROPIC_API_KEY` is set in this terminal | load one ([Run in Docker](#run-in-docker), "Load your credential safely"); it must be set in the same terminal tab |
| `API Error: 401` / `Invalid bearer token` (inside the session) | the token was revoked, mistyped, or copied with a line break or only in part | make a new one with `claude setup-token` and load it again; leave the session with Ctrl-C twice first |
| `--compute ... is not supported in Docker yet` | `ssh`, `runpod` and the cloud targets need `./audit.sh` | rerun without Docker (the message shows the command) |
| `... can be read by other users (mode ...)` | the token file is not private | `chmod 600` the file (the message shows the command) |
| `unable to allocate shared memory` / `No space left on device` (in a PyTorch log) | the container's `/dev/shm` is too small | [`docker-audit.sh`](docker-audit.sh) passes `--shm-size=2g`; for a bigger need, raise it there |

Warnings (`[warn]`) do not stop the run, for example when arXiv has no LaTeX source (the PDF is used), when
`--code` is given but `code/` already exists (delete `papers/<id>/code/` to replace it), or when the cloud's command
line tool (`runpodctl`, `lor`, `aws`, `az`, `gcloud`) is not installed (install it, or start the machine yourself and
use `--compute ssh`).

To see what the agent did in any level, open its log in `papers/<id>/logs/`. Each line is one event; the last
`"type":"result"` line has the outcome and the cost.

### During a level run

- **The script stops with `[error]`:** look up the message in the table above, fix the cause and rerun the same
  command. Finished
  levels are kept and skipped.
- **A run fails inside an L2/L3 session:** the agent keeps the log in `logs/` and tells you what failed. Read its
  explanation and the log, then choose in the session: fix the setup and rerun, cut the scope, or stop and record
  the failure in the level file. The authors' code is never edited, and a change to an approved L3 rule is written
  as a dated amendment before the run it affects.
- **The session ends before the level file is written** (crash, usage limit, closed tab), and the script says
  `did not write ...`: continue the same session with the `claude --resume <id>` line Claude Code printed when it
  closed, then run `./audit.sh <id> --report-only` when the level file is written. Or rerun the level command,
  which starts that level again from the beginning.
- **The session will not close** (`/exit` leaves you on a "session still running" screen, or nothing happens):
  a background job is still running. Ask the agent to stop it and type `/exit` again, or press Ctrl-X on that
  screen. If it is still stuck, stop Claude Code (Ctrl-C twice) and run `./audit.sh <id> --report-only`; the
  level file is already written, so nothing is lost.
- **Running a level again:** ask for it again (`--level L2`); it starts from the beginning, and its file and the
  later ones go to `logs/`. To build on what it did instead (for example after a session that stopped halfway),
  add `--reuse`. See
  [Resume or start clean](#resume-with---reuse-or-start-from-a-clean-slate).
- **A paid machine after any failure:** check in the provider's console that it is stopped or removed. A machine
  keeps billing after the session that started it has ended.

## Limits

- The agent can be wrong. Every claim in a level file cites the paper or the code, so check what matters to you.
- L0 and L1 find warning signs, not verdicts. Only an L3 test decides whether a claim holds.
- Some code cannot be fetched unattended (OpenReview supplementaries are behind a browser check). Use `--code`.
- The agent picks the main claims; a claim in an appendix is covered only if you name it with `--claim`.
- L2/L3 can need GPUs, datasets and time the paper does not mention. L1's "For L2" section estimates this first.
- The compute runbooks are instructions, not automation: provider consoles, GPU names and CLI flags change.
  Only `local` (the DC paper), `runpod` (the bilevel paper) and `colab` (the Hawkes paper, free T4) have been run
  end to end; `lor` ran one unattended audit on 8x H100 (LLQR); `ssh`, `aws`, `azure` and `gcp` have not been run. The agent checks the provider's current help before running a command, and asks
  before anything that costs money.
- Audits that reach L2 or L3 commit results files, so a push can be several MB. If `git push` fails over HTTPS with
  `HTTP 400` / `RPC failed`, raise git's upload buffer for this repository and push again:
  `git config http.postBuffer 157286400`.
- Each level uses your Claude Code account and its usage limits. A run that reaches the limit stops and continues
  when you rerun after it resets ([When a run stops](#when-a-run-stops)); it does not wait by itself. On the test papers one L0+L1 audit with its report
  cost about $4-9 in API terms (L0 ~$1-2, L1 ~$2-6, report <$1; more for large repositories). The cost of each level
  is printed when it ends.

## What is in this repository

| Path | What it is |
|---|---|
| 📘 [`README.md`](README.md) · [`CHANGELOG.md`](CHANGELOG.md) | this guide · what each version changed |
| ⚙️ [`audit.sh`](audit.sh) | the run command |
| 📚 [`batch.sh`](batch.sh) | runs `audit.sh` on a list of papers; writes `batches/<name>/summary.md` and a ranking of the claims |
| 📜 [`CLAUDE.md`](CLAUDE.md) | the rules the agent follows in every level |
| 📝 [`levels/`](levels/) | instructions for each level: [`L0_read.md`](levels/L0_read.md), [`L1_code.md`](levels/L1_code.md), [`L2_reproduce.md`](levels/L2_reproduce.md), [`L3_test.md`](levels/L3_test.md), [`report.md`](levels/report.md); the warning signs, [`checklist.md`](levels/checklist.md) |
| 🤖 [`levels/`](levels/) (unattended) | [`brief.md`](levels/brief.md), [`unattended.md`](levels/unattended.md), [`L3a_rule.md`](levels/L3a_rule.md), [`L3b_run.md`](levels/L3b_run.md), [`rule_review.md`](levels/rule_review.md), [`rule_revise.md`](levels/rule_revise.md), [`rule_close.md`](levels/rule_close.md), [`data_check.md`](levels/data_check.md), [`negotiation.md`](levels/negotiation.md) (see [Run L2 and L3 unattended](#run-l2-and-l3-unattended)); [`reuse.md`](levels/reuse.md), what a run may use from earlier runs (see [Resume or start clean](#resume-with---reuse-or-start-from-a-clean-slate)) |
| 📋 [`template/report.md`](template/report.md) | the fixed layout every report follows |
| 🖥 [`compute/`](compute/) | [`common.md`](compute/common.md), rules for any machine (cost approval, logs, stopping machines); one runbook per target: [`local`](compute/local.md), [`ssh`](compute/ssh.md), [`colab`](compute/colab.md), [`runpod`](compute/runpod.md), [`lor`](compute/lor.md), [`aws`](compute/aws.md), [`azure`](compute/azure.md), [`gcp`](compute/gcp.md) |
| 📁 [`papers/`](papers/README.md) | one folder per audited paper; ten example audits |
| 📚 [`batch.sh`](batch.sh) · [`batches/`](batches/mixed-levels/summary.md) | batch mode: audit a list of papers; one folder per batch (summary and ranking) |
| 🧭 [`skills/paper-audit/`](skills/paper-audit/SKILL.md) | an assistant skill that sets up this workspace and helps choose a run (see [Set up with an AI assistant](#set-up-with-an-ai-assistant)) |
| 🐳 [`Dockerfile`](Dockerfile) · [`docker-audit.sh`](docker-audit.sh) · [`docker-entrypoint.sh`](docker-entrypoint.sh) · [`gpu-check.sh`](gpu-check.sh) | the optional Docker image, the script that runs [`audit.sh`](audit.sh) in it, its entry point, and `gpu-check` (is there a GPU, and can PyTorch use it) |
| ✅ [`approvals/`](approvals/) | your approvals of briefs and L3 rules, one file per paper (written by `--approve`) |
| 📐 [`docs/`](docs/) | design notes: [`autonomy-design.md`](docs/autonomy-design.md), [`docker-design.md`](docs/docker-design.md) |
| 🙈 `.gitignore` · `.dockerignore` | keep downloaded papers, code and logs out of git, and `papers/`, `docs/`, `.git/` out of the image |
| ⚖️ [`LICENSE`](LICENSE) | MIT |


| File | Purpose | How it is used |
|---|---|---|
| [`audit.sh`](audit.sh) | The command that audits one paper (see [How it works](#how-it-works-orchestration-script-agents-instructions)). | `./audit.sh <paper> [options]`, see [Usage](#usage). Edit `READ_TOOLS` / `CODE_TOOLS` near the end to change what the agent may do when it runs unattended. |
| [`batch.sh`](batch.sh) | Runs `audit.sh` (or `docker-audit.sh`) on a list of papers. | `./batch.sh papers.txt [options]`, see [A batch of papers](#a-batch-of-papers). |
| [`CLAUDE.md`](CLAUDE.md) | The agent's standing rules: where files go, never editing the authors' code, logging every run, quoting the paper, reproducing first, writing the rule before running. | Claude Code reads it automatically in every level. Edit it to change how strict the audit is. |
| [`levels/checklist.md`](levels/checklist.md) | The warning signs (weak baselines, paper/code mismatches, numerics, weak statistics, ...), each with what to look for. | L0 flags them from the paper text; L1 confirms or clears them in the code. Add a row to teach the audit a new pattern. |
| [`levels/L0_read.md`](levels/L0_read.md) | What L0 does and the exact shape of `L0_read.md`. | Sent to the agent by [`audit.sh`](audit.sh), with `{{P}}` and `{{ID}}` replaced by the paper's folder and ID. |
| [`levels/L1_code.md`](levels/L1_code.md) | What L1 does (find the code, map paper settings to `file:line`, check flags, plan L2) and the shape of `L1_code.md`. | Same as above. |
| [`levels/L2_reproduce.md`](levels/L2_reproduce.md) | What L2 does (agree a plan with you, set up the environment, run the authors' code, compare numbers). | Same, in an interactive session where you approve each command. |
| [`levels/L3_test.md`](levels/L3_test.md) | What L3 does (write the pass/fail rule, wait for your OK, build and run the test, apply the rule) and the shape of `L3_test.md`. | Same, interactive. |
| [`levels/report.md`](levels/report.md) | How to fill in the report: only from the level files, keep the template's layout, fixed verdict words. | Run at the end of every call, or alone with `--report-only`. |
| [`levels/batch_rank.md`](levels/batch_rank.md) | How the ranking agent ranks a batch's claims, and the shape of `ranking.md`. | Sent to the agent by [`batch.sh`](batch.sh) after a batch. |
| [`template/report.md`](template/report.md) | The report layout, with `<...>` placeholders. | Copied into `papers/<id>/report.md` and filled in. Change it to change every future report. |
| [`compute/common.md`](compute/common.md) | Rules for L2/L3 on any machine: check the GPU fits, never start anything paid without your OK, bound and record the cost, record the hardware, bring logs back, keep secrets out of files. | Read by the agent in L2 and L3. |
| `compute/<target>.md` | How to start, reach, run on and stop one kind of machine, with its GPU names. | The agent reads the one chosen with `--compute`. Add a file to support a new provider. |
| `papers/<id>/` | Everything about one paper. | Created by [`audit.sh`](audit.sh); see [Where the results go](#where-the-results-go). |

[`audit.sh`](audit.sh) is the program that audits a paper ([`batch.sh`](batch.sh) runs it on a list). Everything else is plain text, so you change the audit's behaviour by editing text.

## License

[MIT](LICENSE). The example audits quote short passages of the papers they review; the papers and the authors' code
remain their authors' and are not part of this repository.
