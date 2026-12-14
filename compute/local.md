# Compute target: local (this machine)

- Check what is available: `nvidia-smi` (NVIDIA GPU), `python -c "import torch; print(torch.backends.mps.is_available())"`
  inside the paper's uv project (Apple GPU), otherwise CPU only. Save the output to `logs/hardware_local_<UTC time>.txt`.
- Run `bash work/run.sh quick` with full logs. Long runs go in the background with their log file, not in the chat.
- Apple GPUs (MPS) do not run CUDA code or float64 on the GPU; results may differ slightly from CUDA. Before relying
  on MPS, run one seed on both CPU and MPS and compare; name the device in the level file.
- **Memory:** check the memory limit (`free -g`; in a container also `/sys/fs/cgroup/memory.max`) and measure one
  job's peak memory before running several at once (see the unattended rules, "Memory before parallelism"). In
  Docker Desktop the container gets only the memory set in Docker's settings, often far less than the Mac has.
- If the work needs a GPU this machine does not have, stop after the quick run and propose a cloud target.
