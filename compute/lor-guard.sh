#!/usr/bin/env bash
# Start, stop and account for Lor GPU instances and jobs inside an approved brief's money cap (unattended runs).
#   compute/lor-guard.sh <paper folder> create --cluster <name|id> --tier preemptible|nonpreemptible --hours <h>
#                        --name <short-name> --resources '<json>' --spec '<json>' [other lor flags, e.g. --egress-allow h]
#       a GPU instance (lor compute instance create): held until stopped or --hours, for work run over ssh
#   compute/lor-guard.sh <paper folder> job --cluster <name|id> --tier preemptible|nonpreemptible --hours <max h>
#                        [--estimate-hours <h>] --name <short-name> --resources '<json>' --spec '<json>' [other lor flags]
#       a job (lor compute create): an image and a command that end on their own; Lor stops it at --hours
#   compute/lor-guard.sh <paper folder> stop-all     stop every instance and cancel every job this paper started that still runs
#   compute/lor-guard.sh <paper folder> spend        print what the paper's instances and jobs have cost so far (USD)
#   compute/lor-guard.sh <paper folder> committed    print what they have cost, or may still cost while they run (USD)
# The cap check is conservative: a new run's worst case (whole nodes x node price x hours) plus what earlier runs
# cost (or their worst case while they run) must fit in the brief's '- money cap (compute): $<n>', and the worst case
# must fit in the Lor balance. Every instance gets --expires-at now + hours and every job --max-runtime-seconds, so
# Lor ends it even if nobody comes back.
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
  local cluster="" tier="" hours="" estimate="" name="" res="" spec="" extra=()
  while [[ $# -gt 0 ]]; do
    case $1 in
      --cluster) cluster=$2; shift 2 ;; --tier) tier=$2; shift 2 ;; --hours) hours=$2; shift 2 ;;
      --estimate-hours) estimate=$2; shift 2 ;;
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
