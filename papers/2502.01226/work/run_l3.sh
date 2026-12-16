#!/usr/bin/env bash
# L3 entry point for 2502.01226 C4 (rule: papers/2502.01226/L3_rule.md, "Run" line).
#
# On this Mac (drives one running Lor 8x H100 instance, started with compute/lor-guard.sh; nothing heavy runs here):
#   INSTANCE=<gpu-instance-id> bash papers/2502.01226/work/run_l3.sh quick
#       ships the bundle (sha256 checked on the node), node-setup (uv sync of the authors' lock), then the smoke
#       (brief "L3 smoke": (a) c_node, (b) K in {32,64,128}, (c) CUDA path) and the arm/f hash check on seed 1001;
#       copies everything back to results/<UTC>_quick/, writes VERDICT.txt ("QUICK: no verdict") and meta.json.
#   INSTANCE=<id> bash papers/2502.01226/work/run_l3.sh full [N K PATH]
#       N, K, PATH default to the brief's L3 step rule applied to the newest quick smoke.json and the instance's
#       expiry; runs seeds 1001..1000+N (HP-GP-TS and Oracle GP-TS at |P| = 5 and 16), seed-major, K at once;
#       pulls new logs back every ~10 min, stops the wave at expiry - 15 min, applies the rule (analyze_l3.py).
#   bash papers/2502.01226/work/run_l3.sh analyze quick|full <results dir>     re-applies the rule to copied-back files
#
# On the node (layout /root/l3/work = this work/ folder without results):
#   run_l3.sh node-setup | node-quick | node-full <N> <K> <PATH> | node-pack <name>
set -uo pipefail
W=$(cd "$(dirname "$0")" && pwd); P=$(dirname "$W")
ts() { date -u +%Y%m%dT%H%M%SZ; }
C=$W/code_cea169f
SEED0=1000

# ---------------- node side ----------------
node_env() { export PATH=/usr/local/bin:$HOME/.local/bin:$PATH; export UV_PROJECT_ENVIRONMENT=$C/.venv_linux; PY=$C/.venv_linux/bin/python; }

node_setup() {
  node_env; mkdir -p "$W/out/setup"
  {
    echo "== $(date -u +%FT%TZ) uv sync --frozen"
    cd "$C" && uv sync --frozen 2>&1 | tail -30; echo "UV_RC=${PIPESTATUS[0]}"
  } > "$W/out/setup/uv_sync_$(ts).log" 2>&1
  "$PY" -c 'import torch' 2>/dev/null || { echo SETUP_FAILED; return 1; }
  {
    echo "date_utc: $(ts)"; echo "== uname"; uname -a; echo "== nproc"; nproc
    echo "== cpu.max"; cat /sys/fs/cgroup/cpu.max 2>&1; echo "== memory.max"; cat /sys/fs/cgroup/memory.max 2>&1
    echo "== memory.events"; cat /sys/fs/cgroup/memory.events 2>&1
    echo "== lscpu"; lscpu 2>&1 | head -30; echo "== free -g"; free -g
    echo "== nvidia-smi"; nvidia-smi 2>&1; nvidia-smi --query-gpu=name,driver_version,memory.total --format=csv 2>&1
    echo "== GNU time"; /usr/bin/time -v true 2>&1 | head -2
    echo "== packages"
    "$PY" -c 'import sys,torch,gpytorch,botorch,linear_operator,numpy,polars; print("python",sys.version.split()[0]); print("torch",torch.__version__,"cuda",torch.version.cuda,"cuda_available",torch.cuda.is_available()); [print(m.__name__,m.__version__) for m in (gpytorch,botorch,linear_operator,numpy,polars)]' 2>&1
    echo "== uv.lock sha256"; sha256sum "$C/uv.lock"
  } > "$W/out/setup/hardware_lor_$(ts).txt" 2>&1
  touch "$W/.setup_ok"; echo SETUP_OK
}

