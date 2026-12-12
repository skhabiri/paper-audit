# Compute target: ssh (any machine you have already started)

For a lab server, a university cluster login node, Lambda, Vast.ai, a cloud VM you created yourself, or a RunPod /
AWS / Azure / GCP machine you started in its web console. The host is `--host`, a name from `~/.ssh/config`.

- Check access: `ssh -o BatchMode=yes <host> 'nvidia-smi; df -h ~; uname -a'` and save the output as the hardware
  record. If it asks for a password or fails, stop and tell me; do not handle passwords.
- Send the bundle: `rsync -az work/bundle.tar.gz <host>:audit/` (or `scp`), then unpack and check the sha256.
- Install uv on the remote side if missing (`curl -LsSf https://astral.sh/uv/install.sh | sh`), then run
  `bash work/run.sh <mode>` inside `tmux` or with `nohup`, so a dropped connection does not kill the run.
- Bring back `logs/` and `results/` with `rsync -az <host>:audit/<paper>/{logs,results} papers/<id>/`.
- Slurm clusters: write an `sbatch` script that calls `work/run.sh`, with `--gres=gpu:<n>` and `--time`; submit it
  only after my OK; poll with `squeue -u $USER` at long intervals.
- The machine's cost is outside this tool: remind me to stop it if it is a paid cloud machine.
