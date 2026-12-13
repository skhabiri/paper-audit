# Compute target: runpod (RunPod GPU pods)

- **Start:** I start the pod in the RunPod console (GPU model, count, a PyTorch/CUDA template, disk size), or you
  propose a `runpodctl create pod ...` command with the GPU type, image and price and run it only after my OK
  (check `runpodctl --help` for the current flags). Community Cloud is cheaper; Secure Cloud is more reliable.
- **GPU names** look like "NVIDIA A100 80GB PCIe", "NVIDIA H100 80GB HBM3", "NVIDIA RTX A6000", "NVIDIA L40S".
- **Connect:** the pod's Connect panel gives an SSH command (`ssh root@<ip> -p <port> -i <key>`). Put it in
  `~/.ssh/config` as a host and then follow `compute/ssh.md`. `runpodctl send` / `receive` also move files.
- **Storage:** the container disk is lost when the pod is removed; keep results on the volume (`/workspace`) and
  bring them back before stopping.
- **Stop:** `runpodctl stop pod <id>` stops GPU billing but a volume still costs a little; `runpodctl remove pod <id>`
  deletes everything. Ask me which, after the results are back.

## Lessons from the bilevel L2 and L3 runs (H100 PCIe, Community Cloud, 2026-12)
- **SSH:** use the Connect panel's "SSH over exposed TCP" command (`ssh root@<ip> -p <port> -i <key>`), not the
  `ssh.runpod.io` proxy command: the proxy has no scp/rsync. The panel always shows `-i ~/.ssh/id_ed25519`; replace it
  with the key whose public half is in RunPod's Settings → SSH Public Keys. If SSH is refused, the key was not saved
  before the pod was deployed: add it and restart the pod.
- **Template:** any PyTorch/CUDA template works when the run installs its own locked environment (`uv sync --frozen`).
  The template only needs a driver new enough for the CUDA build in the lockfile, and SSH on exposed TCP port 22.
- **Capacity:** a GPU type can be out of capacity in Community Cloud; check again later or pick another type, and
  record the change as a hardware deviation.
- **Auto-stop guard:** start it on the pod before the first run, and count the pod's start-up time inside the limit
  (the clock starts at deploy, not at first login). The pod's own key (`RUNPOD_API_KEY` in PID 1's environment, not in
  the SSH shell) was refused for `runpodctl get pod` (`Unauthorized`), but `runpodctl remove pod <id>` with it worked.
  So a refused read-only check does not mean the guard cannot stop the pod.
- **Syncing results back to a Mac:** macOS ships rsync 2.6.9, which rejects two remote sources in one call. Use one
  rsync per folder, and run long sync loops as a script file. Stop the loop once the pod is removed.
- **Run detached:** start long runs on the pod with `nohup` (or tmux) so they survive a dropped SSH connection.
- **Speed:** a shared Community host can run small, launch-bound models several times slower per step than the paper
  reports, even on the same GPU type. Record steps per second, not only wall-clock results.
- **Cost:** the RunPod console shows the final charge; the pod itself cannot see time before first login. Remove the
  pod, not only stop it, when nothing on it is needed: a stopped pod still bills for its disk.