node_quick() {
  node_env; local O=$W/out/quick R=$C/experiment_output_l3_smoke t0 t1 k
  mkdir -p "$O"; : > "$O/smoke_times.txt"
  echo "== memory.events before"; cat /sys/fs/cgroup/memory.events 2>&1
  # (a) HP-GP-TS |P|=16 seed 1001 full T, alone, CPU path
  t0=$(date +%s.%N); bash "$W/run_one_linux.sh" hp 16 1001 "$R/a" cpu; t1=$(date +%s.%N)
  echo "a cpu K=1 P=16 T=500 wall_s=$(awk -v a=$t0 -v b=$t1 'BEGIN{print b-a}')" | tee -a "$O/smoke_times.txt"
  # (b) K copies at once of HP |P|=16 with --horizon 100 (K=1 as the unloaded baseline)
  for k in 1 32 64 128; do
    t0=$(date +%s.%N)
    for i in $(seq 1 "$k"); do HORIZON=100 bash "$W/run_one_linux.sh" hp 16 1001 "$R/b_K$k/c$i" cpu > /dev/null 2>&1 & done; wait
    t1=$(date +%s.%N)
    echo "b cpu K=$k P=16 T=100 wall_s=$(awk -v a=$t0 -v b=$t1 'BEGIN{print b-a}') done=$(grep -lx Done "$R"/b_K$k/c*/subspace-ol-16-4-3-16/hpgpts-1001.out 2>/dev/null | wc -l)" | tee -a "$O/smoke_times.txt"
  done
  # (c) CUDA path: the same as (a), K = 4 per GPU (32 at once). Time-out: when the CPU path's best rate would already
  #     have finished 32 full runs (computed by smoke_pick.py), CUDA cannot be faster; the time-out is recorded.
  local tmo; tmo=$("$PY" "$W/smoke_pick.py" "$O/smoke_times.txt" timeout)
  t0=$(date +%s.%N)
  for g in 0 1 2 3 4 5 6 7; do for j in 1 2 3 4; do
    timeout "$tmo" bash "$W/run_one_linux.sh" hp 16 1001 "$R/c/g${g}_$j" cuda "$g" > /dev/null 2>&1 &
  done; done
  sleep 60; nvidia-smi > "$O/nvidia_smi_during_c.txt" 2>&1; wait
  t1=$(date +%s.%N)
  echo "c cuda K=32 P=16 T=500 wall_s=$(awk -v a=$t0 -v b=$t1 'BEGIN{print b-a}') timeout_s=$tmo done=$(grep -lx Done "$R"/c/g*/subspace-ol-16-4-3-16/hpgpts-1001.out 2>/dev/null | wc -l)" | tee -a "$O/smoke_times.txt"
  # arm/f hashes at seed 1001, |P| = 5 and 16, HP-GP-TS and Oracle GP-TS, both paths (horizon 5: the hash is taken at construction)
  : > "$O/hashes.txt"
  for dev in cpu cuda; do for p in 5 16; do for a in hp or; do
    if [ $dev = cpu ]; then export CUDA_VISIBLE_DEVICES=; else export CUDA_VISIBLE_DEVICES=0; fi
    if [ $a = hp ]; then ex=(--name HP-GP-TS --algorithm hpts); else ex=(--name "Oracle GP-TS" --algorithm pets --delta 0.05 --oracle); fi
    h=$(cd "$C" && OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 TQDM_DISABLE=1 "$PY" "$W/hash_blackbox.py" "${ex[@]}" \
      --log_file "$a-1001.log" --seed 1001 --num_arms 500 --horizon 5 --sigma_y 0.25 --true_prior_index -1 --num_dims 16 \
      --spec "experiment_specfiles/subspace/overlapping/dim16_subdim4_overlaps3_P$p.yml" --log_dir "$R/hash_$dev/P$p/" 2>&1 | grep '^HASH')
    tpi=$(head -1 "$R/hash_$dev/P$p/$a-1001.log" | grep -o 'TruePriorIndex=[0-9]*')
    echo "$dev P=$p alg=$a $tpi $h" | tee -a "$O/hashes.txt"
  done; done; done
  unset CUDA_VISIBLE_DEVICES
  echo "== memory.events after"; cat /sys/fs/cgroup/memory.events 2>&1
  "$PY" "$W/smoke_pick.py" "$O/smoke_times.txt" pick "$R" > "$O/smoke.json"; cat "$O/smoke.json"
  date -u +%FT%TZ > "$O/DONE"
}

