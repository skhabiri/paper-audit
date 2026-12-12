#!/usr/bin/env bash
# Audit an AI paper's main claims and write a fixed-template report.
#
#   ./audit.sh <arXiv ID | arXiv URL | paper.pdf> [--level L0|L1|L2|L3] [--code <git URL | folder>] [--report-only]
#
# Levels run in order up to the one asked for (default L1). L0 and L1 run unattended; L2 and L3 open an
# interactive Claude Code session so you approve commands and the test rule. The report is rewritten at the end.
# Output: papers/<id>/ (see README.md).
set -euo pipefail
cd "$(dirname "$0")"
ROOT=$PWD

usage() { sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
[[ $# -ge 1 ]] || usage
SRC=$1; shift
LEVEL=L1; CODE=""; REPORT_ONLY=0
while [[ $# -gt 0 ]]; do
  case $1 in
    --level) LEVEL=${2:-}; shift 2 ;;
    --code) CODE=${2:-}; shift 2 ;;
    --report-only) REPORT_ONLY=1; shift ;;
    *) usage ;;
  esac
done
[[ $LEVEL =~ ^L[0-3]$ ]] || usage
command -v claude >/dev/null || { echo "[error] the claude CLI is not installed"; exit 1; }

# --- 1. Identify the paper and fetch it --------------------------------------------------------------------
if [[ -f $SRC ]]; then
  ID=$(basename "$SRC" .pdf | tr -c 'A-Za-z0-9._-\n' '_')
else
  ID=$(printf '%s' "$SRC" | sed -E 's#^https?://arxiv.org/(abs|pdf)/##; s#\.pdf$##; s#v[0-9]+$##')
  [[ $ID =~ ^[0-9]{4}\.[0-9]{4,5}$ ]] || { echo "[error] not a file or an arXiv ID: $SRC"; exit 2; }
fi
P=papers/$ID
mkdir -p "$P/paper" "$P/logs"
STAMP=$(date -u +%Y%m%dT%H%M%SZ)

if [[ ! -f $P/paper/paper.pdf ]]; then
  if [[ -f $SRC ]]; then
    cp "$SRC" "$P/paper/paper.pdf"
  else
    echo "[fetch] arXiv $ID"
    curl -sfL "https://arxiv.org/pdf/$ID" -o "$P/paper/paper.pdf"
    if curl -sfL "https://arxiv.org/e-print/$ID" -o "$P/paper/source.tar"; then
      mkdir -p "$P/paper/src"
      tar -xf "$P/paper/source.tar" -C "$P/paper/src" 2>/dev/null \
        || { gunzip -c "$P/paper/source.tar" > "$P/paper/src/main.tex" 2>/dev/null || true; }
      rm -f "$P/paper/source.tar"
    fi
  fi
  echo "fetched $(date -u +%Y-%m-%dT%H:%MZ) from ${SRC}" > "$P/paper/SOURCE.txt"
fi

if [[ -n $CODE && ! -d $P/code ]]; then
  if [[ -d $CODE ]]; then cp -R "$CODE" "$P/code"; else git clone -q "$CODE" "$P/code"; fi
  echo "code from $CODE at $(git -C "$P/code" rev-parse HEAD 2>/dev/null || echo 'no git')" >> "$P/paper/SOURCE.txt"
fi

# --- 2. Run the levels --------------------------------------------------------------------------------------
prompt() {  # the level's instructions, with the paper folder filled in
  sed "s#{{P}}#$P#g; s#{{ID}}#$ID#g" "levels/$1.md"
}

unattended() {  # L0, L1 and the report: no shell beyond git and listing, writes only via Write/Edit
  local name=$1 tools=$2 log="$P/logs/${1}_${STAMP}.jsonl"
  echo "[run] $name  (log: $log)"
  claude -p "$(prompt "$name")" --permission-mode acceptEdits --allowedTools "$tools" \
    --output-format stream-json --verbose > "$log" 2>&1 \
    || { echo "[error] $name failed; see $log"; exit 1; }
}

interactive() {  # L2 and L3: you approve every command and the test rule
  local name=$1
  echo "[run] $name (interactive: approve commands as they come; type /exit when the level file is written)"
  claude "$(prompt "$name")"
}

READ_TOOLS="Read Glob Grep Write Edit Bash(ls:*) Bash(find:*) Bash(wc:*)"
CODE_TOOLS="$READ_TOOLS WebSearch WebFetch Bash(git clone:*) Bash(git -C:*) Bash(git log:*) Bash(git rev-parse:*) Bash(unzip:*)"

if (( ! REPORT_ONLY )); then
  [[ -s $P/L0_read.md ]] || unattended L0_read "$READ_TOOLS"
  if [[ $LEVEL != L0 ]]; then [[ -s $P/L1_code.md ]] || unattended L1_code "$CODE_TOOLS"; fi
  if [[ $LEVEL == L2 || $LEVEL == L3 ]]; then [[ -s $P/L2_reproduce.md ]] || interactive L2_reproduce; fi
  if [[ $LEVEL == L3 ]]; then interactive L3_test; fi
fi
unattended report "$READ_TOOLS"

echo
echo "[done] $P/report.md"
grep -A12 '^## 1\. Summary' "$P/report.md" 2>/dev/null || true
