#!/usr/bin/env bash
# One entry point, local and remote (compute/common.md rule 4).
#   bash work/run.sh quick   # every C1 config at N=2^10..2^11, M=125 (~2 min): API + CUDA check
#   bash work/run.sh c2      # Fig. 1 scaling on one GPU, M in {125,250,500,1000}   (<= 50 min + install)
#   bash work/run.sh c1      # Fig. 2 ablation at M=1000                            (<= 50 min + install)
#   bash work/run.sh c3      # App. D correctness, CPU (run locally on the Mac)
# Each stage appends per-point results to results/<stage>.jsonl and resumes from it.
# Call from papers/<id>/ (or the unpacked bundle root); the caller tees the output into logs/.
set -euo pipefail
MODE="${1:-quick}"
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$HERE")"
mkdir -p "$ROOT/logs" "$ROOT/results"
cd "$HERE"
uv sync --frozen
uv run python -c "import torch,sys; print('python', sys.version.split()[0], 'torch', torch.__version__, 'cuda', torch.version.cuda, 'gpu', torch.cuda.get_device_name() if torch.cuda.is_available() else None)"
case "$MODE" in
  quick) uv run python gpu_bench.py quick --out "$ROOT/results" --budget 600 ;;
  c2)    uv run python gpu_bench.py c2    --out "$ROOT/results" --budget 3000 --cap 60 ;;
  c1)    uv run python gpu_bench.py c1    --out "$ROOT/results" --budget 3000 --cap 30 ;;
  c3)    uv run python c3_correctness.py "$ROOT/results/c3/raw" ;;
  *) echo "unknown mode $MODE"; exit 2 ;;
esac