node_full() {
  node_env; local N=$1 K=$2 DEV=$3 O=$W/out/full R=$C/experiment_output_l3
  mkdir -p "$O" "$R"
  echo "$(date -u +%FT%TZ) wave N=$N K=$K path=$DEV seeds $((SEED0+1))..$((SEED0+N))"
  ( while true; do echo "=== $(date -u +%FT%TZ) $(cat /proc/loadavg) $(free -g | sed -n 2p)"; grep oom_kill /sys/fs/cgroup/memory.events 2>/dev/null; sleep 60; done ) > "$O/monitor.log" 2>&1 & local MON=$!
  # one line per run: <alg> <P> <seed> <root> <path> <gpu index (used only on the CUDA path)>
  for s in $(seq $((SEED0+1)) $((SEED0+N))); do
    for a in "hp 16" "hp 5" "or 16" "or 5"; do echo "$a $s $R $DEV $((s % 8))"; done
  done | xargs -P "$K" -L 1 bash "$W/run_one_linux.sh" > "$O/wave.log" 2>&1
  kill $MON; date -u +%FT%TZ > "$O/DONE"; echo EXIT_CODE=0
}

node_pack() {  # node_pack <name>: gzip tar (named .tar.xz; the image has no xz, patched 2026-12-16T01:00Z) of wave files changed since the last pack, split into 12 MB chunks
  local name=$1 R=$C/experiment_output_l3 O=$W/out/full M=$W/out/full/.packmark D=$W/out/packs/$1
  [[ ${2:-} == all ]] && rm -f "$M"   # 'all': pack every wave file again (after a failed pull)
  mkdir -p "$D"; local newm=$W/out/full/.packmark.new; touch "$newm"
  (cd "$C" && if [ -f "$M" ]; then find experiment_output_l3 -type f -newer "$M" ! -newer "$newm"; else find experiment_output_l3 -type f ! -newer "$newm"; fi) > "$D/list.txt"
  tar czf "$D/pack.tar.xz" -C "$C" -T "$D/list.txt" 2>/dev/null
  tar czf "$D/meta.tar.xz" -C "$W/out" full/wave.log full/monitor.log 2>/dev/null
  mv "$newm" "$M"
  (cd "$D" && split -b 12m pack.tar.xz part_ && sha256sum pack.tar.xz > pack.sha256 && ls part_* > parts.txt)
  echo "PACKED $(wc -l < "$D/list.txt") files $(du -h "$D/pack.tar.xz" | cut -f1)"
}

# ---------------- Mac side ----------------
R() { lor compute instance ssh "$INSTANCE" -- "export PATH=/usr/local/bin:\$PATH; $1" 2>/dev/null; }

ship() {
  mkdir -p "$P/bundle"; local st; st=$(mktemp -d)
  mkdir -p "$st/work/code_cea169f"
  git -C "$P/code" archive cea169f | tar -x -C "$st/work/code_cea169f"
  cp "$W/run_l3.sh" "$W/run_one_linux.sh" "$W/hash_blackbox.py" "$W/smoke_pick.py" "$st/work/"
  tar czf "$P/bundle/l3.tgz" -C "$st" work; rm -rf "$st"
  local sha; sha=$(shasum -a 256 "$P/bundle/l3.tgz" | cut -d' ' -f1); echo "bundle sha256 $sha"
  if [[ $(R "cat /root/l3/.bundle_sha 2>/dev/null" | tr -d '\r\n') != "$sha" ]]; then
    lor compute instance cp "$P/bundle/l3.tgz" "$INSTANCE:/root/l3.tgz" > /dev/null 2>&1 || { echo "cp failed"; return 1; }
    R "set -e; cd /root; test \"\$(sha256sum l3.tgz | cut -d' ' -f1)\" = $sha; mkdir -p l3; tar xzf l3.tgz -C l3; echo $sha > l3/.bundle_sha; echo BUNDLE_OK $sha" \
      | tee "$P/logs/l3_bundle_sha_remote_$(ts).txt" | grep -q BUNDLE_OK || { echo "bundle checksum failed on node"; return 1; }
  fi
}

bg_on_node() {  # bg_on_node <name> <cmd>: start a node command in the background, wait for its DONE file
  R "mkdir -p /root/l3/work/out/$1; rm -f /root/l3/work/out/$1/RUN_DONE; nohup bash -c '$2; date > /root/l3/work/out/$1/RUN_DONE' > /root/l3/work/out/$1/runsh_$(ts).log 2>&1 < /dev/null & echo started"
}

