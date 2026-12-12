# Compute target: gcp (Google Cloud GPU VMs and TPU VMs)

- **Needs:** the `gcloud` CLI signed in (`gcloud auth list`), a project with billing, and GPU or TPU quota in the
  zone (check "IAM & Admin > Quotas").
- **GPU to machine type:** T4 = n1 + `--accelerator type=nvidia-tesla-t4`, L4 = g2-standard-*, A100 40GB =
  a2-highgpu-*, A100 80GB = a2-ultragpu-*, H100 = a3-highgpu-*. Spot VMs are cheaper but can be preempted.
- **TPU:** `gcloud compute tpus tpu-vm create <name> --zone <zone> --accelerator-type <e.g. v5litepod-8>
  --version <runtime>`. Only for JAX, TensorFlow or PyTorch/XLA code; CUDA-only code does not run on TPUs.
- **Start:** propose the create command (image with the NVIDIA driver, e.g. a Deep Learning VM image; machine type;
  disk; zone) with the hourly price, and run it only after my OK. Or I create it in the console.
- **Run:** `gcloud compute ssh <name> --zone <zone>` and `gcloud compute scp` (TPU: `gcloud compute tpus tpu-vm ssh`
  / `scp`), otherwise as in `compute/ssh.md`.
- **Stop:** `gcloud compute instances delete` / `gcloud compute tpus tpu-vm delete` after the results are back;
  a stopped VM still bills for its disk.
