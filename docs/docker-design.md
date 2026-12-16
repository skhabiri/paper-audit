# Design note: a Docker image for paper-audit

Status: phase 1 built 2026-12-13 (`Dockerfile`, `docker-audit.sh`, README "Run in Docker"). Phase 2: the image is
published as `ghcr.io/skhabiri/paper-audit` (public, linux/amd64 and linux/arm64, built with `docker buildx` on a
Mac). `v0.2` adds an entry script (a program given as the first argument runs instead of `audit.sh`) and
`gpu-check`; on a RunPod RTX A4000 pod started from `v0.2`, PyTorch 2.7.1 (CUDA 12.6) saw and used the GPU
(2026-12-13). `v0.3` (2026-12-14) carries the current `audit.sh` and level prompts, including the step that
stops background jobs before `/exit`. `v0.4` (2026-12-14, commit fe5dd21) adds unattended L2/L3: the brief, the rule settled
before L2 by a bounded author-reviewer loop, the data check, and the memory rules. `v0.5` (2026-12-14, commit 579c509) adds the negotiation of review and data-check points, `--extend`,
`--redo` with reuse of earlier results, the setup skill, and `/usr/bin/time`. `v0.6` (2026-12-14, commit bef429b) replaces `--redo` and
`--accept-rule`: a level runs fresh or, with `--reuse`, builds on earlier work, in both modes;
a stopped unattended run prints the `--reuse` command that continues it; the agents always settle the L3 rule in unattended runs. `v0.7` (2026-12-15, commit adf0bfa) has the README cleanup, the
setup skill's image check, the `--status` wording for a draft rule, and a wall-clock `BLOCKED.md` that says to rerun with
`--reuse`; it was tested end to end with a shortened brief (rule settled by agents, a Docker restart that resumed, a cap
stop continued with `--reuse`). `v0.8` (2026-12-15, commit 3ecf74e) adds the code-version step: L1 dates the
authors' code against the paper, and the brief and the L3 rule say which commit each claim is tested on. `v0.9` (2026-12-15,
commit 4423fa4) carries unattended runs on Lor (`compute/lor-guard.sh`; they run outside the container) and the report's
verdict qualifiers. `v1.1` (2026-12-15, commit d2e5587) adds `xz` to the image's tools. `v1.0` (2026-12-15, commit a3f92c7) adds the usage-limit stop and notification handling to
`audit.sh` (batch mode, the Lor wrapper and the batch cap run outside the container). Not done: `--gpus` in `docker-audit.sh`, a `-cuda-devel` variant. Phase 3 not started.

## 1. Goal

Offer a second way to run the same audit: inside a container. The aims, in order:

1. **Isolation for L2/L3.** The authors' code should reach only the paper's folder, not the user's home directory,
   SSH keys or other credentials. Today the uv environment isolates Python packages but is not a sandbox (README,
   *Python environments*).
2. **One setup on every platform.** Only Docker to install; the same behaviour on macOS, Linux and Windows.
3. **A pinned, named tool version.** An image tag fixes the versions of `claude`, uv, git and the instructions, so a
   report can say which version of the audit produced it.
4. **Later: the same image as the cloud machine**, replacing the bundle-and-setup steps in the runbooks.

Non-goals: replacing the plain `./audit.sh` route, changing the levels, rules, report format or folder layout, or
hosting audits as a service.

## 2. What stays the same

The image runs the unchanged `audit.sh`. The levels, `CLAUDE.md`, the checklist, the template, the approvals, the
step-by-step guide and `papers/<id>/` are identical. A paper can be audited partly with Docker and partly without;
both produce the same files.

## 3. Image contents

| Part | Choice | Why |
|---|---|---|
| Base | Debian or Ubuntu slim, multi-arch (amd64, arm64) | arm64 runs natively on Apple Silicon; amd64 on most Linux and cloud GPUs |
| Tools | bash, git, curl, ca-certificates, unzip, tar, openssh-client, rsync | what `audit.sh`, L1 and the runbooks call |
| uv | pinned version | Python environments for L2/L3; it downloads each paper's Python itself, so no system Python is needed |
| `claude` | pinned version of the Claude Code CLI | the agent; installed with the method the current Claude Code docs give for Linux |
| Repo | copied to `/audit` (`audit.sh`, `CLAUDE.md`, `levels/`, `template/`, `compute/`) | `audit.sh` runs `cd "$(dirname "$0")"` and writes `papers/<id>` next to itself |
| User | a non-root user `auditor` | the agent and the authors' code do not run as root |
| Entry point | `/audit/audit.sh` | `docker run ... paper-audit <paper> [options]` takes the same arguments |

