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
