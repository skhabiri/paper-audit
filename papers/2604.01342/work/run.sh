#!/usr/bin/env bash
# One entry point, local and remote (compute/common.md rule 4).
#   bash work/run.sh quick   # every C1 config at N=2^10..2^11, M=125 (~2 min): API + CUDA check
#   bash work/run.sh c2      # Fig. 1 scaling on one GPU, M in {125,250,500,1000}   (<= 50 min + install)
#   bash work/run.sh c1      # Fig. 2 ablation at M=1000                            (<= 50 min + install)
#   bash work/run.sh c3      # App. D correctness, CPU (run locally on the Mac)
#   bash work/run.sh l3-quick  # L3 C3 smoke run: gate + seed 0, N=1e2..1e5 (~10 min, CPU)
#   bash work/run.sh l3-full   # L3 C3 verdict run: gate + seeds 0-4, N=1e2..1e5, then N=1e6 seed 0 if < 90 min
#   L3 writes results/<UTC time>_<mode>/VERDICT.txt (rule: L3_test.md)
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
  l3-quick|l3-full)
    START=$(date +%s)
    OUT="$ROOT/results/$(date -u +%Y%m%dT%H%M%SZ)_$MODE"
    mkdir -p "$OUT"
    HW="$ROOT/logs/hardware_local_$(date -u +%Y%m%dT%H%M%SZ).txt"
    { uname -a; sysctl -n machdep.cpu.brand_string hw.ncpu hw.memsize 2>/dev/null || lscpu; sw_vers 2>/dev/null || true;
      uv run python -c "import torch,numpy,numba,sys; print('python',sys.version.split()[0],'torch',torch.__version__,'numpy',numpy.__version__,'numba',numba.__version__,'mps',torch.backends.mps.is_available())"; } > "$HW" 2>&1
    echo "results: $OUT   hardware: $HW"
    uv run python l3_old.py "$OUT" --gate || { echo "GATE FAILED: stopping"; uv run python l3_verdict.py "$OUT"; exit 3; }
    if [ "$MODE" = l3-quick ]; then SEEDS="0"; else SEEDS="0 1 2 3 4"; fi
    uv run python l3_old.py "$OUT" --seeds $SEEDS --Ns 100 1000 10000 100000
    uv run python l3_new.py "$OUT"
    ELAPSED=$(( $(date +%s) - START ))
    if [ "$MODE" = l3-full ] && [ "$ELAPSED" -lt 5400 ]; then
      echo "elapsed ${ELAPSED}s < 5400s: running N=1e6 seed 0"
      uv run python l3_old.py "$OUT" --seeds 0 --Ns 1000000
      uv run python l3_new.py "$OUT"
    elif [ "$MODE" = l3-full ]; then
      echo "elapsed ${ELAPSED}s >= 5400s: N=1e6 not run (rule: only if under 90 min)"
    fi
    uv run python l3_verdict.py "$OUT"
    rm -rf "$OUT/stage"  # regenerable data + per-epoch params (gen.py is deterministic given the seed)
    echo "total ${SECONDS}s" ;;
  *) echo "unknown mode $MODE"; exit 2 ;;
esac
