#!/usr/bin/env bash
# L3 C1-holdout entry point for 2605.04230 (rule: papers/2605.04230/L3_rule.md, Run line).
#
# On this Mac (orchestrates one running Lor 8x H100 instance; nothing trains here):
#   INSTANCE=<gpu-instance-id> bash papers/2605.04230/work/run_l3.sh quick|full [8]
#     bundles work/code_holdout + env + the sha256-checked CIFAR-100 tarball, ships it (sha256 checked on the node),
#     runs node-setup once, then node-quick|node-full in the background on the node, polls, copies logs and per-image
#     files back into results/<UTC time>_<mode>/, applies the rule (work/l3_analyze.py) -> VERDICT.txt, writes meta.json.
#   bash papers/2605.04230/work/run_l3.sh analyze quick|full <results dir>   re-applies the rule to copied-back files.
#   The instance itself is started with compute/lor-guard.sh (see L3_test.md) and stopped after the copy-back.
#
# On the node (called by the above; layout /root/l3/{work,data}):
#   run_l3.sh node-setup        uv sync --frozen; stage the tarball for TFDS; prepare; print split sizes; hardware log
#   run_l3.sh node-quick        smoke: LLQR s0 (GPU 0) and SGDM s0 (GPU 5) together, 3 epochs on train[:45000],
#                               held-out eval every 500 steps, after-loop evaluation + per-image/hash files
#   run_l3.sh node-full [8]     the 200-epoch wave in L2's layout (10 runs; "8" drops seed 4 of both arms)
set -uo pipefail
W=$(cd "$(dirname "$0")" && pwd); B=$(dirname "$W"); CH=$W/code_holdout
ts() { date -u +%Y%m%dT%H%M%SZ; }
LLQR_ARGS="experiment=resnet18-cifar100 sam_mode=null use_preconditioner=true block_structure=e-kfac divergence=ngd ema_decay=0.95 precond_steps=25 precond_lr=0.005 update_preconditioner_every=500 warm_start_precond=false weight_decay=1e-3"
SGDM_ARGS="experiment=resnet18-cifar100 sam_mode=null use_preconditioner=false block_structure=diagonal weight_decay=1e-3"
QUICK_ARGS="total_epochs=3 lr_scheduler.t_max=3 test_eval_freq=500"   # t_max follows total_epochs (cycle=True trap)

node_env() {
  export PATH=/usr/local/bin:$HOME/.local/bin:$PATH
  export TFDS_DATA_DIR=$B/data/tfds UV_PROJECT_ENVIRONMENT=$W/.venv
  PY=(uv run --project "$W" --frozen --no-sync python)
}

monitor() {  # host memory, load and GPU use every 60 s
  while true; do
    echo "=== $(date -u +%FT%TZ)"; free -m | sed -n 2p; cat /proc/loadavg
    nvidia-smi --query-gpu=index,utilization.gpu,memory.used --format=csv,noheader; sleep 60
  done
}

