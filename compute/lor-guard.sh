#!/usr/bin/env bash
# Start, stop and account for Lor GPU instances inside an approved brief's money cap (unattended runs).
#   compute/lor-guard.sh <paper folder> create --cluster <name|id> --tier preemptible|nonpreemptible --hours <h>
#                        --name <short-name> --resources '<json>' --spec '<json>' [other lor flags, e.g. --egress-allow h]
#   compute/lor-guard.sh <paper folder> stop-all     stop every instance this paper started that is still running
#   compute/lor-guard.sh <paper folder> spend        print what the paper's instances have cost so far (USD)
#   compute/lor-guard.sh <paper folder> committed    print what they have cost, or may still cost while they run (USD)
# The cap check is conservative: a new instance's worst case (whole nodes x node price x hours) plus what earlier
# instances cost (or their worst case while they run) must fit in the brief's '- money cap (compute): $<n>'.
# Every instance gets --expires-at now + hours, so Lor releases it even if nobody comes back.
# In a batch with --money-cap (batch.sh sets PAPER_AUDIT_BATCH), the same check also runs against the batch's cap,
# summed over every paper in the batch, under a lock so two papers cannot both pass it at once.
# Runs started from the human's own lor login get no Lor approval card: this cap check and the expiry are the limits.
set -uo pipefail
die() { echo "[lor-guard] $*" >&2; exit 2; }
[[ $# -ge 2 ]] || die "usage: $0 <paper folder> create|stop-all|spend ..."
P=$1; cmd=$2; shift 2
[[ -f $P/brief.md ]] || die "$P/brief.md not found"
ROOT=$(cd "$(dirname "$0")/.." && pwd)
LEDGER=$P/logs/lor_instances.tsv; mkdir -p "$P/logs"
LOR_BIN=${PAPER_AUDIT_LOR_REAL:-$(command -v lor)}   # the real lor: in unattended runs the agent's PATH has a wrapper
[[ -n $LOR_BIN && -x $LOR_BIN ]] || die "the lor command was not found (sign in with 'lor login' outside the run)"
lor() { "$LOR_BIN" "$@"; }

field() { grep -o "\"$1\": *\"[^\"]*\"" | head -1 | sed -E 's/.*: *"([^"]*)"/\1/'; }
uuid() { uuidgen 2>/dev/null | tr 'A-Z' 'a-z' || cat /proc/sys/kernel/random/uuid; }
state_of() { lor compute instance get --gpu-instance-id "$1" 2>/dev/null | field state; }
spent_of() { lor compute instance get --gpu-instance-id "$1" 2>/dev/null | grep -A3 '"spend"' | field amount; }
ended() { [[ $1 =~ CANCELLED|SUCCEEDED|FAILED|EXPIRED|ENDED|TERMINATED ]]; }

committed() {  # $1 ledger (default this paper's): USD already spent, or still at risk while instances run
  local total=0 id est st amt ledger=${1:-$LEDGER}
  [[ -s $ledger ]] || { echo 0; return; }
  while IFS=$'\t' read -r id _ _ _ _ est _; do
    [[ $id == id || -z $id ]] && continue
    st=$(state_of "$id"); amt=$(spent_of "$id")
    if ended "$st"; then total=$(awk -v t="$total" -v a="${amt:-0}" 'BEGIN{print t + a}')
    else total=$(awk -v t="$total" -v e="$est" -v a="${amt:-0}" 'BEGIN{print t + (e > a ? e : a)}'); fi
  done < "$ledger"
  echo "$total"
}
batch_committed() {  # the same, summed over every paper of the batch
  local total=0 id
  while IFS= read -r id; do
    [[ -n $id ]] || continue
    total=$(awk -v t="$total" -v a="$(committed "$ROOT/papers/$id/logs/lor_instances.tsv")" 'BEGIN{print t + a}')
  done < "$PAPER_AUDIT_BATCH/papers.list"
  echo "$total"
}

case $cmd in
  create)
    cluster="" tier="" hours="" name="" res="" spec="" extra=()
    while [[ $# -gt 0 ]]; do
      case $1 in
        --cluster) cluster=$2; shift 2 ;; --tier) tier=$2; shift 2 ;; --hours) hours=$2; shift 2 ;;
        --name) name=$2; shift 2 ;; --resources) res=$2; shift 2 ;; --spec) spec=$2; shift 2 ;;
        --expires-at|--request-key) die "$1 is set by this script" ;;
        *) extra+=("$1"); shift ;;
      esac
    done
    [[ -n $cluster && -n $hours && -n $name && -n $res && -n $spec ]] || die "create needs --cluster --tier --hours --name --resources --spec"
    [[ $tier == preemptible || $tier == nonpreemptible ]] || die "--tier must be preemptible or nonpreemptible"
    awk -v h="$hours" 'BEGIN{exit !(h > 0 && h <= 24)}' || die "--hours must be between 0 and 24"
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
    workers=$(echo "$res" | grep -oE '"workers" *: *[0-9]+' | grep -oE '[0-9]+$'); workers=${workers:-1}
    est=$(awk -v p="$price" -v g="$gpn" -v h="$hours" -v w="$workers" 'BEGIN{printf "%.2f", p * g * h * w}')
    used=$(committed)
    if awk -v u="$used" -v e="$est" -v c="$cap" 'BEGIN{exit !(u + e > c)}'; then
      echo "[lor-guard] refused: worst case \$$est ($workers node(s) x $gpn GPUs x \$$price/GPU-h x $hours h) + \$$used already committed > money cap \$$cap" >&2
      exit 3
    fi
    if [[ -n ${PAPER_AUDIT_BATCH:-} ]]; then   # the batch's total cap, held under a lock until the ledger line is written
      [[ -s $PAPER_AUDIT_BATCH/money_cap.txt && -s $PAPER_AUDIT_BATCH/papers.list ]] || die "PAPER_AUDIT_BATCH is set but $PAPER_AUDIT_BATCH has no money_cap.txt or papers.list"
      lock=$PAPER_AUDIT_BATCH/.lor_lock
      got=0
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
    if date -u -v+1M +%s > /dev/null 2>&1; then exp=$(date -u -v+"$(awk -v h="$hours" 'BEGIN{printf "%d", h*60}')"M +%Y-%m-%dT%H:%M:%SZ)
    else exp=$(date -u -d "+$(awk -v h="$hours" 'BEGIN{printf "%d", h*60}') minutes" +%Y-%m-%dT%H:%M:%SZ); fi
    echo "[lor-guard] worst case \$$est, committed \$$used, cap \$$cap; expires $exp; starting it (Lor shows no approval card for runs from your own sign-in)" >&2
    out=$(lor compute instance create --request-key "$(uuid)" --name "$name" --cluster "$cluster" --tier "$tier" \
      --expires-at "$exp" --resources "$res" --spec "$spec" "${extra[@]+"${extra[@]}"}" 2>&1); rc=$?
    echo "$out"
    id=$(echo "$out" | field gpu_instance_id)
    [[ -n $id ]] || { echo "[lor-guard] no instance was created (declined, or an error above)" >&2; exit $(( rc ? rc : 4 )); }
    [[ -s $LEDGER ]] || printf 'id\tname\tcluster\ttier\thours\tworst_case_usd\tcreated\n' > "$LEDGER"
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$id" "$name" "$cluster" "$tier" "$hours" "$est" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$LEDGER"
    ;;
  stop-all)
    [[ -s $LEDGER ]] || exit 0
    while IFS=$'\t' read -r id name _; do
      [[ $id == id || -z $id ]] && continue
      st=$(state_of "$id")
      if [[ -n $st ]] && ! ended "$st"; then
        lor compute instance stop --request-key "$(uuid)" --gpu-instance-id "$id" > /dev/null 2>&1 \
          && echo "[lor-guard] stopped $name ($id), was $st" || echo "[lor-guard] could not stop $name ($id): stop it in the Lor app" >&2
      fi
    done < "$LEDGER" ;;
  committed) printf '%.2f\n' "$(committed)" ;;
  spend)
    [[ -s $LEDGER ]] || { echo 0; exit 0; }
    total=0
    while IFS=$'\t' read -r id _; do
      [[ $id == id || -z $id ]] && continue
      total=$(awk -v t="$total" -v a="$(spent_of "$id")" 'BEGIN{print t + (a == "" ? 0 : a)}')
    done < "$LEDGER"
    printf '%.2f\n' "$total" ;;
  *) die "unknown command '$cmd' (create, stop-all, spend, committed)" ;;
esac
