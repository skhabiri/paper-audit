# Compute target: lor (Mirendil's Lor Compute)

Lor Compute runs GPU work on the organization's clusters through the `lor` command line tool (signed in with
`lor login`). Runs started from your own terminal under your `lor login` start **without** an approval card
(seen 2026-12-15, Auto-approve off): Lor treats them as you acting. The card is for runs a Lor agent starts. So
for paper-audit the cap, the expiry time and stopping are the safeguards. Lor's Main Chat does flag a machine whose
GPUs sit idle for 10 minutes and asks whether to stop it: answer no while a run is setting up. Check `lor compute <verb> --help` before
each command: the tool changes, and its help is the reference.

## Before anything runs

- **What exists:** `lor compute clusters --table` lists clusters, GPUs per node, and the price per GPU-hour for both
  tiers. Credit: `lor billing get` (`compute_balance_usd`; compute and Lor's models draw from the same credit).
- **Billing is per node.** While any run of the organization holds GPUs on a node, the organization pays for every
  GPU of that node. One GPU alone on an 8-GPU node is billed 8 GPU-hours an hour. So:
  - ask for the whole node (`countPerWorker` = GPUs per node) and use it: seeds, configurations or claims in parallel,
    one process per GPU (`CUDA_VISIBLE_DEVICES=<i>`);
  - estimate cost as node price x hours, not GPU price x GPUs used, and say so in the brief or the cost question;
  - if the work cannot use most of a node, say so and offer a cheaper target (RunPod, one GPU).
- **Tier:** preemptible is half price but can be stopped when the cluster is busy. Make `run.sh` resume from saved
  results (skip finished cells), or use nonpreemptible for short runs that must finish.
- **Spending limit:** the `lor` command has no way to set one (checked 2026-12-15: `lor billing` only reads, with
  `get`, `tier list`, `auto-purchase get` and `usage list`; `--max-price` only bounds the spot price of a preemptible
  run on dynamic-spot clusters). The hard limit is the credit itself: with no card on file and automatic purchases
  off (`lor billing get` shows `card_on_file`, `lor billing auto-purchase get` shows `enabled`), Lor cannot spend
  more than `compute_balance_usd`. Keep it that way for unattended runs, and add credit by hand when needed.

## Fill the node

A node bills for all its GPUs whether the work uses them or not, so the cost of a level is node-hours, and packing
more work into each node-hour is the main saving.

- **One process per GPU, at least.** Split the level into independent runs (seeds, configurations, claims) and start
  them in waves of one per GPU with `CUDA_VISIBLE_DEVICES=<i>`. Plan the number of runs as a multiple of the GPUs.
- **More than one per GPU when each run is small.** A small model leaves an H100 mostly idle (LLQR's ResNet-18 runs
  used about 20-100 %, waiting on the input pipeline), and 2-4 such runs on one GPU often finish in about the same
  time as one. Measure before the full wave: run 1, 2 and 3 copies on one GPU for a minute or two, compare runs
  finished per minute, and pick the best. Watch memory (`nvidia-smi`) and the CPU: Lor gives 4 CPUs and 16 GB per
  GPU unless the spec asks for more, and data loading usually runs out of CPU first (set `num_workers` to fit).
- **Check while it runs:** `lor compute check list` shows utilization per run; `nvidia-smi` on the node shows it per
  GPU. A node far below 100 % with runs still queued is money left on the table.
- **Several small jobs at once share a node** (same tier, same organization), so start them together rather than one
  after another. Say in the brief how many runs share each node and why.

## Job or GPU instance

- **GPU instance** (the default for L2/L3): GPUs held for interactive work. The agent drives it with
  `lor compute instance ssh <id> -- <command>` and copies files with `lor compute instance cp`. Always pass
  `--expires-at` (your time estimate plus a margin; without it the instance lives 1 day), and stop it when the work is
  done: `lor compute instance stop`. It bills until stopped or expired.
- **Job** (`lor compute create`): an image and a command that end on their own, output in `lor compute logs`. Lor
  stops it at `--max-runtime-seconds`, so nothing is left running if the agent forgets it. It suits a level that is
  one command: code that comes from a public repository or PyPI (the package hosts are open), and results small
  enough to print to the log between markers (for example a CSV or JSON block after `===RESULTS===`), which the agent
  then copies into `{{P}}/results/` from `lor compute logs`. The job's disk ends with it. For results that are too
  big for the log, `lor compute cp <job-id>:<path> <local>` works while the job runs, so end `run.sh` with a short
  wait for a `/tmp/copied` file that the agent creates (`lor compute exec <job-id> -- touch /tmp/copied`) after
  the copy, or use an instance. Local code (the audit's `work/`) is easier with an instance.

## Image, network, files

- **Image:** pinned by digest. The published paper-audit image works: `ghcr.io/skhabiri/paper-audit@sha256:<digest>`
  (`docker buildx imagetools inspect ghcr.io/skhabiri/paper-audit:<version>` prints it). Pass a `command` such as
  `["sleep","infinity"]` for an instance; it replaces the image's entry point. Lor runs the container as **root**,
  not the image's `auditor` user, and `instance ssh` starts a shell whose PATH leaves out `/usr/local/bin`, where
  the image keeps `uv`, `claude` and `gpu-check`: start each remote command with
  `export PATH=/usr/local/bin:$PATH;`.
- **Network:** off by default except package hosts (Debian and Ubuntu archives, PyPI, astral.sh, GitHub,
  download.docker.com). Add only what the run needs with `--egress-allow <host>` (repeatable), for example
  `download.pytorch.org` for CUDA wheels or `huggingface.co` and `cdn-lfs.huggingface.co` for datasets. Use
  `--internet` only when the hosts cannot be listed.
- **Files:** `lor compute instance cp <local> <id>:<path>` and back. Bundle `work/` and the code as one archive, check
  its sha256 on both sides, and copy results back into `{{P}}/results/` before stopping the instance. Pack with
  `tar -czf` (gzip): images up to v1.0 have no `xz` (`tar -cJf` fails on the node; seen 2026-12-15), v1.1 and later do.
- **Data:** do not download datasets on a running node if you can avoid it, and do not send them as one large file.
  Seen 2026-12-15: CIFAR-100 (161 MB) from cs.toronto.edu to asia-south-1 took 34 min at about 85 KB/s (the node
  billed all along; `www.cs.toronto.edu` also redirects to `cave.cs.toronto.edu`, which must be allowed too), and one
  165 MB `instance cp` from a Mac dropped after 10 min ("SSH channel closed"). What worked: download on the Mac before
  the instance starts, split into about 12 MB chunks, send the chunks in parallel (14 chunks in under 3 min), and check
  the sha256 of the joined file on the node. Send code and data as separate archives so a failed data upload does not
  hold up the environment install.
- **Secrets:** `lor compute secret create`, referenced in `secretRefs`; never in the bundle, env or command.

## Tested (2026-12-15, smoke test)

One preemptible 8x H100 node (asia-south-1), image `paper-audit:v0.8` by digest, `--egress-allow download.pytorch.org`:
about 5 minutes from approval to running; torch 2.7.1 (CUDA 12.6) installed in 8 s; one fp16 process per GPU with
`CUDA_VISIBLE_DEVICES=<i>`, all 8 at 100 % and 645-654 TFLOPS each, the same as one GPU alone (652); `cp` both
ways (`-r` for a folder) with matching sha256. Billed $1.06 for 0.53 GPU-hours (about 4 minutes of the node).

## Tested (2026-12-15, first audit: 2605.04230 LLQR, L2 and L3 unattended)

Three preemptible 8x H100 instances in asia-south-1, all through `lor-guard.sh`, total $34.80 of a $45 cap: L2's
first instance blocked on the data host and was stopped by the agent ($2.93); L2 ran 10 x 200-epoch ResNet-18 runs
in one 26-minute wave ($19.34); L3 ran 10 more ($12.53). Each instance was stopped by the agent right after the
copy-back; `audit.sh`'s `stop-all` found nothing left. No preemption. Per-GPU use was about 20-100 % (the job is
small for an H100: the input pipeline and dispatch keep it waiting). The report is `papers/2605.04230/report.md`.

## Tested (2026-12-15, 2502.01226 C4, a batch with `--money-cap 30`)

One preemptible 8x H100 instance in asia-south-1, $12.94 of a $24 worst case. It waited 19 minutes in Lor's queue
(ACCEPTED, then PENDING) before it ran, and the expiry, counted from the request, took those minutes from the run:
the wave fitted 300 seeds instead of up to 1000 (the guard now moves the expiry, see below). `--pod-config` with
`{"spec":{"containers":[{"name":"ray-node","resources":{"requests":{"cpu":"192","memory":"512Gi"},"limits":{...}}}]}}`
worked: the container's cgroup showed 192 CPUs and 512 GiB, against Lor's default of 4 CPUs and 16 GB per GPU. The
smoke still chose the GPU path (4 small GP runs per GPU, 32 at once). Report: `papers/2502.01226/report.md`.

## Unattended runs (`--unattended --no-container`)

- The brief's `money cap (compute)` is the limit. Start instances and jobs only with the guard, from the
  paper-audit folder:
  - instance: `compute/lor-guard.sh {{P}} create --cluster <name> --tier preemptible --hours <h> --name <name>
    --resources '<json>' --spec '<json>' [--egress-allow <host> ...] [--pod-config <file>]`; the guard sets
    `--expires-at` to now + hours, and a background watcher (log `{{P}}/logs/lor_clock_<id>.log`) moves it to
    running_at + hours once the node runs, so a wait in Lor's queue does not shorten the run. Billing starts at
    running_at, so the worst case does not change. If Lor does not confirm the move within 60 s (it may ask for
    approval in the Lor app), the first expiry stays; plan for that. `--no-wait` skips the watcher;
  - job: `compute/lor-guard.sh {{P}} job --cluster <name> --tier preemptible --hours <max h> [--estimate-hours <h>]
    --name <name> --resources '<json>' --spec '<json>' [...]`; the guard sets `--max-runtime-seconds` to the hours
    and `--estimated-runtime-seconds` to the estimate (the hours if not given).

  Either way it refuses when the worst case (whole nodes x node price x hours) plus what earlier instances and jobs
  cost would pass the cap, or when the worst case is more than the Lor balance, and it records the run in
  `{{P}}/logs/lor_instances.tsv` or `lor_jobs.tsv`. Lor ends the run at the time limit whatever happens to the
  agent. Exit 3 = refused by the cap or the balance: block, do not retry with fewer hours to squeeze under it unless
  the brief allows that scale.
- No approval card appears for these instances (see the top of this file), so nothing waits for the human: the
  guard's cap check and the expiry time are the limits. Ask for one instance for the whole level where you can (a
  node holds 8 GPUs), not one per job. Leave room in the cap for one blocked attempt: the guard counts what earlier
  instances cost, so a $48 retry after a $2.93 failure needs a cap of $51 or more.