# run_one <mode> <arm> <seed> <gpu> <memfrac|-> <extra args>
run_one() {
  local mode=$1 arm=$2 seed=$3 gpu=$4 mf=$5 extra=$6 name="${1}_${2}_s${3}" args try log rd rc O=$B/out/$1
  if grep -l "L3_HOLDOUT after-loop block done" "$O"/logs/"${name}"_*.log > /dev/null 2>&1; then
    echo "$(date -u +%FT%TZ) skip $name (finished log exists)"; return 0; fi
  [[ $arm == llqr ]] && args=$LLQR_ARGS || args=$SGDM_ARGS
  for try in 1 2; do
    log=$O/logs/${name}_$(ts).log; rd=$O/runs/${arm}_s${seed}; rm -rf "$rd"; mkdir -p "$rd/aim"
    (cd "$rd/aim" && uv run --project "$W" --frozen --no-sync aim init > /dev/null 2>&1 || true)   # brief: aim init allowed
    echo "$(date -u +%FT%TZ) start $name gpu=$gpu memfrac=$mf try=$try log=$log"
    {
      echo "CMD: CUDA_VISIBLE_DEVICES=$gpu XLA_PYTHON_CLIENT_MEM_FRACTION=$mf L3_HOLDOUT_OUT=$rd python work/code_holdout/run.py $args $extra init_key=$seed"
      cd "$rd"
      if [[ $mf == - ]]; then env CUDA_VISIBLE_DEVICES=$gpu L3_HOLDOUT_OUT="$rd" /usr/bin/time -v "${PY[@]}" "$CH/run.py" $args $extra \
          init_key=$seed logging.aim_repo="$rd/aim" hydra.run.dir="$rd/hydra"
      else env CUDA_VISIBLE_DEVICES=$gpu XLA_PYTHON_CLIENT_MEM_FRACTION=$mf L3_HOLDOUT_OUT="$rd" /usr/bin/time -v "${PY[@]}" "$CH/run.py" \
          $args $extra init_key=$seed logging.aim_repo="$rd/aim" hydra.run.dir="$rd/hydra"; fi
      echo "EXIT_CODE=$?"
    } > "$log" 2>&1
    rc=$(sed -n 's/^EXIT_CODE=//p' "$log" | tail -1)
    echo "$(date -u +%FT%TZ) end $name rc=$rc"
    if [[ $rc == 0 ]] || grep -q Traceback "$log"; then return 0; fi
    echo "$(date -u +%FT%TZ) $name died without a Python error (rc=$rc); retry once (brief: allowed)"
  done
}

node_wave() {  # node_wave <mode> <10|8> <extra>
  local mode=$1 n=$2 extra=$3 O=$B/out/$1 MON s
  mkdir -p "$O/logs" "$O/runs"
  monitor > "$O/logs/monitor_${mode}_$(ts).log" 2>&1 & MON=$!
  if [[ $mode == quick ]]; then
    run_one quick llqr 0 0 - "$extra" & run_one quick sgdm 0 5 - "$extra" &
  elif [[ $n == 8 ]]; then
    for s in 0 1 2 3; do run_one full llqr $s $s - "$extra" & done
    for s in 0 1 2 3; do run_one full sgdm $s $((s + 4)) - "$extra" & done
  else
    for s in 0 1 2 3 4; do run_one full llqr $s $s - "$extra" & done
    run_one full sgdm 0 5 - "$extra" &
    run_one full sgdm 1 6 0.45 "$extra" & run_one full sgdm 3 6 0.45 "$extra" &
    run_one full sgdm 2 7 0.45 "$extra" & run_one full sgdm 4 7 0.45 "$extra" &
  fi
  wait $(jobs -p | grep -v "^$MON$"); kill $MON
  date -u +%FT%TZ > "$O/DONE"; echo EXIT_CODE=0
}

# ---------------- Mac side ----------------
P=$B   # on the Mac, B is papers/2605.04230
R() { lor compute instance ssh "$INSTANCE" -- "export PATH=/usr/local/bin:\$PATH; $1"; }

mac_pull() {  # mac_pull <mode> <results dir>: copy node out/<mode> into the results dir (staging first)
  local mode=$1 res=$2 st=$P/remote_sync_l3
  rm -rf "$st"; mkdir -p "$st"
  R "cd /root/l3/out/$mode && tar czf /root/l3/out/${mode}_pull.tgz --exclude='runs/*/aim' --exclude='runs/*/hydra' logs runs DONE 2>/dev/null; ls -la /root/l3/out/${mode}_pull.tgz" > /dev/null 2>&1
  lor compute instance cp "$INSTANCE:/root/l3/out/${mode}_pull.tgz" "$st/pull.tgz" > /dev/null 2>&1 || return 1
  tar xzf "$st/pull.tgz" -C "$st" && rsync -a "$st/" "$res/" --exclude pull.tgz && rm -rf "$st"
}

