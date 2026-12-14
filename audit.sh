#!/usr/bin/env bash
# Audit an AI paper's main claims and write a fixed-template report.
#
#   ./audit.sh <arXiv ID | arXiv URL | paper.pdf> [--level L0|L1|L2|L3] [--code <git URL | folder>]
#              [--claim "<claim text or table/figure reference>"]... [--model <name>] [--report-only]
#              [--compute local|ssh|colab|runpod|lor|aws|azure|gcp] [--gpu <model>] [--host <ssh host>]
#
# Levels run in order up to the one asked for (default L1); finished levels are skipped. L0 and L1 run
# unattended; L2 and L3 open an interactive Claude Code session so you approve commands and the test rule.
# The report is rewritten at the end of every call. Output: papers/<id>/ (see README.md).
set -euo pipefail
cd "$(dirname "$0")"

die()  { echo "[error] $1" >&2; shift; for line in "$@"; do echo "        $line" >&2; done; exit 1; }
warn() { echo "[warn] $*" >&2; }
usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//' >&2; [[ -n ${1:-} ]] && echo >&2 && die "$1"; exit 2; }

# --- 1. Arguments and requirements ----------------------------------------------------------------------
[[ $# -ge 1 ]] || usage "no paper given. Example: ./audit.sh 2604.01342"
SRC=$1; shift
[[ $SRC == -* ]] && usage "the first argument must be the paper, got the option '$SRC'"
LEVEL=L1; CODE=""; REPORT_ONLY=0; CLAIMS=(); MODEL_ARGS=(); COMPUTE=""; GPU=""; HOST=""
need_value() { [[ -n ${2:-} && ${2:-} != --* ]] || usage "$1 needs a value"; }
while [[ $# -gt 0 ]]; do
  case $1 in
    --level) need_value "$1" "${2:-}"; LEVEL=$2; shift 2 ;;
    --code)  need_value "$1" "${2:-}"; CODE=$2; shift 2 ;;
    --claim) need_value "$1" "${2:-}"; CLAIMS+=("$2"); shift 2 ;;
    --model) need_value "$1" "${2:-}"; MODEL_ARGS=(--model "$2"); shift 2 ;;
    --compute) need_value "$1" "${2:-}"; COMPUTE=$2; shift 2 ;;
    --gpu)   need_value "$1" "${2:-}"; GPU=$2; shift 2 ;;
    --host)  need_value "$1" "${2:-}"; HOST=$2; shift 2 ;;
    --report-only) REPORT_ONLY=1; shift ;;
    *) usage "unknown option '$1'" ;;
  esac
done
[[ $LEVEL =~ ^L[0-3]$ ]] || usage "--level must be L0, L1, L2 or L3, got '$LEVEL'"

command -v claude >/dev/null || die "the claude command was not found." \
  "Install Claude Code (https://claude.com/claude-code), then run 'claude' once to sign in."
for tool in git curl; do command -v $tool >/dev/null || die "the $tool command was not found; install it and rerun."; done
if [[ $LEVEL == L2 || $LEVEL == L3 ]] && ! command -v uv >/dev/null; then
  warn "uv was not found; L2/L3 use it for Python environments (https://docs.astral.sh/uv/)."
fi

# --- 2. Identify the paper and fetch it -----------------------------------------------------------------
if [[ -f $SRC ]]; then
  [[ $(head -c 4 "$SRC") == "%PDF" ]] || die "$SRC is not a PDF file." "Pass the paper as a PDF or an arXiv ID."
  ID=$(basename "$SRC" .pdf | tr -c 'A-Za-z0-9._\n-' '_')
else
  ID=$(printf '%s' "$SRC" | sed -E 's#^https?://(www\.)?arxiv\.org/(abs|pdf)/##; s#\.pdf$##; s#v[0-9]+$##')
  [[ $ID =~ ^[0-9]{4}\.[0-9]{4,5}$ ]] || die "not a file or an arXiv ID: '$SRC'." \
    "Use an ID like 2604.01342, a link like https://arxiv.org/abs/2604.01342, or the path to a PDF that exists."
fi
P=papers/$ID
(( REPORT_ONLY )) && ! ls "$P"/L[0-3]_*.md >/dev/null 2>&1 && die "nothing to report: $P has no level files yet." "Run ./audit.sh $SRC first."
[[ -d $P ]] || trap '[[ -s $P/paper/paper.pdf ]] || rm -rf "$P"' EXIT   # a failed first fetch leaves nothing behind
mkdir -p "$P/paper" "$P/logs"
STAMP=$(date -u +%Y%m%dT%H%M%SZ)

