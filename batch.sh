#!/usr/bin/env bash
# Audit a list of papers with audit.sh, one call per paper, and write a summary (and, for triage, a ranking).
#
#   ./batch.sh <list file> [--level L0|L1|L2|L3] [--jobs <n>] [--name <batch name>] [--redo] [--no-rank]
#              [--docker] [--money-cap <usd>] [audit.sh options for every paper: --model, --compute, --gpu, --host, --unattended,
#               --no-container, --accept-defaults, --reuse, --review-model]
#   ./batch.sh <list file> --status [--name <batch name>]
#
# The list has one paper per line: an arXiv ID, an arXiv URL or a PDF path, then that paper's own audit.sh options
# (quoted as in a shell, e.g.  2605.04230 --level L3 --code https://github.com/SimonDufLab/LLQR --claim "Table 1").
# Blank lines and lines starting with # are skipped. A --level on a paper's line is that paper's level; the others
# use the batch's --level (default L1: triage, read the paper and the code). --docker runs each paper through
# docker-audit.sh (the container) instead of audit.sh; unattended L2/L3 needs it, or --no-container.
# --money-cap: the most the whole batch may spend on Lor GPUs; needed when an L2/L3 paper may use Lor.
# Each paper runs in its own audit.sh call: one that fails or stops for you does not stop the others.
# A paper whose level file already exists is skipped (--redo runs it again). Output: batches/<name>/
# (summary.md, ranking.md of the papers run to L0/L1, and one log per paper).
set -uo pipefail
cd "$(dirname "$0")"

die()  { echo "[batch] error: $1" >&2; shift; for l in "$@"; do echo "        $l" >&2; done; exit 1; }
usage() { sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//' >&2; [[ -n ${1:-} ]] && { echo >&2; die "$1"; }; exit 2; }

# --- Arguments ---------------------------------------------------------------------------------------------
[[ $# -ge 1 ]] || usage "no list file given. Example: ./batch.sh papers.txt"
LIST=$1; shift
[[ $LIST == -* ]] && usage "the first argument must be the list file, got the option '$LIST'"
[[ -f $LIST ]] || die "list file not found: $LIST"
LEVEL=L1; JOBS=1; NAME=""; REDO=0; RANK=1; STATUS=0; PASS=(); UNATTENDED=0; DOCKER=0; NO_CONTAINER=0; MONEY_CAP=""; LOR_ALL=0
need_value() { [[ -n ${2:-} && ${2:-} != --* ]] || usage "$1 needs a value"; }
while [[ $# -gt 0 ]]; do
  case $1 in
    --level) need_value "$1" "${2:-}"; LEVEL=$2; shift 2 ;;
    --jobs)  need_value "$1" "${2:-}"; JOBS=$2; shift 2 ;;
    --name)  need_value "$1" "${2:-}"; NAME=$2; shift 2 ;;
    --redo) REDO=1; shift ;;
    --no-rank) RANK=0; shift ;;
    --docker) DOCKER=1; shift ;;
    --money-cap) need_value "$1" "${2:-}"; MONEY_CAP=${2#\$}; shift 2 ;;
    --status) STATUS=1; shift ;;
    --model|--compute|--gpu|--host|--review-model) need_value "$1" "${2:-}"; PASS+=("$1" "$2")
      [[ $1 == --compute && ( $2 == lor || $2 == mirendil ) ]] && LOR_ALL=1; shift 2 ;;
    --unattended) UNATTENDED=1; PASS+=("$1"); shift ;;
    --no-container) NO_CONTAINER=1; PASS+=("$1"); shift ;;
    --accept-defaults|--reuse) PASS+=("$1"); shift ;;
    --code|--claim) usage "$1 is per paper: put it on that paper's line in $LIST" ;;
    *) usage "unknown option '$1'" ;;
  esac
