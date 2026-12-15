# Compute: rules for every target

These apply to L2 and L3 wherever they run. The target's own runbook (`compute/<target>.md`) says how.

1. **Check the fit first.** Compare L1's "For L2" needs (GPU memory, framework, CUDA version, data size, run time)
   with the chosen target and GPU. Say plainly if they do not fit (for example, CUDA-only code on a TPU, a 40 GB
   model on a 16 GB GPU) and propose an alternative. If the claim is about speed or a time budget, say how a GPU
   different from the paper's affects the comparison.
   The GPU request may include a count ("2x A100 80GB"); without one, propose a count from L1's needs. Without
   any GPU request, propose type, count, price and total, and wait for my OK.
2. **Nothing paid starts without my OK.** Before creating, starting or resizing anything that costs money, show:
   target, GPU model and count, price per hour, estimated hours, estimated total, and how it will be stopped. Wait
   for a clear yes. Prefer that I start the machine myself when the runbook allows it. In an unattended run
   (`--unattended`) nobody can say yes: the approved `brief.md` is the only permission. Its money cap for
   compute is $0, so nothing paid starts, except on target `lor`: there the cap is the human's approved amount,
   machines start only through `compute/lor-guard.sh` (cap check, machine lifetime). Lor shows no approval card
   for machines started from the human's own `lor login`, so the guard and the expiry time are the limits.
3. **Bound the spend.** Set a maximum runtime or auto-stop where the target supports it. Never leave a machine
   running when the work is done: stop or delete it, check that billing stopped, and record the final cost.
4. **One entry point everywhere.** The same `work/run.sh [quick|full]` runs locally and remotely. Ship a bundle
   (`work/`, the needed parts of `code/`, small data or a download script, the uv lock) with a sha256 checksum, and
   check the checksum on the remote side.
5. **Record the hardware.** Save `nvidia-smi` (or the TPU / CPU equivalent), the driver and CUDA versions and the
   Python package versions to `logs/hardware_<target>_<UTC time>.txt`. Put the GPU model in the level file.
6. **Logs and results come back.** Every remote run writes full stdout/stderr to `logs/` inside the bundle; bring
   `logs/` and `results/` back into `papers/<id>/` and check them before reporting any number. Failed runs too.
7. **No secrets in bundles or logs.** Tokens (Hugging Face, cloud keys) go in the target's secret store or an
   environment variable set on the remote side, never in files that are copied or saved.