mac_run() {
  local mode=$1 n=${2:-10} res sha t0 t1 stamp
  [[ -n ${INSTANCE:-} ]] || { echo "set INSTANCE=<gpu-instance-id> (start it with compute/lor-guard.sh)"; exit 2; }
  stamp=$(ts); res=$P/results/${stamp}_${mode}; mkdir -p "$res/logs" "$res/runs"; t0=$(date -u +%FT%TZ)
  echo "$t0 results -> $res"
  # code bundle (small) + checksum on both sides; data tarball shipped separately in 12 MB chunks sent in parallel
  # (one 165 MB lor cp dropped after ~10 min on 2026-12-15), sha256 checked after reassembly on the node
  mkdir -p "$P/bundle"
  tar czf "$P/bundle/l3code.tgz" -C "$P" work/run_l3.sh work/tfds_stage.py work/pyproject.toml work/uv.lock work/.python-version work/code_holdout
  sha=$(shasum -a 256 "$P/bundle/l3code.tgz" | cut -d' ' -f1); echo "$sha  l3code.tgz" > "$P/bundle/l3code.tgz.sha256"; echo "code bundle sha256 $sha"
  if [[ $(R "cat /root/l3/.bundle_sha 2>/dev/null" | tr -d '\r\n') != "$sha" ]]; then
    lor compute instance cp "$P/bundle/l3code.tgz" "$INSTANCE:/root/l3code.tgz" || { echo "cp failed"; exit 1; }
    R "set -e; cd /root; test \"\$(sha256sum l3code.tgz | cut -d' ' -f1)\" = $sha; mkdir -p l3; tar xzf l3code.tgz -C l3 2>/dev/null; echo $sha > l3/.bundle_sha; echo BUNDLE_OK $sha" \
      | tee "$P/logs/l3_bundle_sha_remote_$(ts).txt" | grep -q BUNDLE_OK || { echo "bundle checksum failed on node"; exit 1; }
  fi
  local TSHA=58a81ae192c23a4be8b1804d68e518ed807d710a4eb253b1f2a199162a40d8ec
  if [[ $(R "sha256sum /root/l3/data/dl/cifar-100-binary.tar.gz 2>/dev/null | cut -d' ' -f1" | tr -d '\r\n') != "$TSHA" ]]; then
    local cd_=$(mktemp -d); split -b 12m "$P/data/dl/cifar-100-binary.tar.gz" "$cd_/part_"
    R "mkdir -p /root/chunks /root/l3/data/dl"
    for f in "$cd_"/part_*; do lor compute instance cp "$f" "$INSTANCE:/root/chunks/$(basename "$f")" > /dev/null 2>&1 & done; wait
    R "cat /root/chunks/part_* > /root/l3/data/dl/cifar-100-binary.tar.gz; sha256sum /root/l3/data/dl/cifar-100-binary.tar.gz" | tee "$P/logs/l3_data_sha_remote_$(ts).txt" | grep -q "$TSHA" || { echo "data checksum failed on node"; exit 1; }
    rm -rf "$cd_"
  fi
  if ! R "test -f /root/l3/.setup_ok"; then
    R "mkdir -p /root/l3/out/setup; rm -f /root/l3/out/setup/DONE; nohup bash -c 'bash /root/l3/work/run_l3.sh node-setup; date > /root/l3/out/setup/DONE' > /root/l3/out/setup/runsh_setup.log 2>&1 < /dev/null & echo started"
    while ! R "test -f /root/l3/out/setup/DONE" > /dev/null 2>&1; do sleep 30; done
    lor compute instance cp -r "$INSTANCE:/root/l3/out/setup" "$P/logs/l3_setup_$(ts)" > /dev/null 2>&1
    R "test -f /root/l3/.setup_ok" || { echo "node-setup failed; see logs/l3_runsh_setup_*.log"; exit 1; }
  fi
  R "rm -f /root/l3/out/$mode/DONE; mkdir -p /root/l3/out/$mode; nohup bash /root/l3/work/run_l3.sh node-$mode $n > /root/l3/out/$mode/runsh_$stamp.log 2>&1 < /dev/null & echo started"
  while ! R "test -f /root/l3/out/$mode/DONE" > /dev/null 2>&1; do
    sleep 120; mac_pull "$mode" "$res" || true
    echo "$(date -u +%FT%TZ) $(ls "$res"/logs/${mode}_*.log 2>/dev/null | wc -l | tr -d ' ') logs, $(grep -l 'L3_HOLDOUT after-loop block done' "$res"/logs/${mode}_*.log 2>/dev/null | wc -l | tr -d ' ') finished"
  done
  mac_pull "$mode" "$res" || { sleep 30; mac_pull "$mode" "$res"; }
  R "cd /root/l3/out/$mode && tar czf /root/l3/out/${mode}_aim.tgz runs && sha256sum /root/l3/out/${mode}_aim.tgz" > "$res/aim_tgz_sha_remote.txt" 2>&1
  lor compute instance cp "$INSTANCE:/root/l3/out/${mode}_aim.tgz" "$res/runs_with_aim.tgz" > /dev/null 2>&1 && shasum -a 256 "$res/runs_with_aim.tgz" >> "$res/aim_tgz_sha_remote.txt"
  for f in "$res"/logs/*.log; do cp "$f" "$P/logs/l3_$(basename "$f")"; done
  t1=$(date -u +%FT%TZ)
  python3 -I "$W/l3_analyze.py" "$mode" "$res" "$P" > "$P/logs/l3_analyze_${mode}_$(ts).log" 2>&1; cat "$P/logs/l3_analyze_${mode}_"*.log | tail -40
  python3 -I "$W/l3_meta.py" "$res" "$mode" "$t0" "$t1" "$INSTANCE" "$n"
  echo "VERDICT: $res/VERDICT.txt"; echo EXIT_CODE=0
}

case ${1:-} in
  node-setup)
    node_env; mkdir -p "$B/out/setup"; log=$B/out/setup/setup_$(ts).log
    {
      set -x
      cd "$W" && uv sync --frozen && echo UV_SYNC_OK
      "${PY[@]}" "$W/tfds_stage.py" "$B/data/dl/cifar-100-binary.tar.gz" "$TFDS_DATA_DIR"
      find "$TFDS_DATA_DIR" -type f \( -name '*.tar.gz' -o -name '*tfrecord*' -o -name '*.json' \) -exec sha256sum {} \;
      set +x
    } > "$log" 2>&1
    hw=$B/out/setup/hardware_lor_$(ts).txt
    {
      nvidia-smi; nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv
      nproc; free -g; grep -m1 'model name' /proc/cpuinfo; uname -a; cat /sys/fs/cgroup/memory.max 2>/dev/null
      "${PY[@]}" -c "import jax, jaxlib, sys; print(sys.version); print(jax.__version__, jaxlib.__version__); print(jax.devices())"
      (cd "$W" && uv pip list 2>/dev/null)
    } > "$hw" 2>&1
    cat "$log" | grep -E 'UV_SYNC_OK|^SPLIT|sha256|staged|version'
    if grep -q UV_SYNC_OK "$log" && grep -q "^SPLIT train\[:45000\] 45000" "$log" && grep -q "^SPLIT train\[45000:\] 5000" "$log" \
       && grep -q "^SPLIT test 10000" "$log" && ! grep -q "Downloading https" "$log"; then touch "$B/.setup_ok"; echo SETUP_OK; fi
    echo EXIT_CODE=0 ;;
  node-quick) node_env; node_wave quick 2 "$QUICK_ARGS" ;;
  node-full) node_env; node_wave full "${2:-10}" "" ;;
  quick|full) mac_run "$1" "${2:-10}" ;;
  analyze) python3 -I "$W/l3_analyze.py" "$2" "$3" "$P" ;;
  *) echo "usage: INSTANCE=<id> $0 quick|full [8] | $0 analyze quick|full <dir> | $0 node-setup|node-quick|node-full [8]"; exit 2 ;;
esac