done
[[ $LEVEL =~ ^L[0-3]$ ]] || usage "--level must be L0, L1, L2 or L3, got '$LEVEL'"
[[ $JOBS =~ ^[1-9][0-9]*$ ]] || usage "--jobs must be a whole number of at least 1, got '$JOBS'"
[[ -z $MONEY_CAP || $MONEY_CAP =~ ^[0-9]+(\.[0-9]+)?$ ]] || usage "--money-cap takes an amount in USD, got '$MONEY_CAP'"
(( DOCKER && NO_CONTAINER )) && usage "--docker and --no-container contradict each other: pick one"
if (( DOCKER )); then RUNNER=./docker-audit.sh; else RUNNER=./audit.sh; fi
if (( DOCKER && ! STATUS )) && [[ -z ${CLAUDE_CODE_OAUTH_TOKEN:-}${ANTHROPIC_API_KEY:-} ]] \
   && [[ ! -s ${PAPER_AUDIT_TOKEN_FILE:-$HOME/.config/paper-audit/token} ]]; then   # checked once, not per paper
  die "--docker needs your credential, and none is set." \
    "Set CLAUDE_CODE_OAUTH_TOKEN or ANTHROPIC_API_KEY, or save the token to ~/.config/paper-audit/token (chmod 600)." \
    "How: run ./docker-audit.sh with no credential set; its message gives the steps."
fi
NAME=${NAME:-$(basename "$LIST" | sed 's/\.[^.]*$//')}
[[ $NAME =~ ^[A-Za-z0-9._-]+$ ]] || usage "--name may use letters, digits, '.', '_' and '-' only, got '$NAME'"
B=batches/$NAME; mkdir -p "$B/logs"
level_file() { case $1 in L0) echo L0_read ;; L1) echo L1_code ;; L2) echo L2_reproduce ;; L3) echo L3_test ;; esac; }