pull_dir() {  # pull_dir <node path> <local dir>
  local st; st=$(mktemp -d)
  R "cd \$(dirname $1) && tar czf /root/pull.tgz \$(basename $1)" > /dev/null
  lor compute instance cp "$INSTANCE:/root/pull.tgz" "$st/pull.tgz" > /dev/null 2>&1 || { rm -rf "$st"; return 1; }
  tar xzf "$st/pull.tgz" -C "$2" && rm -rf "$st"
}

pull_pack() {  # pull_pack <results dir> [all]: pack new wave files on the node, copy the chunks in parallel, check, unpack
  local res=$1 name; name=p$(ts); local st=$res/.packs/$name try
  R "bash /root/l3/work/run_l3.sh node-pack $name ${2:-}" | tail -1
  mkdir -p "$st"
  local parts; parts=$(R "cat /root/l3/work/out/packs/$name/parts.txt" | tr -d '\r')
  for try in 1 2 3; do
    for f in $parts; do [[ -s $st/$f ]] || lor compute instance cp "$INSTANCE:/root/l3/work/out/packs/$name/$f" "$st/$f" > /dev/null 2>&1 & done; wait
    lor compute instance cp "$INSTANCE:/root/l3/work/out/packs/$name/pack.sha256" "$st/pack.sha256" > /dev/null 2>&1
    lor compute instance cp "$INSTANCE:/root/l3/work/out/packs/$name/meta.tar.xz" "$st/meta.tar.xz" > /dev/null 2>&1
    cat "$st"/part_* > "$st/pack.tar.xz" 2>/dev/null
    if [[ -s $st/pack.sha256 && $(shasum -a 256 "$st/pack.tar.xz" | cut -d' ' -f1) == $(cut -d' ' -f1 "$st/pack.sha256") ]]; then
      tar xJf "$st/pack.tar.xz" -C "$res/node_files" && tar xJf "$st/meta.tar.xz" -C "$res" && rm -f "$st"/part_* "$st/pack.tar.xz"
      echo "$(date -u +%FT%TZ) pulled $name OK ($(echo $parts | wc -w | tr -d ' ') chunks, try $try)"; return 0
    fi
    rm -f "$st"/part_*; echo "$(date -u +%FT%TZ) pull $name try $try: checksum mismatch or missing chunk"
  done
  return 1
}

mac_quick() {
  [[ -n ${INSTANCE:-} ]] || { echo "set INSTANCE=<gpu-instance-id> (start it with compute/lor-guard.sh)"; exit 2; }
  local stamp res t0 t1; stamp=$(ts); res=$P/results/${stamp}_quick; mkdir -p "$res"; t0=$(date -u +%FT%TZ)
  echo "$t0 results -> $res"
  ship || exit 1
  if ! R "test -f /root/l3/work/.setup_ok && echo yes" | grep -q yes; then
    bg_on_node setup "bash /root/l3/work/run_l3.sh node-setup"
    until R "test -f /root/l3/work/out/setup/RUN_DONE && echo yes" | grep -q yes; do sleep 30; done
    pull_dir /root/l3/work/out/setup "$res"
    R "test -f /root/l3/work/.setup_ok && echo yes" | grep -q yes || { echo "node-setup failed; see $res/setup"; exit 1; }
  fi
  bg_on_node quick "bash /root/l3/work/run_l3.sh node-quick"
  until R "test -f /root/l3/work/out/quick/RUN_DONE && echo yes" | grep -q yes; do sleep 30; done
  pull_dir /root/l3/work/out/quick "$res"; pull_dir /root/l3/work/code_cea169f/experiment_output_l3_smoke "$res"
  [[ -d $res/setup ]] || pull_dir /root/l3/work/out/setup "$res"
  t1=$(date -u +%FT%TZ)
  "$C/.venv_arm64/bin/python" -I "$W/analyze_l3.py" quick "$res" "$P" | tee "$P/logs/l3_analyze_quick_$(ts).log"
  "$C/.venv_arm64/bin/python" -I "$W/make_meta_l3.py" "$res" quick "$t0" "$t1" "$INSTANCE" "bash papers/2502.01226/work/run_l3.sh quick"
  echo "VERDICT: $res/VERDICT.txt"; echo EXIT_CODE=0
}

