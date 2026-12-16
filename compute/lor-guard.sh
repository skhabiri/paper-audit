#!/usr/bin/env bash
# Start, stop and account for Lor GPU instances and jobs inside an approved brief's money cap (unattended runs).
#   compute/lor-guard.sh <paper folder> create --cluster <name|id> --tier preemptible|nonpreemptible --hours <h>
#                        --name <short-name> --resources '<json>' --spec '<json>' [other lor flags, e.g. --egress-allow h]
#       a GPU instance (lor compute instance create): held until stopped or --hours, for work run over ssh. The guard
#       starts a background watcher (log: logs/lor_clock_<id>.log) that waits for it to run and moves its expiry to
#       running_at + hours, so time in Lor's queue is not lost (--no-wait: no watcher; the expiry stays now + hours)
#   compute/lor-guard.sh <paper folder> job --cluster <name|id> --tier preemptible|nonpreemptible --hours <max h>
#                        [--estimate-hours <h>] --name <short-name> --resources '<json>' --spec '<json>' [other lor flags]
#       a job (lor compute create): an image and a command that end on their own; Lor stops it at --hours
#   compute/lor-guard.sh <paper folder> stop-all     stop every instance and cancel every job this paper started that still runs
#   compute/lor-guard.sh <paper folder> spend        print what the paper's instances and jobs have cost so far (USD)
#   compute/lor-guard.sh <paper folder> committed    print what they have cost, or may still cost while they run (USD)
# The cap check is conservative: a new run's worst case (whole nodes x node price x hours) plus what earlier runs
# cost (or their worst case while they run) must fit in the brief's '- money cap (compute): $<n>', and the worst case
# must fit in the Lor balance. Every instance gets an expiry (now + hours, then running_at + hours) and every job
# --max-runtime-seconds, so Lor ends it even if nobody comes back.
# In a batch with --money-cap (batch.sh sets PAPER_AUDIT_BATCH), the same check also runs against the batch's cap,
# summed over every paper in the batch, under a lock so two papers cannot both pass it at once.
# Runs started from the human's own lor login get no Lor approval card: these checks and the time limits are the limits.
set -uo pipefail
die() { echo "[lor-guard] $*" >&2; exit 2; }
[[ $# -ge 2 ]] || die "usage: $0 <paper folder> create|job|stop-all|spend|committed ..."
P=$1; cmd=$2; shift 2
[[ -f $P/brief.md ]] || die "$P/brief.md not found"
ROOT=$(cd "$(dirname "$0")/.." && pwd)
LEDGER=$P/logs/lor_instances.tsv; JOBS=$P/logs/lor_jobs.tsv; mkdir -p "$P/logs"
LOR_BIN=${PAPER_AUDIT_LOR_REAL:-$(command -v lor)}   # the real lor: in unattended runs the agent's PATH has a wrapper
[[ -n $LOR_BIN && -x $LOR_BIN ]] || die "the lor command was not found (sign in with 'lor login' outside the run)"
lor() { "$LOR_BIN" "$@"; }

field() { grep -o "\"$1\": *\"[^\"]*\"" | head -1 | sed -E 's/.*: *"([^"]*)"/\1/'; }
uuid() { uuidgen 2>/dev/null | tr 'A-Z' 'a-z' || cat /proc/sys/kernel/random/uuid; }
get() {  # $1 instance | job, $2 id: Lor's JSON for it
  if [[ $1 == job ]]; then lor compute get --job-id "$2" 2>/dev/null; else lor compute instance get --gpu-instance-id "$2" 2>/dev/null; fi
}
state_of() { get "$1" "$2" | field state; }
spent_of() { get "$1" "$2" | grep -A3 '"spend"' | field amount; }
ended() { [[ $1 =~ CANCELLED|SUCCEEDED|FAILED|EXPIRED|ENDED|TERMINATED ]]; }
kind_of() { [[ $1 == *lor_jobs.tsv ]] && echo job || echo instance; }

committed() {  # $1 ledger (default: this paper's instances and jobs): USD spent, or still at risk while runs go on
  if [[ $# -eq 0 ]]; then
    awk -v a="$(committed "$LEDGER")" -v b="$(committed "$JOBS")" 'BEGIN{print a + b}'; return
  fi
  local total=0 id est st amt ledger=$1 kind; kind=$(kind_of "$1")
  [[ -s $ledger ]] || { echo 0; return; }
  while IFS=$'\t' read -r id _ _ _ _ est _; do
    [[ $id == id || -z $id ]] && continue
    st=$(state_of "$kind" "$id"); amt=$(spent_of "$kind" "$id")
    if ended "$st"; then total=$(awk -v t="$total" -v a="${amt:-0}" 'BEGIN{print t + a}')
    else total=$(awk -v t="$total" -v e="$est" -v a="${amt:-0}" 'BEGIN{print t + (e > a ? e : a)}'); fi
  done < "$ledger"
  echo "$total"
}
batch_committed() {  # the same, summed over every paper of the batch
  local total=0 id d
  while IFS= read -r id; do
    [[ -n $id ]] || continue
    d=$ROOT/papers/$id/logs
    total=$(awk -v t="$total" -v a="$(committed "$d/lor_instances.tsv")" -v b="$(committed "$d/lor_jobs.tsv")" 'BEGIN{print t + a + b}')
  done < "$PAPER_AUDIT_BATCH/papers.list"
  echo "$total"
}

start() {  # $1 instance | job, then the flags: check every cap, then create the run and write it in its ledger
  local kind=$1; shift
  local cluster="" tier="" hours="" estimate="" nowait=0 name="" res="" spec="" extra=()
  lock=""
  while [[ $# -gt 0 ]]; do
    case $1 in
      --cluster) cluster=$2; shift 2 ;; --tier) tier=$2; shift 2 ;; --hours) hours=$2; shift 2 ;;
      --estimate-hours) estimate=$2; shift 2 ;; --no-wait) nowait=1; shift ;;
      --name) name=$2; shift 2 ;; --resources) res=$2; shift 2 ;; --spec) spec=$2; shift 2 ;;
      --expires-at|--request-key|--max-runtime-seconds|--estimated-runtime-seconds|--priority) die "$1 is set by this script" ;;
      *) extra+=("$1"); shift ;;
    esac
  done
  [[ -n $cluster && -n $hours && -n $name && -n $res && -n $spec ]] || die "$cmd needs --cluster --tier --hours --name --resources --spec"
  [[ $tier == preemptible || $tier == nonpreemptible ]] || die "--tier must be preemptible or nonpreemptible"
  awk -v h="$hours" 'BEGIN{exit !(h > 0 && h <= 24)}' || die "--hours must be between 0 and 24"
  if [[ $kind == job ]]; then
    estimate=${estimate:-$hours}
    awk -v e="$estimate" -v h="$hours" 'BEGIN{exit !(e > 0 && e <= h)}' || die "--estimate-hours must be above 0 and at most --hours"
  else
    [[ -z $estimate ]] || die "--estimate-hours is for jobs"
  fi
  local cap row gpn prices non pre price workers cpw npw est used
  cap=$(sed -nE 's/^- money cap[^0-9]*([0-9]+(\.[0-9]+)?).*/\1/p' "$P/brief.md" | head -1)
  [[ -n $cap ]] || die "no '- money cap (compute): \$<n>' line in $P/brief.md"
  # node price from the cluster table: '<name> <id> <n>x <GPU> ... <non> / <pre> ...'
  row=$(lor compute clusters --table 2>/dev/null | awk -v c="$cluster" '$1 == c || $2 == c')
  [[ -n $row ]] || die "cluster '$cluster' not in 'lor compute clusters --table'"
  gpn=$(echo "$row" | grep -oE '[0-9]+x ' | head -1 | tr -d 'x ')
  prices=$(echo "$row" | grep -oE '(-|[0-9]+\.[0-9]+) / [0-9]+\.[0-9]+' | head -1)
  non=${prices%% /*}; pre=${prices##*/ }
  price=$([[ $tier == preemptible ]] && echo "$pre" || echo "$non")
  [[ $price =~ ^[0-9.]+$ && -n $gpn ]] || die "no $tier price for '$cluster' (row: $row)"
  # billing is per node: each worker holds ceil(GPUs per worker / GPUs per node) whole nodes
  workers=$(echo "$res" | grep -oE '"workers" *: *[0-9]+' | grep -oE '[0-9]+$'); workers=${workers:-1}
  cpw=$(echo "$res" | grep -oE '"countPerWorker" *: *[0-9]+' | grep -oE '[0-9]+$'); cpw=${cpw:-$gpn}
  npw=$(( (cpw + gpn - 1) / gpn )); (( npw >= 1 )) || npw=1
  est=$(awk -v p="$price" -v g="$gpn" -v h="$hours" -v w="$workers" -v n="$npw" 'BEGIN{printf "%.2f", p * g * h * w * n}')
  used=$(committed)
  if awk -v u="$used" -v e="$est" -v c="$cap" 'BEGIN{exit !(u + e > c)}'; then
    echo "[lor-guard] refused: worst case \$$est ($workers worker(s) x $npw node(s) x $gpn GPUs x \$$price/GPU-h x $hours h) + \$$used already committed > money cap \$$cap" >&2
    exit 3
  fi
  local bal; bal=$(lor billing get 2>/dev/null | field compute_balance_usd)
  if [[ $bal =~ ^[0-9.]+$ ]] && awk -v e="$est" -v b="$bal" 'BEGIN{exit !(e > b)}'; then
    echo "[lor-guard] refused: worst case \$$est is more than the Lor compute balance \$$bal" >&2
    exit 3
  fi
  if [[ -n ${PAPER_AUDIT_BATCH:-} ]]; then   # the batch's total cap, held under a lock until the ledger line is written
    [[ -s $PAPER_AUDIT_BATCH/money_cap.txt && -s $PAPER_AUDIT_BATCH/papers.list ]] || die "PAPER_AUDIT_BATCH is set but $PAPER_AUDIT_BATCH has no money_cap.txt or papers.list"
    lock=$PAPER_AUDIT_BATCH/.lor_lock
    local got=0 bcap bused
    for _ in $(seq 1 120); do
      if mkdir "$lock" 2> /dev/null; then got=1; break; fi
      [[ -n $(find "$lock" -maxdepth 0 -mmin +15 2> /dev/null) ]] && rm -rf "$lock"   # left by a guard that died
      sleep 2
    done
    (( got )) || die "the batch's lock $lock was held for 4 minutes; try again"
    trap 'rm -rf "$lock"' EXIT
    bcap=$(head -1 "$PAPER_AUDIT_BATCH/money_cap.txt"); bused=$(batch_committed)
    if awk -v u="$bused" -v e="$est" -v c="$bcap" 'BEGIN{exit !(u + e > c)}'; then
      echo "[lor-guard] refused: worst case \$$est + \$$bused already committed by the batch's papers > the batch's money cap \$$bcap" >&2
      exit 3
    fi
    echo "[lor-guard] batch: committed \$$bused of its cap \$$bcap" >&2
  fi
  local out rc id ledger mins exp secs esecs
  mins=$(awk -v h="$hours" 'BEGIN{printf "%d", h*60}')
  if [[ $kind == instance ]]; then
    if date -u -v+1M +%s > /dev/null 2>&1; then exp=$(date -u -v+"$mins"M +%Y-%m-%dT%H:%M:%SZ)
    else exp=$(date -u -d "+$mins minutes" +%Y-%m-%dT%H:%M:%SZ); fi
    echo "[lor-guard] worst case \$$est, committed \$$used, cap \$$cap; expires $exp; starting it (Lor shows no approval card for runs from your own sign-in)" >&2
    out=$(lor compute instance create --request-key "$(uuid)" --name "$name" --cluster "$cluster" --tier "$tier" \
      --expires-at "$exp" --resources "$res" --spec "$spec" "${extra[@]+"${extra[@]}"}" 2>&1); rc=$?
    echo "$out"
    id=$(echo "$out" | field gpu_instance_id); ledger=$LEDGER
  else
    secs=$(awk -v h="$hours" 'BEGIN{printf "%d", h*3600}'); esecs=$(awk -v h="$estimate" 'BEGIN{printf "%d", h*3600}')
    echo "[lor-guard] worst case \$$est, committed \$$used, cap \$$cap; Lor stops it after $hours h; starting it (Lor shows no approval card for runs from your own sign-in)" >&2
    out=$(lor compute create --request-key "$(uuid)" --name "$name" --cluster "$cluster" --tier "$tier" \
      --max-runtime-seconds "$secs" --estimated-runtime-seconds "$esecs" --resources "$res" --spec "$spec" \
      "${extra[@]+"${extra[@]}"}" 2>&1); rc=$?
    echo "$out"
    id=$(echo "$out" | field job_id); [[ -n $id ]] || id=$(echo "$out" | field id); ledger=$JOBS
  fi
  [[ -n $id ]] || { echo "[lor-guard] nothing was started (declined, or an error above)" >&2; exit $(( rc ? rc : 4 )); }
  [[ -s $ledger ]] || printf 'id\tname\tcluster\ttier\thours\tworst_case_usd\tcreated\n' > "$ledger"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$id" "$name" "$cluster" "$tier" "$hours" "$est" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$ledger"
  [[ -n ${lock:-} ]] && { rm -rf "$lock"; trap - EXIT; }   # the ledger line is written: other papers may go on
  if [[ $kind == instance && $nowait == 0 ]]; then   # in the background: the agent's command must not wait 45 min
    local clog=$P/logs/lor_clock_$id.log
    nohup bash -c "$(declare -f lor get field uuid state_of ended to_epoch from_epoch restart_clock)
      LOR_BIN='$LOR_BIN'; restart_clock '$id' '$exp' '$hours'" > "$clog" 2>&1 < /dev/null &
    echo "[lor-guard] a background watcher moves the expiry to running_at + $hours h once the instance runs (log: $clog)" >&2
  fi
  return 0
}

