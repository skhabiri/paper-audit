#!/usr/bin/env bash
# L2 entry point for 2605.04230 (C1: ResNet-18 / CIFAR-100, SGDM vs SGDM+LLQR E-KFAC NGD).
#   run.sh setup          uv sync --frozen, download CIFAR-100 via TFDS once, record hardware and data checksums
#   run.sh quick          smoke: both arms init_key=0, 3 epochs, eval every 500; one at a time, then the wave layout
#   run.sh full [8]       the 200-epoch wave (10 runs; "8" drops seed 4 of both arms, one run per GPU)
# Layout: this file lives in <B>/work/; the authors' code (git archive of the pinned commit) in <B>/code/.
# Logs go to <B>/logs/, results to <B>/results/. Finished runs (log has "Training complete!") are skipped.
set -uo pipefail
W=$(cd "$(dirname "$0")" && pwd); B=$(dirname "$W"); CODE=$B/code
export PATH=/usr/local/bin:$HOME/.local/bin:$PATH
export TFDS_DATA_DIR=$B/data/tfds UV_PROJECT_ENVIRONMENT=$W/.venv
mkdir -p "$B/logs" "$B/results" "$TFDS_DATA_DIR"
ts() { date -u +%Y%m%dT%H%M%SZ; }
PY=(uv run --project "$W" --frozen --no-sync python)

LLQR_ARGS="experiment=resnet18-cifar100 sam_mode=null use_preconditioner=true block_structure=e-kfac divergence=ngd ema_decay=0.95 precond_steps=25 precond_lr=0.005 update_preconditioner_every=500 warm_start_precond=false weight_decay=1e-3"
SGDM_ARGS="experiment=resnet18-cifar100 sam_mode=null use_preconditioner=false block_structure=diagonal weight_decay=1e-3"
SMOKE_ARGS="total_epochs=3 test_eval_freq=500 lr_scheduler.t_max=3"   # t_max must follow total_epochs (cycle=True trap)

monitor() {  # host memory, load and GPU use every 60 s
  while true; do
    echo "=== $(date -u +%FT%TZ)"; free -m | sed -n 2p; cat /proc/loadavg
    nvidia-smi --query-gpu=index,utilization.gpu,memory.used --format=csv,noheader
    sleep 60
  done
}

# run_one <tag> <arm> <seed> <gpu> <memfrac|-> <extra args>
run_one() {
  local tag=$1 arm=$2 seed=$3 gpu=$4 mf=$5 extra=$6 name="${1}_${2}_s${3}" args try log rd
  if grep -l "Training complete! Total Time" "$B"/logs/"${name}"_*.log > /dev/null 2>&1; then
    echo "$(date -u +%FT%TZ) skip $name (finished log exists)"; return 0; fi
  [[ $arm == llqr ]] && args=$LLQR_ARGS || args=$SGDM_ARGS
  for try in 1 2; do
    log=$B/logs/${name}_$(ts).log; rd=$B/results/runs/${name}_try${try}; mkdir -p "$rd/aim"
    (cd "$rd/aim" && uv run --project "$W" --frozen --no-sync aim init > /dev/null 2>&1 || true)   # brief: aim init allowed
    echo "$(date -u +%FT%TZ) start $name gpu=$gpu memfrac=$mf try=$try log=$log"
    {
      echo "CMD: CUDA_VISIBLE_DEVICES=$gpu XLA_PYTHON_CLIENT_MEM_FRACTION=$mf python code/run.py $args $extra init_key=$seed"
      cd "$rd"
      if [[ $mf == - ]]; then env CUDA_VISIBLE_DEVICES=$gpu /usr/bin/time -v "${PY[@]}" "$CODE/run.py" $args $extra \
          init_key=$seed logging.aim_repo="$rd/aim" hydra.run.dir="$rd/hydra"
      else env CUDA_VISIBLE_DEVICES=$gpu XLA_PYTHON_CLIENT_MEM_FRACTION=$mf /usr/bin/time -v "${PY[@]}" "$CODE/run.py" $args \
          $extra init_key=$seed logging.aim_repo="$rd/aim" hydra.run.dir="$rd/hydra"; fi
      echo "EXIT_CODE=$?"
    } > "$log" 2>&1
    local rc; rc=$(sed -n 's/^EXIT_CODE=//p' "$log" | tail -1)
    echo "$(date -u +%FT%TZ) end $name rc=$rc"
    if [[ $rc == 0 ]] || grep -q Traceback "$log"; then return 0; fi
    echo "$(date -u +%FT%TZ) $name died without a Python error (rc=$rc); retry once (brief: allowed)"
  done
}