No CUDA toolkit in the default image. PyTorch and JAX wheels from PyPI bring their own CUDA runtime; the container
only needs the host's NVIDIA driver, passed in by the NVIDIA Container Toolkit. A larger `-cuda-devel` variant
with `nvcc` is only for papers that compile CUDA extensions (see 9).

## 4. Running it: mounts, environment, wrapper

A small wrapper, `docker-audit.sh`, takes the same arguments as `audit.sh` and builds the `docker run` line:

```bash
./docker-audit.sh 2604.01342 --level L2
# runs, roughly:
docker run -it --rm \
  --user "$(id -u):$(id -g)" \
  -v "$PWD/papers/2604.01342:/audit/papers/2604.01342" \   # L2/L3: this paper only (L0/L1: all of papers/)
  -v paper-audit-claude:/home/auditor/.claude \
  -v paper-audit-uv-cache:/home/auditor/.cache/uv \
  -e ANTHROPIC_API_KEY \
  [--gpus all]                          # only when an NVIDIA GPU and the toolkit are present
  ghcr.io/<owner>/paper-audit:<tag> 2604.01342 --level L2
```

| Mount or variable | Purpose |
|---|---|
| `papers/` or `papers/<id>/` (read-write) | the only host folder the container sees. L0, L1 and `--report-only`: all of `papers/`. L2 and L3: only `papers/<id>/`, which L1 has already created (the wrapper stops if it does not exist). See section 6 |
| a local PDF or `--code` folder | the wrapper mounts it read-only at `/input/...` and rewrites the argument to that path |
| named volume for `~/.claude` | keeps Claude Code's settings, the folder trust answer and session history, so `claude --resume` works across runs. A named volume, not the host's `~/.claude`, so the container cannot read the user's other sessions |
| named volume for the uv cache | large wheels (PyTorch) are downloaded once, not on every run |
| `ANTHROPIC_API_KEY` | passed from the host environment, never written into the image or a file |
| `--user` | files written to `papers/` belong to the host user, not root (matters on Linux) |
| `-it` | L2/L3 are interactive sessions; L0/L1 also work without a terminal |

The per-paper virtual environment moves out of the mounted folder: the image sets
`UV_PROJECT_ENVIRONMENT=/home/auditor/venvs/<id>` (in a named volume). Otherwise a Linux `.venv` created in Docker
would sit in `papers/<id>/work/.venv` and break a later plain run on a Mac, and the other way round. `uv.lock` stays
in `work/` and is shared by both routes.

## 5. Authentication

**The repo and the image contain no credentials. Each user brings their own** when they run it: their API key or
their own Claude subscription login, passed in at `docker run` time from their own machine. Whoever runs an audit
pays for it from their own account; publishing the repo or the image gives no one access to the maintainer's key
or subscription. To keep it that way: never put a key in the Dockerfile (`ENV`, `ARG`) or the build context, never
publish the `~/.claude` volume, and give the image-building GitHub Action no Claude credential (building runs no
audit). The choice below is each user's, not fixed in the image.

| Option | How | Trade-off |
|---|---|---|
| API key (default) | `-e ANTHROPIC_API_KEY` | simplest; billed per token, which is how the README already quotes costs. A separate key with a spending limit is recommended for audits: whatever credential is used sits in the container next to the authors' code |
| Claude subscription | `claude setup-token` (Claude Code 2.1.346: "Set up a long-lived authentication token (requires Claude subscription)") prints a token; pass it as `-e CLAUDE_CODE_OAUTH_TOKEN` | uses the subscription, within its usage limits (a long L2/L3 session can stop when the limit is reached); no spending cap. If both are set, the wrapper passes only this token |
| Mount host `~/.claude` | `-v ~/.claude:/home/auditor/.claude` | reuses the existing login, but gives the container all the user's Claude Code history and settings; documented as not recommended |

## 6. Isolation: what the container does and does not protect

Protected by the container:
- the user's home directory, SSH keys, cloud credentials, browser data and other repositories: not mounted;
- the host system: the code runs as a non-root user in its own filesystem.

Not protected:
- **The mounted paper folder**: mounted read-write. Decided (2026-12-13): the mount follows the level. L0, L1
  and `--report-only` mount all of `papers/`, because only the agent runs there, with limited tools, and batch runs
  stay possible. L2 and L3, where the authors' code runs, mount only `papers/<id>/`, so that code can change or
  delete only its own paper's files and cannot see other audits. L1 creates the folder first, so the wrapper never
  has to derive a folder name from a PDF file name.
- **The network**: L1 searches the web, and L2 downloads packages and data, so the network stays on. A later option
  is to run the experiment step itself with no network once the environment and data are in place; this needs a
  second container started by the agent and is out of scope for the first version.
- **The API key**: it is inside the container, so code run there could read it. For untrusted code, use a key with
  a spending limit, or a separate key for audits.
