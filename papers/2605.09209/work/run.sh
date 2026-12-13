#!/usr/bin/env bash
# One entry point for L2 of 2605.09209 (C1, MNIST data hyper-cleaning, HG-baseline vs HG-MS).
#   bash work/run.sh hardware             save the hardware / package record to logs/
#   bash work/run.sh quick [cpu|cuda]     smoke test: rho=0.4, 5 s budget, 1 run (CPU dry run on the Mac)
#   bash work/run.sh anchor RHO OITERS    one anchor: 60 s budget, 5 runs, HG-only, --outer-iterations OITERS
#   bash work/run.sh full                 hardware + the four anchors (rho 0.4/0.6 x outer-iterations 1000/30000), one at a time
# The authors' code in code/ is run unchanged. The command is rebuilt from the paper (no launcher exists for
# rho=0.4/0.6, 60 s); the flags mirror code/data_hyper_cleaning/run_data_hyper_cleaning_rho0p8_time120_inv50_all_gpu_r5.sbatch
# except rho, budget, the HG-MS cosine schedule (paper: "cosine schedule to 0.01") and --only-hg.
# Every run tees full output to logs/; CSVs go to results/<name>/.
set -euo pipefail
P="$(cd "$(dirname "$0")/.." && pwd)"
W="$P/work"; L="$P/logs"; R="$P/results"
CODE="$P/code/data_hyper_cleaning/code/run_all_algorithms.py"
mkdir -p "$L" "$R"
ts() { date -u +%Y%m%dT%H%M%SZ; }
export PYTHONUNBUFFERED=1 MPLBACKEND=Agg
# cwd = work/, so the authors' prepare_datasets finds ./data/MNIST/raw and does not download (TLS checks off in their code)
py() { (cd "$W" && uv run --frozen python "$@"); }

check_data() {
  (cd "$W/data/MNIST/raw" && shasum -a 256 -c "$W/data/MNIST_sha256.txt") || { echo "MNIST checksum FAILED"; exit 3; }
}

hardware() {
  f="$L/hardware_${1:-local}_$(ts).txt"
  {
    echo "## date"; date -u
    echo "## uname"; uname -a
    echo "## cpu"; (lscpu 2>/dev/null || sysctl -n machdep.cpu.brand_string hw.ncpu hw.memsize) || true
    echo "## nvidia-smi"; (nvidia-smi 2>&1 || echo "no nvidia-smi")
    echo "## python packages"
    py -c "import sys,torch,torchvision,numpy,pandas;print(sys.version);print('torch',torch.__version__,'cuda build',torch.version.cuda,'torchvision',torchvision.__version__,'numpy',numpy.__version__,'pandas',pandas.__version__);print('cuda available',torch.cuda.is_available());print('device',torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'cpu')"
    (cd "$W" && uv pip freeze 2>/dev/null || true)
  } 2>&1 | tee "$f"
}

# run_one NAME DEVICE RHO BUDGET RUNS OITERS
run_one() {
  local name="$1" dev="$2" rho="$3" budget="$4" runs="$5" oit="$6"
  local out="$R/$name"; mkdir -p "$out"
  local req=0; [ "$dev" = cuda ] && req=1
  echo "== $name: device=$dev rho=$rho budget=${budget}s runs=$runs outer_iterations=$oit  $(date -u)"
  HYPERGRAD_DEVICE="$dev" HYPERGRAD_REQUIRE_CUDA="$req" py "$CODE" \
    --plots-dir "$out" \
    --only-hg \
    --pollute-rate "$rho" \
    --time-budget-seconds "$budget" \
    --time-grid-seconds 1.0 \
    --outer-iterations "$oit" \
    --runs "$runs" \
    --hg-inner-steps 20 \
    --hg-inner-lr 0.005 \
    --hg-lr-x 0.1 \
    --hgms-lr-x 0.1 \
    --hgms-lr-x-schedule cosine \
    --hgms-lr-x-final 0.01 \
    2>&1 | tee "$L/${name}_$(ts).log"
}

tag() { echo "$1" | tr . p; }

case "${1:-quick}" in
  hardware) hardware "${2:-local}" ;;
  quick)
    dev="${2:-cpu}"; check_data
    run_one "L2_smoke_${dev}" "$dev" 0.4 5 1 1000
    ;;
  anchor)
    rho="$2"; oit="$3"; check_data
    run_one "L2_rho$(tag "$rho")_oi${oit}" cuda "$rho" 60 5 "$oit"
    ;;
  full)
    check_data; hardware runpod
    for oit in 1000 30000; do for rho in 0.4 0.6; do
      bash "$0" anchor "$rho" "$oit"
    done; done
    ;;
  *) echo "unknown mode $1"; exit 2 ;;
esac
