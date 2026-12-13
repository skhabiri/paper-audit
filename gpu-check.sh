#!/usr/bin/env bash
# Check that a GPU is usable from inside the paper-audit image: driver, then PyTorch with CUDA.
#   gpu-check          run the check and exit
#   gpu-check --wait   run the check, then keep the container alive (for cloud pods: read the logs, then remove the pod)
# Installs torch 2.7.1 for CUDA 12.6 (works with NVIDIA drivers from about 525 on) in a throwaway uv project.
set -uo pipefail
echo "=== gpu-check $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "--- nvidia-smi"
if command -v nvidia-smi >/dev/null; then
  nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv || echo "nvidia-smi failed"
else
  echo "nvidia-smi not found: no NVIDIA GPU passed into this container"
fi
echo "--- PyTorch"
dir=$(mktemp -d)
(
  cd "$dir" && uv init -q --bare --python 3.12 . && uv python pin -q 3.12 \
  && uv add -q "torch==2.7.1" numpy --index https://download.pytorch.org/whl/cu126 \
  && uv run -q python - <<'EOF'
import torch
print("torch", torch.__version__, "| built for CUDA", torch.version.cuda)
ok = torch.cuda.is_available()
print("CUDA available:", ok)
if ok:
    print("device:", torch.cuda.get_device_name(0))
    x = torch.randn(4096, 4096, device="cuda")
    torch.cuda.synchronize()
    print("matmul on GPU ok, checksum", float((x @ x).abs().mean()))
EOF
) || echo "PyTorch step failed"
rm -rf "$dir"
echo "=== gpu-check done"
if [[ ${1:-} == --wait ]]; then
  echo "Waiting so the logs can be read. Remove the pod (or stop the container) when done."
  exec sleep infinity
fi