if [[ ! -f $P/paper/paper.pdf ]]; then
  if [[ -f $SRC ]]; then
    cp "$SRC" "$P/paper/paper.pdf"
  else
    echo "[fetch] arXiv $ID"
    curl -sfL --retry 2 "https://arxiv.org/pdf/$ID" -o "$P/paper/paper.pdf" || { rm -f "$P/paper/paper.pdf"; die \
      "could not download arXiv $ID." "Check the ID at https://arxiv.org/abs/$ID and your network," \
      "or download the PDF yourself and run: ./audit.sh <path to the PDF>"; }
    [[ $(head -c 4 "$P/paper/paper.pdf") == "%PDF" ]] || { rm -f "$P/paper/paper.pdf"; die \
      "arXiv $ID did not return a PDF (probably a block or error page)." \
      "Wait a few minutes and rerun, or download the PDF in a browser and pass its path."; }
    if curl -sfL "https://arxiv.org/e-print/$ID" -o "$P/paper/source.tar"; then
      mkdir -p "$P/paper/src"
      tar -xf "$P/paper/source.tar" -C "$P/paper/src" 2>/dev/null \
        || gunzip -c "$P/paper/source.tar" > "$P/paper/src/main.tex" 2>/dev/null \
        || { rm -rf "$P/paper/src"; warn "could not unpack the LaTeX source of $ID; the PDF will be used."; }
      rm -f "$P/paper/source.tar"
    else
      warn "arXiv has no LaTeX source for $ID; the PDF will be used."
    fi
  fi
  echo "fetched $(date -u +%Y-%m-%dT%H:%MZ) from ${SRC}" > "$P/paper/SOURCE.txt"
fi

if [[ -n $CODE ]]; then
  if [[ -d $P/code ]]; then
    warn "--code ignored: $P/code already exists. Delete that folder to replace it."
  elif [[ -d $CODE ]]; then
    cp -R "$CODE" "$P/code"
    if [[ -d $P/code/.git ]]; then sha="at commit $(git -C "$P/code" rev-parse HEAD)"; else sha="not a git repository, no commit"; fi
    echo "code copied from a local folder named '$(basename "$CODE")', $sha" >> "$P/paper/SOURCE.txt"
  elif [[ $CODE =~ ^(https?://|git@) ]]; then
    echo "[fetch] code from $CODE"
    GIT_TERMINAL_PROMPT=0 git clone -q "$CODE" "$P/code" || { rm -rf "$P/code"; die "could not clone $CODE." \
      "Check the URL in a browser. For a private repository, clone it yourself and pass the folder with --code."; }
    echo "code cloned from $CODE at $(git -C "$P/code" rev-parse HEAD)" >> "$P/paper/SOURCE.txt"
  else
    die "--code folder does not exist: '$CODE'." "Pass an existing folder or a git URL (https://... or git@...)."
  fi
fi

# --- Compute for L2/L3: saved in compute.txt so later calls reuse it; options given now override it -------
if [[ -f $P/compute.txt ]]; then
  eval "$(grep -E '^(COMPUTE|GPU|HOST)_SAVED=' "$P/compute.txt")"   # not source <(...): bash 3.2 on macOS
  COMPUTE=${COMPUTE:-${COMPUTE_SAVED:-}}; GPU=${GPU:-${GPU_SAVED:-}}; HOST=${HOST:-${HOST_SAVED:-}}
fi
COMPUTE=${COMPUTE:-local}; [[ $COMPUTE == mirendil ]] && COMPUTE=lor
[[ -f compute/$COMPUTE.md && $COMPUTE != common ]] || die "unknown --compute target '$COMPUTE'." \
  "Choose one of: $(ls compute | sed 's/\.md$//' | grep -v '^common$' | tr '\n' ' ')(mirendil = lor)." \
  "For any other machine you can reach by SSH, use --compute ssh --host <name from ~/.ssh/config>."
if [[ $COMPUTE == ssh && -z $HOST ]]; then
  die "--compute ssh needs --host <name>." "Add the machine to ~/.ssh/config, then pass its name, e.g. --host my-gpu-box."
fi
if [[ $GPU =~ [Tt][Pp][Uu] && ! $COMPUTE =~ ^(colab|gcp|ssh)$ ]]; then
  die "TPUs are not available on '$COMPUTE'." "Use --compute colab or --compute gcp (or ssh to a TPU VM you started)."
fi
case $COMPUTE in  # the command line tool each target's runbook uses
  runpod) cli=runpodctl ;; lor) cli=lor ;; aws) cli=aws ;; azure) cli=az ;; gcp) cli=gcloud ;; *) cli="" ;;
esac
if [[ -n $cli ]] && ! command -v "$cli" >/dev/null && [[ $LEVEL == L2 || $LEVEL == L3 ]]; then
  warn "the $cli command was not found; the agent cannot start or reach $COMPUTE machines without it." \
       "Install it and sign in, or start the machine yourself and use --compute ssh --host <name>."
fi
if [[ $COMPUTE != local || -n $GPU ]] && [[ $LEVEL == L0 || $LEVEL == L1 ]] && (( ! REPORT_ONLY )); then
  warn "--compute/--gpu are used by L2 and L3 only; saved for later runs of this paper."
