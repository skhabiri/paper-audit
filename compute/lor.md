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

## Job or GPU instance

- **GPU instance** (the default for L2/L3): GPUs held for interactive work. The agent drives it with
  `lor compute instance ssh <id> -- <command>` and copies files with `lor compute instance cp`. Always pass
  `--expires-at` (your time estimate plus a margin; without it the instance lives 1 day), and stop it when the work is
  done: `lor compute instance stop`. It bills until stopped or expired.
- **Job** (`lor compute create`): an image and a command that end on their own, output in `lor compute logs`. Lor
  messages the session when a job ends, so do not poll. Pass `--max-runtime-seconds` and the estimated runtime. The
  job's disk ends with it: print results to the log or copy them out before it ends.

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
  its sha256 on both sides, and copy results back into `{{P}}/results/` before stopping the instance.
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

## Unattended runs (`--unattended --no-container`)

- The brief's `money cap (compute)` is the limit. Start instances only with the guard, from the paper-audit folder:
  `compute/lor-guard.sh {{P}} create --cluster <name> --tier preemptible --hours <h> --name <name> --resources '<json>'
  --spec '<json>' [--egress-allow <host> ...]`. It refuses when the worst case (whole nodes x node price x hours)
  plus what earlier instances cost would pass the cap, sets `--expires-at` to now + hours (Lor releases the machine
  then, whatever happens to the run), and records the instance in `{{P}}/logs/lor_instances.tsv`. Exit 3 = refused
  by the cap: block, do not retry with fewer hours to squeeze under it unless the brief allows that scale.
- No approval card appears for these instances (see the top of this file), so nothing waits for the human: the
  guard's cap check and the expiry time are the limits. Ask for one instance for the whole level where you can (a
  node holds 8 GPUs), not one per job. Leave room in the cap for one blocked attempt: the guard counts what earlier
  instances cost, so a $48 retry after a $2.93 failure needs a cap of $51 or more.
- `compute/lor-guard.sh {{P}} stop-all` stops every instance the paper started; `spend` prints their cost so far.
  `audit.sh` runs both when each L2/L3 run ends, so a machine the agent forgot is stopped.
- **In a batch** (`batch.sh --money-cap <usd>`), the guard also checks the batch's total: every new machine's
  worst case plus what all the batch's papers have committed must fit. It reads the cap from the batch folder
  (`PAPER_AUDIT_BATCH`) and holds a lock until the new machine is in the ledger, so two papers cannot both pass.
  Tested with a stand-in `lor`: of two papers asking at once under a cap that fits one, one started and one was
  refused. The agent may not name the batch folder's cap or edit `batches/` (`--disallowedTools`).
- **Enforced, not just agreed** (2026-12-15). In unattended runs `audit.sh` puts `compute/lor-shim/` first on the
  agent's PATH: its `lor` passes reads (`clusters`, `usage`, `billing get`, `instance get|list|ssh|cp|stop`,
  `approval list`, `--help`) to the real `lor` and refuses everything else: `create`, `instance extend`,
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
