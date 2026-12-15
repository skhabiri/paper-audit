# Compute target: lor (Mirendil's Lor Compute)

Lor Compute runs GPU work on the organization's clusters through the `lor` command line tool (signed in with
`lor login`). Every run needs approval on a card in the Lor app, which shows cluster, GPU type, count, tier,
estimated time and cost; the `lor` command waits until the user answers. Check `lor compute <verb> --help` before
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
- **Secrets:** `lor compute secret create`, referenced in `secretRefs`; never in the bundle, env or command.

## Tested (2026-12-15, smoke test)

One preemptible 8x H100 node (asia-south-1), image `paper-audit:v0.8` by digest, `--egress-allow download.pytorch.org`:
about 5 minutes from approval to running; torch 2.7.1 (CUDA 12.6) installed in 8 s; one fp16 process per GPU with
`CUDA_VISIBLE_DEVICES=<i>`, all 8 at 100 % and 645-654 TFLOPS each, the same as one GPU alone (652); `cp` both
ways (`-r` for a folder) with matching sha256. Billed $1.06 for 0.53 GPU-hours (about 4 minutes of the node).

## Stop and record

- The command's exit code is not reported for jobs: `run.sh` prints `EXIT_CODE=<n>` as its last line.
- After stopping, record the cost: `lor compute usage --start-time <t0> --end-time <t1> --group-by cluster` and put it
  in the level file with the instance or job ID.