# --- The list: one paper per line, its own options parsed with shell quoting (xargs: nothing is executed) ----
IDS=(); ARGS=(); LEVELS=(); LORS=()   # ARGS[i]: that paper's audit.sh arguments, NUL-separated, in a file; LEVELS[i]: its level
n=0
while IFS= read -r line || [[ -n $line ]]; do
  line=${line%$'\r'}
  [[ -z ${line//[[:space:]]/} || $line =~ ^[[:space:]]*# ]] && continue
  f="$B/logs/.args_$n"
  printf '%s' "$line" | xargs printf '%s\0' > "$f" 2> /dev/null || die "cannot read line: $line" "Check its quotes."
  src=$(tr '\0' '\n' < "$f" | head -1)
  id=$(printf '%s' "$src" | sed -E 's#^https?://(www\.)?arxiv\.org/(abs|pdf)/##; s#\.pdf$##; s#v[0-9]+$##')
  [[ -f $src ]] && id=$(basename "$src" .pdf | tr -c 'A-Za-z0-9._\n-' '_')
  [[ -f $src || $id =~ ^[0-9]{4}\.[0-9]{4,5}$ || ( -d papers/$src && $src != */* ) ]] || \
    die "not a file or an arXiv ID: '$src' (in $(basename "$LIST"))." "Use an ID like 2604.01342, an arXiv link, or the path to a PDF that exists."
  [[ -d papers/$src && $src != */* ]] && id=$src
  for seen in "${IDS[@]+"${IDS[@]}"}"; do [[ $seen == "$id" ]] && die "$id is listed twice in $LIST"; done
  lv=$LEVEL; rest=(); prev=""   # a --level on the line is this paper's level; it is taken out of its arguments
  while IFS= read -r -d '' a; do
    if [[ $prev == --level ]]; then lv=$a; prev=""; continue; fi
    if [[ $a == --level ]]; then prev=$a; continue; fi
    rest+=("$a"); prev=""
  done < "$f"
  [[ $prev == --level ]] && die "$id: --level on its line needs a value"
  [[ $lv =~ ^L[0-3]$ ]] || die "$id: --level must be L0, L1, L2 or L3, got '$lv'"
  printf '%s\0' "${rest[@]}" > "$f"
  uses_lor=$LOR_ALL; p=""   # this paper's own --compute overrides the batch's (audit.sh takes the last one)
  for a in "${rest[@]}"; do [[ $p == --compute ]] && { [[ $a == lor || $a == mirendil ]] && uses_lor=1 || uses_lor=0; }; p=$a; done
  [[ $lv == L2 || $lv == L3 ]] || uses_lor=0
  IDS+=("$id"); ARGS+=("$f"); LEVELS+=("$lv"); LORS+=("$uses_lor"); n=$((n + 1))
done < "$LIST"
(( n > 0 )) || die "$LIST lists no papers."
deep=0; for lv in "${LEVELS[@]}"; do [[ $lv == L2 || $lv == L3 ]] && deep=$((deep + 1)); done
if (( deep && ! STATUS )); then
  (( UNATTENDED )) || usage "$deep paper(s) asked for L2/L3, which in a batch needs --unattended (interactive L2/L3 opens a session per paper: run those one by one)."
  (( DOCKER || NO_CONTAINER )) || usage "unattended L2/L3 runs commands nobody approves: add --docker (the container, recommended) or --no-container (your machine, as you)."
  lor_n=0; for u in "${LORS[@]}"; do (( u )) && lor_n=$((lor_n + 1)); done
  if (( lor_n )) && [[ -z $MONEY_CAP ]]; then
    usage "$lor_n paper(s) may start Lor GPU machines: give the batch a total with --money-cap <usd>. Each brief's cap still applies to its own paper."
  fi
  (( JOBS > 1 )) && echo "[batch] note: --jobs $JOBS may run L2/L3 of several papers at once on the same compute target. Make sure it has room." >&2
fi

notify() {  # $1 message: runs $PAPER_AUDIT_NOTIFY (if set), as audit.sh does
  [[ -n ${PAPER_AUDIT_NOTIFY:-} ]] || return 0
  ( PAPER_AUDIT_MESSAGE=$1 bash -c "$PAPER_AUDIT_NOTIFY" paper-audit-notify "$1" ) > /dev/null 2>&1 < /dev/null &
}
lor_committed() {  # USD spent or still at risk on Lor by the batch's papers (asks Lor; only papers with machines)
  local total=0 id
  for id in "${IDS[@]}"; do
    [[ -s papers/$id/logs/lor_instances.tsv || -s papers/$id/logs/lor_jobs.tsv ]] || continue
    total=$(awk -v t="$total" -v a="$(compute/lor-guard.sh "papers/$id" committed 2> /dev/null || echo 0)" 'BEGIN{print t + a}')
  done
  printf '%.2f' "$total"
}
LIMIT_HEAD="# Blocked: Claude usage limit"
limited() { [[ $(head -1 "papers/$1/BLOCKED.md" 2> /dev/null) == "$LIMIT_HEAD" ]]; }

# --- Summary: one row per paper, from what audit.sh left in papers/<id>/ -------------------------------------
title_of() { [[ -s papers/$1/L0_read.md ]] && sed -n '1s/^# *//p' "papers/$1/L0_read.md" | sed 's/^L0[^:]*: *//' | cut -c1-70; }
reached() { local r="-"; for f in L0_read L1_code L2_reproduce L3_test; do [[ -s papers/$1/$f.md ]] && r=${f%%_*}; done; echo "$r"; }
verdicts() {  # the verdict column of the report's summary table, counted
  [[ -s papers/$1/report.md ]] || { echo "-"; return; }
  sed -n '/^## 1\. Summary/,/^## 2\./p' "papers/$1/report.md" | grep '^| C[0-9]' | sed 's/\\|//g' | awk -F'|' '{print $3}' |
    sed -E 's/\*//g; s/^ *//' | awk '{v=tolower($0)
      if (v ~ /^does not hold/) d++; else if (v ~ /^holds/) h++; else if (v ~ /^inconclusive/) i++; else t++}
      END {s=""; if (h) s=s h " holds, "; if (d) s=s d " does not hold, "; if (i) s=s i " inconclusive, ";
           if (t) s=s t " not tested, "; sub(/, $/, "", s); print (s == "" ? "-" : s)}'
}
next_step() {  # what the human does next for this paper
  local id=$1 rc=$2 P=papers/$1
  case $rc in
    skip) echo "already done (--redo to run again)" ;;
    0) echo "done" ;;
    3) if limited "$id"; then echo "Claude usage limit: run the batch again after it resets"
       elif [[ -s $P/BLOCKED.md ]]; then echo "blocked: read $P/BLOCKED.md"
       elif [[ -s $P/brief.md ]] && ! grep -q . "approvals/$id.txt" 2> /dev/null; then echo "review $P/brief.md, then ./audit.sh $id --approve brief"
       else echo "waiting for you: ./audit.sh $id --status"; fi ;;
    run) echo "running" ;;
    -) echo "not run yet" ;;
    limit) echo "not started: Claude usage limit (run the batch again after it resets)" ;;
    cap) echo "not started: the batch's money cap is used up" ;;
    *) echo "failed (exit $rc): see $B/logs/$id.log" ;;
  esac
}
cost_of() { [[ -s $B/logs/$1.log ]] && grep -o 'cost (USD, API terms): [0-9.]*' "$B/logs/$1.log" | awk '{s += $NF} END {if (NR) printf "%.2f", s}'; }
write_summary() {
  {
    echo "# Batch: $NAME"
    echo
    echo "List: \`$(basename "$LIST")\`. Default level: $LEVEL. Run with \`$RUNNER\`, options for every paper: \`${PASS[*]:-none}\`. Updated $(date -u +%Y-%m-%dT%H:%MZ)."
    echo
    echo "| Paper | Title | Asked | Reached | Outcome / next step | Verdicts | Agent cost (USD, API terms) |"
    echo "|---|---|---|---|---|---|---|"
    local i rc
    for i in "${!IDS[@]}"; do
      id=${IDS[$i]}; rc=$(cat "$B/logs/.rc_$id" 2> /dev/null || echo "-")
      echo "| [$id](../../papers/$id/report.md) | $(title_of "$id" | sed 's/|/\\|/g') | ${LEVELS[$i]} | $(reached "$id") | $(next_step "$id" "$rc") | $(verdicts "$id") | $(cost_of "$id") |"
    done
    echo
    echo "Verdicts come from each paper's \`report.md\`; a claim is only tested at L3. Logs: \`$B/logs/<id>.log\`."
    [[ -s $B/ranking.md ]] && echo "Which claims to test next: [ranking.md](ranking.md)."
    [[ -n $MONEY_CAP ]] && echo "Lor compute: \$$(lor_committed) spent or committed of the batch's money cap \$$MONEY_CAP."
  } > "$B/summary.md"
}

