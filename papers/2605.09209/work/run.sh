#!/usr/bin/env bash
# One entry point for 2605.09209 (C1, MNIST data hyper-cleaning, HG-baseline vs HG-MS).
# L3 (matched outer steps, rule in L3_test.md):
#   bash work/run.sh quick [cpu|cuda] [STEPS]  dry run: rho 0.4/0.6 x seeds 2424-2425, STEPS (default 3) outer steps
#   bash work/run.sh full                      hardware + rho 0.4/0.6 x seeds 2424-2428, 300 outer steps, 10 jobs in parallel
#   bash work/run.sh timing [STEPS]            the full job layout (10 parallel CUDA jobs) at STEPS (default 5) steps, to time it
#   All write results/<UTC time>_<mode>/VERDICT.txt (work/l3_verdict.py).
# L2 (kept, renamed 2026-12-13; was quick/full):
#   bash work/run.sh hardware             save the hardware / package record to logs/
#   bash work/run.sh l2-quick [cpu|cuda]  smoke test: rho=0.4, 5 s budget, 1 run
#   bash work/run.sh anchor RHO OITERS    one anchor: 60 s budget, 5 runs, HG-only, --outer-iterations OITERS
#   bash work/run.sh l2-full              hardware + the four anchors (rho 0.4/0.6 x outer-iterations 1000/30000), one at a time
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

# L3: one (rho, seed) job at a fixed number of outer steps, no wall-clock limit. Same flags as L2 otherwise.
# l3_one OUTDIR LOGPREFIX DEVICE RHO SEED STEPS
l3_one() {
  local out="$1/rho$(tag "$4")_s$5" dev="$3" rho="$4" seed="$5" steps="$6"
  local req=0; [ "$dev" = cuda ] && req=1
  mkdir -p "$out"
  echo "== L3 rho=$rho seed=$seed steps=$steps device=$dev  $(date -u)"
  HYPERGRAD_DEVICE="$dev" HYPERGRAD_REQUIRE_CUDA="$req" py "$CODE" \
    --plots-dir "$out" --only-hg --pollute-rate "$rho" \
    --outer-iterations "$steps" --runs 1 --seed-offset $((seed - 2424)) \
    --hg-inner-steps 20 --hg-inner-lr 0.005 --hg-lr-x 0.1 \
    --hgms-lr-x 0.1 --hgms-lr-x-schedule cosine --hgms-lr-x-final 0.01 \
    > "$L/${2}_rho$(tag "$rho")_s${seed}_$(ts).log" 2>&1 && rc=0 || rc=$?
  echo "== done rho=$rho seed=$seed exit=$rc  $(date -u)"
  return $rc
}

# l3 MODE DEVICE STEPS SEEDS...
l3() {
  local mode="$1" dev="$2" steps="$3"; shift 3
  local rd="$R/$(ts)_${mode}"; mkdir -p "$rd"
  echo "L3 $mode: device=$dev steps=$steps seeds=$* -> $rd" | tee "$rd/RUN_INFO.txt"
  local pids=()
  for rho in 0.4 0.6; do for seed in "$@"; do
    l3_one "$rd" "L3_${mode}" "$dev" "$rho" "$seed" "$steps" &
    pids+=($!)
  done; done
  local fail=0; for p in "${pids[@]}"; do wait "$p" || fail=1; done
  echo "jobs finished, any failure=$fail  $(date -u)" | tee -a "$rd/RUN_INFO.txt"
  py "$W/l3_verdict.py" "$rd" "$steps" "$mode" 2>&1 | tee "$L/L3_${mode}_verdict_$(ts).log"
}

case "${1:-quick}" in
  hardware) hardware "${2:-local}" ;;
  quick)
    check_data
    l3 quick "${2:-cpu}" "${3:-3}" 2424 2425
    ;;
  full)
    check_data; hardware runpod
    l3 full cuda 300 2424 2425 2426 2427 2428
    ;;
  timing)
    check_data
    l3 timing cuda "${2:-5}" 2424 2425 2426 2427 2428
    ;;
  l2-quick)
    dev="${2:-cpu}"; check_data
    run_one "L2_smoke_${dev}" "$dev" 0.4 5 1 1000
    ;;
  anchor)
    rho="$2"; oit="$3"; check_data
    run_one "L2_rho$(tag "$rho")_oi${oit}" cuda "$rho" 60 5 "$oit"
    ;;
  l2-full)
    check_data; hardware runpod
    for oit in 1000 30000; do for rho in 0.4 0.6; do
      bash "$0" anchor "$rho" "$oit"
    done; done
    ;;
  *) echo "unknown mode $1"; exit 2 ;;
esac