mac_full() {
  [[ -n ${INSTANCE:-} ]] || { echo "set INSTANCE=<gpu-instance-id>"; exit 2; }
  local N=${1:-} K=${2:-} DEV=${3:-} stamp res t0 t1 q exp stopat
  stamp=$(ts); res=$P/results/${stamp}_full; mkdir -p "$res/node_files"; t0=$(date -u +%FT%TZ)
  exp=$(lor compute instance get --gpu-instance-id "$INSTANCE" 2>/dev/null | grep -o '"expires_at": *"[^"]*"' | head -1 | sed -E 's/.*"([^"]*)"$/\1/')
  q=$(ls -d "$P"/results/*_quick 2>/dev/null | tail -1)
  if [[ -z $N ]]; then
    read -r N K DEV < <(python3 -I "$W/step_rule.py" "$q/quick/smoke.json" "$exp" | tee "$res/step_rule.txt" | tail -1)
  fi
  echo "$t0 results -> $res; N=$N K=$K path=$DEV expires=$exp (quick: $q)" | tee -a "$res/step_rule.txt"
  [[ $N -ge 300 ]] || { echo "N=$N < 300: stop the instance and block (brief)"; exit 3; }
  ship || exit 1
  bg_on_node full "bash /root/l3/work/run_l3.sh node-full $N $K $DEV"
  stopat=$(python3 -I -c "import datetime as d,sys; e=d.datetime.fromisoformat(sys.argv[1].replace('Z','+00:00')); print(int((e-d.timedelta(minutes=15)).timestamp()))" "$exp")
  while ! R "test -f /root/l3/work/out/full/RUN_DONE && echo yes" | grep -q yes; do
    sleep 600
    if (( $(date -u +%s) >= stopat )); then
      echo "$(date -u +%FT%TZ) expiry - 15 min reached: stopping the wave (runs in progress are not analysed)"
      R "pkill -f 'xargs -P' ; pkill -f DiscretePriorGPBandit.py; sleep 3; date > /root/l3/work/out/full/RUN_DONE"; echo "wave stopped at expiry-15min" > "$res/WAVE_STOPPED"
      break
    fi
    pull_pack "$res" || true
    echo "$(date -u +%FT%TZ) $(grep -c 'exit=' "$res/full/wave.log" 2>/dev/null) runs ended"
  done
  mac_finish "$res" "$N" "$K" "$DEV" "$t0" "$stamp"
}

mac_finish() {  # mac_finish <results dir> <N> <K> <PATH> <t0> <stamp>: final pull of every wave file, the rule, meta.json
  local res=$1 N=$2 K=$3 DEV=$4 t0=$5 stamp=$6 t1
  pull_pack "$res" all || { sleep 20; pull_pack "$res" all; }
  [[ -s $res/full/wave.log ]] || { mkdir -p "$res/full"; lor compute instance cp "$INSTANCE:/root/l3/work/out/full/wave.log" "$res/full/wave.log" > /dev/null 2>&1;
    lor compute instance cp "$INSTANCE:/root/l3/work/out/full/monitor.log" "$res/full/monitor.log" > /dev/null 2>&1; }
  t1=$(date -u +%FT%TZ)
  cp "$res/full/wave.log" "$P/logs/l3_wave_${stamp}.log" 2>/dev/null
  "$C/.venv_arm64/bin/python" -I "$W/analyze_l3.py" full "$res" "$P" | tee "$P/logs/l3_analyze_full_$(ts).log"
  "$C/.venv_arm64/bin/python" -I "$W/make_meta_l3.py" "$res" full "$t0" "$t1" "$INSTANCE" "bash papers/2502.01226/work/run_l3.sh full $N $K $DEV"
  echo "VERDICT: $res/VERDICT.txt"; echo EXIT_CODE=0
}

case ${1:-} in
  node-setup) node_setup ;;
  node-quick) node_quick ;;
  node-full) node_full "$2" "$3" "$4" ;;
  node-pack) node_pack "$2" "${3:-}" ;;
  quick) mac_quick ;;
  full) shift; mac_full "$@" ;;
  finish) shift; mac_finish "$@" ;;   # INSTANCE=<id> run_l3.sh finish <results dir> <N> <K> <PATH> <t0> <stamp>
  analyze) "$C/.venv_arm64/bin/python" -I "$W/analyze_l3.py" "$2" "$3" "$P" ;;
  *) echo "usage: run_l3.sh quick | full [N K PATH] | analyze <quick|full> <dir> | node-..."; exit 2 ;;
esac