to_epoch() {  # RFC 3339 UTC time (fractions ignored) -> seconds
  local t=${1%%.*}; t=${t%Z}
  date -j -u -f "%Y-%m-%dT%H:%M:%S" "$t" +%s 2>/dev/null || date -u -d "${t}Z" +%s
}
from_epoch() { date -u -r "$1" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -d "@$1" +%Y-%m-%dT%H:%M:%SZ; }

restart_clock() {  # $1 instance id, $2 its expiry, $3 hours: once it runs, move the expiry to running_at + hours
  # Lor bills from running_at, so the worst case the caps were checked against does not change. Time spent waiting
  # in Lor's queue would otherwise come out of the run's hours (seen 2026-12-15: 19 of 90 minutes).
  local id=$1 old=$2 hours=$3 st run waited=0 new pid
  echo "[lor-guard] $(date -u +%H:%M:%SZ) waiting for instance $id to run (up to 45 min)" >&2
  while :; do
    st=$(state_of instance "$id")
    [[ $st == *RUNNING* ]] && break
    ended "$st" && { echo "[lor-guard] the instance ended before it ran ($st)" >&2; return 0; }
    (( waited >= 2700 )) && { echo "[lor-guard] still not running after 45 min ($st); its expiry stays $old" >&2; return 0; }
    sleep "${LOR_GUARD_POLL:-20}"; waited=$((waited + ${LOR_GUARD_POLL:-20}))
  done
  run=$(get instance "$id" | field running_at)
  [[ -n $run ]] || { echo "[lor-guard] running, but Lor gave no running_at; expiry stays $old" >&2; return 0; }
  new=$(from_epoch $(( $(to_epoch "$run") + $(awk -v h="$hours" 'BEGIN{printf "%d", h*3600}') )))
  if (( $(to_epoch "$new") - $(to_epoch "$old") < 120 )); then
    echo "[lor-guard] running since $run; expiry $old (it waited under 2 min in the queue)" >&2; return 0
  fi
  lor compute instance extend --request-key "$(uuid)" --gpu-instance-id "$id" --expected-expires-at "$old" \
    --expires-at "$new" > /dev/null 2>&1 & pid=$!
  for _ in $(seq 1 60); do kill -0 "$pid" 2> /dev/null || break; sleep 1; done
  if kill -0 "$pid" 2> /dev/null; then
    kill "$pid" 2> /dev/null
    echo "[lor-guard] running since $run; Lor did not confirm the new expiry within 60 s (it may wait for approval in the Lor app); expiry stays $old" >&2
  elif wait "$pid" && [[ $(get instance "$id" | field expires_at) == "${new%Z}"* ]]; then
    echo "[lor-guard] running since $run; expiry moved from $old to $new ($hours h of running time)" >&2
  else
    echo "[lor-guard] running since $run; could not move the expiry; it stays $old" >&2
  fi
}