- `compute/lor-guard.sh {{P}} stop-all` stops every instance and cancels every job the paper started that still
  runs; `spend` prints their cost so far. `audit.sh` runs both when each L2/L3 run ends, so a machine the agent
  forgot is stopped.
- **In a batch** (`batch.sh --money-cap <usd>`), the guard also checks the batch's total: every new machine's
  worst case plus what all the batch's papers have committed must fit. It reads the cap from the batch folder
  (`PAPER_AUDIT_BATCH`) and holds a lock until the new machine is in the ledger, so two papers cannot both pass.
  Tested with a stand-in `lor`: of two papers asking at once under a cap that fits one, one started and one was
  refused. The agent may not name the batch folder's cap or edit `batches/` (`--disallowedTools`).
- **Enforced, not just agreed** (2026-12-15). In unattended runs `audit.sh` puts `compute/lor-shim/` first on the
  agent's PATH: its `lor` passes reads (`clusters`, `usage`, `billing get`, `get`, `logs`, `list`, `check`,
  `instance get|list|ssh|cp|stop`, `exec`, `cp`, `stop` of a job, `approval list`, `--help`) to the real `lor` and refuses everything else: `create`, `instance extend`,
  `approval approve`, `api-key`, `booking`, `session`, and so on (exit 126). The guard calls the real `lor` itself.
  The agent's commands that name the real binary's path, its `.lor/bin` folder or `PAPER_AUDIT_LOR_REAL` are denied
  by `--disallowedTools`. Tested: a direct `lor compute instance create` was refused by the wrapper, and commands
  naming the real path were denied; the agent asked to try the bypasses declined to. Not a wall against an agent
  set on getting around it (it could rebuild the path without naming it); the expiry time, Lor's idle-machine
  message and your credit remain the backstops.

## Stop and record

- The command's exit code is not reported for jobs: `run.sh` prints `EXIT_CODE=<n>` as its last line.
- After stopping, record the cost: `lor compute usage --start-time <t0> --end-time <t1> --group-by cluster` and put it
  in the level file with the instance or job ID.