if (( STATUS )); then
  write_summary; cat "$B/summary.md"; exit 0
fi

# --- Run: up to --jobs papers at a time ----------------------------------------------------------------------
echo "[batch] $NAME: $n paper(s) ($(printf '%s\n' "${LEVELS[@]}" | sort | uniq -c | awk '{printf "%s%s at %s", (NR > 1 ? ", " : ""), $1, $2}')), $JOBS at a time, with $RUNNER. Summary: $B/summary.md"
run_one() {  # $1 index
  local id=${IDS[$1]} f=${ARGS[$1]} lv=${LEVELS[$1]} args=() a
  while IFS= read -r -d '' a; do args+=("$a"); done < "$f"
  echo "run" > "$B/logs/.rc_$id"
  {
    echo "[batch] $(date -u +%Y-%m-%dT%H:%M:%SZ) $RUNNER ${args[*]} --level $lv ${PASS[*]:-}"
    "$RUNNER" "${args[@]}" --level "$lv" "${PASS[@]+"${PASS[@]}"}" < /dev/null
    rc=$?
    echo "[batch] $(date -u +%Y-%m-%dT%H:%M:%SZ) exit $rc"
    echo "$rc" > "$B/logs/.rc_$id"
    (( rc == 3 )) && limited "$id" && touch "$B/logs/.limit"
  } > "$B/logs/$id.log" 2>&1
}
rm -f "$B/logs/.limit"
if [[ -n $MONEY_CAP ]]; then   # read by compute/lor-guard.sh in every paper's run
  echo "$MONEY_CAP" > "$B/money_cap.txt"; printf '%s\n' "${IDS[@]}" > "$B/papers.list"
  export PAPER_AUDIT_BATCH=$PWD/$B
