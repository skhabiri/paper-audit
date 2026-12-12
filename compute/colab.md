# Compute target: colab (Google Colab, GPU or TPU)

Colab has no command line access from here, so the run is a hand-off: you build a notebook and a bundle, I run them
in the browser, and I bring the results back.

- **Runtime types:** T4 GPU (free tier), L4 / A100 / H100 GPU (paid plans or compute units), TPU (v5e or v2-8,
  depending on what Colab offers). The exact list changes; I check it under Runtime > Change runtime type.
- **TPU:** only for code written for JAX, TensorFlow or PyTorch/XLA. CUDA-only PyTorch code does not run on a TPU;
  say so instead of porting it unless I agree to a port, which then counts as our own code in `work/`.
- **Build** `work/colab/bundle.tar.gz` (with its sha256) and `work/colab/run_colab.ipynb` with these cells:
  1. Record the hardware (`nvidia-smi` or the TPU info) into `logs/hardware_colab_<UTC time>.txt`.
  2. Upload the bundle (`google.colab.files.upload()`) or read it from Google Drive; check the sha256; unpack.
  3. Install uv and run `bash work/run.sh <mode> 2>&1 | tee logs/run_colab_<UTC time>.log`.
  4. Pack `logs/` and `results/` into `colab_results.tar.gz` and download it (`files.download`).
- **Limits:** sessions disconnect when idle and end after some hours (shorter on the free tier). Keep each run
  under the limit, write checkpoints, and make `run.sh` resume from them.
- **Back here:** tell me where to put `colab_results.tar.gz` (normally `papers/<id>/`); unpack it into
  `papers/<id>/` and check the logs before using any number.
