#!/usr/bin/env bash
# One entry point for L2 runs of 2604.17560.
#   bash work/run.sh quick              hardware record + timing probes (CIFAR 2 epochs cpu/mps, SDL 20 iters)
#   bash work/run.sh sdl                A2: synthetic SDL, data seeds 0,1,2
#   bash work/run.sh cifar [dev] [seeds] A1: CIFAR10 bs4096, 10 seeds (default cpu, 0-9)
#   bash work/run.sh fashion [dev]      A4: FashionMNIST at paper-text settings, seeds 0-2
#   bash work/run.sh full               sdl, cifar, fashion
#   bash work/run.sh l3-quick           L3 C4: tuned plain SGD vs SBDC (L2 runs), 1 tuning seed, final seeds 0-2 (indicative)
#   bash work/run.sh l3-full            L3 C4: same, tuning seeds 100,101, final seeds 0-9 (the verdict run)
#     both write results/<UTC time>_<mode>/VERDICT.txt; rule in L3_test.md
# Run from anywhere; every run tees full output to papers/2604.17560/logs/.
set -euo pipefail
P="$(cd "$(dirname "$0")/.." && pwd)"
W="$P/work"; L="$P/logs"; R="$P/results"
mkdir -p "$L" "$R"
ts() { date -u +%Y%m%dT%H%M%SZ; }
py() { (cd "$W" && PYTHONUNBUFFERED=1 uv run --frozen python "$@"); }  # unbuffered so logs fill live (added after the L2 runs)

hardware() {
  f="$L/hardware_local_$(ts).txt"
  {
    echo "## sysctl"; sysctl -n machdep.cpu.brand_string hw.ncpu hw.memsize
    echo "## sw_vers"; sw_vers
    echo "## nvidia-smi"; (nvidia-smi 2>&1 || true)
    echo "## python packages"
    (cd "$W" && uv run --frozen python -c "import sys,torch,torchvision,numpy,pandas;print(sys.version);print('torch',torch.__version__,'torchvision',torchvision.__version__,'numpy',numpy.__version__,'pandas',pandas.__version__);print('mps available',torch.backends.mps.is_available());print('threads',torch.get_num_threads())")
    (cd "$W" && uv pip freeze 2>/dev/null || true)
  } 2>&1 | tee "$f"
}

case "${1:-quick}" in
  quick)
    hardware
    for dev in cpu mps; do
      py nn_run.py --dataset cifar10 --seeds 0 --epochs 2 --device "$dev" \
        --out "$R/probe_cifar_$dev" 2>&1 | tee "$L/L2_probe_cifar_${dev}_$(ts).log" \
        || echo "probe on $dev failed (see log); continuing"
    done
    py sdl_run.py --seed 0 --max-iter 20 --out "$R/probe_sdl" 2>&1 | tee "$L/L2_probe_sdl_$(ts).log"
    ;;
  sdl)
    for s in 0 1 2; do
      py sdl_run.py --seed "$s" --out "$R/sdl_synthetic" 2>&1 | tee "$L/L2_sdl_seed${s}_$(ts).log"
    done
    ;;
  cifar)
    dev="${2:-cpu}"; seeds="${3:-0-9}"
    py nn_run.py --dataset cifar10 --batch-size 4096 --seeds "$seeds" --device "$dev" \
      --out "$R/cifar10_bs4096_$dev" 2>&1 | tee "$L/L2_cifar_bs4096_${dev}_seeds${seeds}_$(ts).log"
    ;;
  fashion)
    dev="${2:-cpu}"
    py nn_run.py --dataset fashionmnist --batch-size 4096 --seeds 0-2 --paper-fashion --device "$dev" \
      --out "$R/fashion_bs4096_paperText_$dev" 2>&1 | tee "$L/L2_fashion_bs4096_${dev}_$(ts).log"
    ;;
  full)
    bash "$0" sdl; bash "$0" cifar; bash "$0" fashion
    ;;
  l3-quick|l3-full)
    m="${1#l3-}"; t="$(ts)"; o="$R/${t}_${m}"
    if [ "$m" = quick ]; then a=(--tune-seeds 100 --final-seeds 0-2); else a=(--tune-seeds 100,101 --final-seeds 0-9); fi
    hardware > /dev/null
    py l3_c4_sgd.py --out "$o" --mode-name "$m" "${a[@]}" 2>&1 | tee "$L/L3_c4_${m}_${t}.log"
    ;;
  *) echo "unknown mode $1"; exit 1;;
esac