- **Cloud targets**: `--compute ssh|runpod|...` needs SSH keys inside the container. The wrapper mounts only the
  key the user names (`--ssh-key ~/.ssh/runpod`), read-only, never the whole `~/.ssh`.

A side benefit: paths inside the container are `/audit/papers/...`, so logs and results no longer contain the
user's home folder path (the privacy problem fixed by hand in the bilevel L3 commit).

## 7. Accelerators

| Host | GPU in the container | Notes |
|---|---|---|
| Linux with an NVIDIA GPU | yes, with `--gpus all` and the NVIDIA Container Toolkit | the wrapper adds the flag when `nvidia-smi` works on the host |
| Windows with an NVIDIA GPU | yes, through Docker Desktop's WSL 2 backend | to be tested |
| macOS (Apple Silicon or Intel) | **no**: Docker cannot use the Apple GPU (MPS) | CPU only. For MPS, use the plain route; for CUDA, use a cloud target |
| CPU only | CPU | as today |

The README's step 4 table gets one note: "In Docker on a Mac, `local` means CPU only."

## 8. The image as the cloud machine (phase 3)

Today a RunPod run copies a bundle, installs uv, runs `uv sync`, starts the guard and syncs logs back. With an
image there are two possible models:

- **A. Remote runner image.** The pod starts from the audit image (with an SSH server added, as RunPod's own
  templates have). The agent still runs on the user's machine and uses the pod over SSH as now, but the tools are
  already installed. The runbooks get shorter; nothing else changes. Lower risk.
- **B. The whole audit runs on the pod.** The user starts the pod from the image and runs the audit there, so
  no bundle or sync is needed. But the API key and the interactive approvals move to the pod, and results must still
  come back. More change; only worth it for long GPU runs.

Proposal: A first; decide on B after A has been used for one real run.

## 9. What the image does not cover

- Papers that need conda-only packages, R, Julia or system libraries: the agent proposes a setup in its plan, as
  today, and may install them inside the container (lost when it exits) or ask for a derived image.
- CUDA extensions compiled at install time: need the `-cuda-devel` variant.
- TPUs: only through `--compute colab` or `gcp`, as today.
- Colab: unchanged; Colab cannot run Docker images, so the notebook-and-bundle hand-off stays.

## 10. Versioning and publishing

- Image tags follow the repo: `:<git short SHA>` for every build, and `:vX.Y` for releases. `:latest` points to the
  newest release.
- The report's *Provenance* section records the image tag when the audit ran in Docker.
- Built and pushed by a GitHub Action on release, to GitHub Container Registry, for amd64 and arm64.
- The `claude` and uv versions are pinned in the Dockerfile and raised on purpose, with a test run.

## 11. Files to add

| File | Content |
|---|---|
| `Dockerfile` | the image in section 3 |
| `.dockerignore` | `papers/`, `.git`, logs, data |
| `docker-audit.sh` | the wrapper in section 4: mounts, environment, `--gpus`, `--ssh-key`, rewriting local paths |
| `README.md` | a short *Run in Docker* section; one line in step 1 of the guide; the Mac GPU note in step 4 |
| `.github/workflows/image.yml` | build and push (phase 2) |

`audit.sh` needs at most one change: read the image tag from an environment variable and pass it to the report.

## 12. Phases

1. **Local image, CPU.** Dockerfile, wrapper, README section. Test: L0/L1 on one example paper; DC L2 quick mode on
   CPU on a Mac; a `--resume` after a closed session; files in `papers/` owned by the host user on Linux.
2. **NVIDIA GPU and publishing.** `--gpus` detection, `-cuda-devel` variant, GitHub Action, image tag in the report.
   Test: the bilevel L2 smoke test on a Linux NVIDIA machine.
3. **Cloud runner (model A).** RunPod template from the image; shorten `compute/runpod.md`. Test: one RunPod run
   end to end, cost recorded.

## 13. Open questions

Decided (2026-12-13):
- **Credentials:** support both an API key and a Claude subscription. A separate, spending-capped API key is the
  safest choice. The subscription works through `claude setup-token` and `CLAUDE_CODE_OAUTH_TOKEN` (confirmed in
  the CLI, 2026-12-13). See section 5.
- **Mount:** all of `papers/` for L0, L1 and `--report-only`; only `papers/<id>/` for L2 and L3. See section 6.
- **Registry:** GitHub Container Registry under the repo owner, public (`ghcr.io/skhabiri/paper-audit`).

Still open:
1. Should the agent be allowed to install system packages inside the container (it runs as non-root, so this needs
   `sudo` in the image), or should it stop and ask for a derived image?
2. Is the Windows (WSL 2 backend) GPU path worth testing before it is documented?