case ${1:-} in
  setup)
    log=$B/logs/setup_$(ts).log
    {
      set -x
      cd "$W" && uv sync --frozen && echo UV_SYNC_OK
      "${PY[@]}" -c "import tensorflow_datasets as tfds; [print(s, tfds.load('cifar100', split=s).cardinality().numpy()) for s in ('train','test')]"
      find "$TFDS_DATA_DIR" -type f \( -name '*.tar.gz' -o -name '*tfrecord*' -o -name '*.json' \) -exec sha256sum {} \;
      set +x
    } > "$log" 2>&1
    hw=$B/logs/hardware_lor_$(ts).txt
    {
      nvidia-smi; nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv
      nproc; free -g; grep -m1 'model name' /proc/cpuinfo; uname -a; cat /sys/fs/cgroup/memory.max 2>/dev/null
      "${PY[@]}" -c "import jax, jaxlib, sys; print(sys.version); print(jax.__version__, jaxlib.__version__); print(jax.devices()); jax.print_environment_info()"
      uv pip list --project "$W" 2>/dev/null || (cd "$W" && uv pip list)
    } > "$hw" 2>&1
    grep -E 'UV_SYNC_OK|^(train|test) ' "$log"; echo "setup log: $log"; echo "hardware: $hw"; echo EXIT_CODE=0 ;;
  quick)
    monitor > "$B/logs/monitor_quick_$(ts).log" 2>&1 & MON=$!
    # phase A: one at a time, alone on GPU 0 (peak RSS from /usr/bin/time -v)
    run_one smokeA llqr 0 0 - "$SMOKE_ARGS"
    run_one smokeA sgdm 0 0 - "$SMOKE_ARGS"
    # phase B: the full-wave layout (10 processes) at smoke length, to measure contention and the shared-GPU slowdown
    for s in 0 1 2 3 4; do run_one smokeB llqr $s $s - "$SMOKE_ARGS" & done
    run_one smokeB sgdm 0 5 - "$SMOKE_ARGS" &
    run_one smokeB sgdm 1 6 0.45 "$SMOKE_ARGS" & run_one smokeB sgdm 3 6 0.45 "$SMOKE_ARGS" &
    run_one smokeB sgdm 2 7 0.45 "$SMOKE_ARGS" & run_one smokeB sgdm 4 7 0.45 "$SMOKE_ARGS" &
    wait $(jobs -p | grep -v "^$MON$"); kill $MON; echo EXIT_CODE=0 ;;
  full)
    monitor > "$B/logs/monitor_full_$(ts).log" 2>&1 & MON=$!
    if [[ ${2:-10} == 8 ]]; then
      for s in 0 1 2 3; do run_one c1 llqr $s $s - "" & done
      for s in 0 1 2 3; do run_one c1 sgdm $s $((s + 4)) - "" & done
    else
      for s in 0 1 2 3 4; do run_one c1 llqr $s $s - "" & done
      run_one c1 sgdm 0 5 - "" &
      run_one c1 sgdm 1 6 0.45 "" & run_one c1 sgdm 3 6 0.45 "" &
      run_one c1 sgdm 2 7 0.45 "" & run_one c1 sgdm 4 7 0.45 "" &
    fi
    wait $(jobs -p | grep -v "^$MON$"); kill $MON; echo EXIT_CODE=0 ;;
  *) echo "usage: $0 setup|quick|full [8]"; exit 2 ;;
esac