fi
printf 'COMPUTE_SAVED=%q\nGPU_SAVED=%q\nHOST_SAVED=%q\n' "$COMPUTE" "$GPU" "$HOST" > "$P/compute.txt"

if (( ${#CLAIMS[@]} )); then  # claims you want covered; L0 must include them (repeats add to the list)
  for c in "${CLAIMS[@]}"; do grep -qxF -- "- $c" "$P/focus.md" 2>/dev/null || echo "- $c" >> "$P/focus.md"; done
  [[ -s $P/L0_read.md ]] && warn "new --claim given but L0 is already done; delete $P/L0_read.md and $P/L1_code.md to include it."
fi

# --- 3. Run the levels ----------------------------------------------------------------------------------
prompt() {  # the level's instructions, with the paper folder filled in
  sed "s#{{P}}#$P#g; s#{{ID}}#$ID#g; s#{{COMPUTE}}#$COMPUTE#g; s#{{GPU}}#${GPU:-not set, choose from the L1 needs}#g; s#{{HOST}}#${HOST:-none}#g" "levels/$1.md"
}

agent_outcome() {  # the agent's last message and cost, from its stream-json log
  local res; res=$(grep '"type":"result"' "$1" | tail -1)
  [[ -n $res ]] || { tail -5 "$1"; return; }
  printf '%s\n' "$res" | grep -o '"result":"[^"]\{0,255\}' | sed 's/^"result":"/  agent: /; s/\\n/ /g'
  printf '%s\n' "$res" | grep -o '"total_cost_usd":[0-9.]*' | sed 's/"total_cost_usd":/  cost (USD, API terms): /'
}

check_written() {  # $1 level name, $2 file it must write, $3 log
  [[ -s $P/$2 ]] && return
  die "$1 finished but did not write $P/$2." "See the log: ${3:-the interactive session above}" \
    "${3:+$(agent_outcome "$3" | head -2)}" \
    "Common causes: not signed in (run 'claude'), usage limit reached, or the session was closed early. Rerun when fixed."
}

unattended() {  # L0, L1 and the report: limited tools, no approvals needed
  local name=$1 out=$2 tools=$3 log="$P/logs/${1}_${STAMP}.jsonl"
  echo "[run] $name  (log: $log)"
  if ! claude -p "$(prompt "$name")" "${MODEL_ARGS[@]+"${MODEL_ARGS[@]}"}" --permission-mode acceptEdits \
      --allowedTools "$tools" --output-format stream-json --verbose > "$log" 2>&1; then
    die "$name failed." "Log: $log" "$(agent_outcome "$log")" \
      "Common causes: not signed in (run 'claude'), usage limit reached, unknown --model name, no network."
  fi
  agent_outcome "$log" | grep cost || true
  check_written "$name" "$out" "$log"
}

interactive() {  # L2 and L3: you approve every command and the test rule
  local name=$1 out=$2
  echo "[run] $name (interactive: approve commands as they come; when $out is written and no background job is left, type /exit)"
  claude "$(prompt "$name")" "${MODEL_ARGS[@]+"${MODEL_ARGS[@]}"}" || warn "the $name session ended with an error."
  check_written "$name" "$out"
}

READ_TOOLS="Read Glob Grep Write Edit Bash(ls:*) Bash(find:*) Bash(wc:*)"
CODE_TOOLS="$READ_TOOLS WebSearch WebFetch Bash(git clone:*) Bash(git -C:*) Bash(git log:*) Bash(git rev-parse:*) Bash(unzip:*)"

if (( ! REPORT_ONLY )); then
  [[ -s $P/L0_read.md ]] || unattended L0_read L0_read.md "$READ_TOOLS"
  if [[ $LEVEL != L0 ]]; then [[ -s $P/L1_code.md ]] || unattended L1_code L1_code.md "$CODE_TOOLS"; fi
  if [[ $LEVEL == L2 || $LEVEL == L3 ]]; then [[ -s $P/L2_reproduce.md ]] || interactive L2_reproduce L2_reproduce.md; fi
  if [[ $LEVEL == L3 ]]; then interactive L3_test L3_test.md; fi
fi
# keep the previous report until the new one is written; put it back if this step fails or is interrupted
[[ -s $P/report.md ]] && mv "$P/report.md" "$P/report.prev.md"
trap '[[ ! -s $P/report.md && -s $P/report.prev.md ]] && mv "$P/report.prev.md" "$P/report.md" && echo "[warn] previous report kept" >&2' EXIT
unattended report report.md "$READ_TOOLS"
rm -f "$P/report.prev.md"

echo
echo "[done] $P/report.md"
sed -n '/^## 1\. Summary/,/^## 2\./p' "$P/report.md" | sed '$d'