fi
running=0
for i in "${!IDS[@]}"; do
  id=${IDS[$i]}
  lf=$(level_file "${LEVELS[$i]}")
  if (( ! REDO )) && [[ -s papers/$id/$lf.md ]]; then
    echo "skip" > "$B/logs/.rc_$id"; echo "[batch] $id: $lf.md exists, skipped"; continue
  fi
  while (( running >= JOBS )); do sleep 5; running=$(jobs -rp | wc -l | tr -d ' '); done
  if [[ -f $B/logs/.limit ]]; then   # one paper hit the Claude usage limit: the next would too
    echo "limit" > "$B/logs/.rc_$id"; echo "[batch] $id: not started (Claude usage limit)"; continue
  fi
  if (( ${LORS[$i]} )) && awk -v u="$(lor_committed)" -v c="$MONEY_CAP" 'BEGIN{exit !(u >= c)}'; then
    echo "cap" > "$B/logs/.rc_$id"; echo "[batch] $id: not started (the batch's money cap \$$MONEY_CAP is used up)"; continue
  fi
  echo "[batch] $id: started at ${LEVELS[$i]} (log: $B/logs/$id.log)"
  run_one "$i" &
  running=$((running + 1))
done
wait
for id in "${IDS[@]}"; do echo "[batch] $id: $(next_step "$id" "$(cat "$B/logs/.rc_$id" 2> /dev/null || echo -)")"; done

# --- Triage ranking: one agent reads the L0/L1 of the papers asked for at L0 or L1 and ranks their claims ------
if (( RANK )); then
  have=(); for i in "${!IDS[@]}"; do id=${IDS[$i]}
    [[ ${LEVELS[$i]} == L0 || ${LEVELS[$i]} == L1 ]] || continue
    [[ -s papers/$id/L1_code.md || -s papers/$id/L0_read.md ]] && have+=("papers/$id"); done
  if (( ${#have[@]} )); then
    echo "[batch] ranking the claims of ${#have[@]} paper(s): $B/ranking.md"
    text=$(sed -e "s#{{BATCH}}#$B#g" -e "s#{{PAPERS}}#${have[*]}#g" levels/batch_rank.md)
    if claude -p "$text" --permission-mode acceptEdits --allowedTools "Read Glob Grep Write" \
         --output-format stream-json --verbose > "$B/logs/ranking.jsonl" 2>&1 && [[ -s $B/ranking.md ]]; then
      grep -o '"total_cost_usd":[0-9.]*' "$B/logs/ranking.jsonl" | tail -1 | sed 's/"total_cost_usd":/  ranking cost (USD, API terms): /'
    else
      echo "[batch] the ranking agent did not write $B/ranking.md (log: $B/logs/ranking.jsonl). The summary is complete without it." >&2
    fi
  fi
fi
write_summary
failed=0; waits=0; done_n=0
for id in "${IDS[@]}"; do
  case $(cat "$B/logs/.rc_$id" 2> /dev/null) in 0|skip) done_n=$((done_n + 1)) ;; 3|limit|cap) waits=$((waits + 1)) ;; *) failed=$((failed + 1)) ;; esac
done
msg="paper-audit batch $NAME: $done_n done, $waits waiting for you, $failed failed"
[[ -f $B/logs/.limit ]] && msg="$msg (stopped at a Claude usage limit)"
notify "$msg"
echo "[batch] done. Summary: $B/summary.md"
(( failed == 0 )) || { echo "[batch] $failed paper(s) failed: see the summary." >&2; exit 1; }