case $cmd in
  create) start instance "$@" ;;
  job) start job "$@" ;;
  stop-all)
    for ledger in "$LEDGER" "$JOBS"; do
      [[ -s $ledger ]] || continue
      kind=$(kind_of "$ledger")
      while IFS=$'\t' read -r id name _; do
        [[ $id == id || -z $id ]] && continue
        st=$(state_of "$kind" "$id")
        if [[ -n $st ]] && ! ended "$st"; then
          if [[ $kind == job ]]; then lor compute stop --request-key "$(uuid)" --job-id "$id" > /dev/null 2>&1
          else lor compute instance stop --request-key "$(uuid)" --gpu-instance-id "$id" > /dev/null 2>&1; fi \
            && echo "[lor-guard] stopped $kind $name ($id), was $st" || echo "[lor-guard] could not stop $kind $name ($id): stop it in the Lor app" >&2
        fi
      done < "$ledger"
    done ;;
  committed) printf '%.2f\n' "$(committed)" ;;
  spend)
    total=0
    for ledger in "$LEDGER" "$JOBS"; do
      [[ -s $ledger ]] || continue
      kind=$(kind_of "$ledger")
      while IFS=$'\t' read -r id _; do
        [[ $id == id || -z $id ]] && continue
        total=$(awk -v t="$total" -v a="$(spent_of "$kind" "$id")" 'BEGIN{print t + (a == "" ? 0 : a)}')
      done < "$ledger"
    done
    printf '%.2f\n' "$total" ;;
  *) die "unknown command '$cmd' (create, job, stop-all, spend, committed)" ;;
esac
