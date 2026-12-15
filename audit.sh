#!/usr/bin/env bash
# Audit an AI paper's main claims and write a fixed-template report.
#
#   ./audit.sh <arXiv ID | arXiv URL | paper.pdf> [--level L0|L1|L2|L3] [--code <git URL | folder>]
#              [--claim "<claim text or table/figure reference>"]... [--model <name>] [--report-only]
#              [--compute local|ssh|colab|runpod|lor|aws|azure|gcp] [--gpu <model>] [--host <ssh host>]
#              [--unattended [--no-container] [--accept-defaults] [--review-model <name>]]
#              [--reuse] [--approve brief|rule] [--extend <hours>] [--status]
#
# Levels run in order up to the one asked for (default L1). Earlier levels that are done are kept as its inputs. The
# level asked for runs from its start (its earlier file, and the later levels built on it, go to logs/); with --reuse
# it builds on the earlier work instead. With --unattended, an agent makes that choice. L0 and L1 run unattended;
# L2 and L3 open an interactive Claude Code session so you approve commands and the test rule. With --unattended,
# L2 and L3 run without a session, inside an approved brief and an L3 rule the agents settle
# (docs/autonomy-design.md). The report is rewritten at the end of every call. Output: papers/<id>/.
set -euo pipefail
cd "$(dirname "$0")"

die()  {  # an unattended run that stopped after a level started also prints the --reuse command (reuse_hint)
  echo "[error] $1" >&2; shift; for line in "$@"; do echo "        $line" >&2; done
  if [[ -n ${STARTED_HINT:-} ]]; then reuse_hint | sed 's/^/        /' >&2; fi; notify failed; exit 1
}
warn() { echo "[warn] $*" >&2; }
notify() {  # $1 the state. Runs $PAPER_AUDIT_NOTIFY (if set) with a one-line message: the paper and the state only,
  # never results or paths. In the background, so a slow command does not hold the run. In the container
  # docker-audit.sh sends it from your machine instead.
  [[ ${NOTIFY_OK:-0} == 1 && -n ${PAPER_AUDIT_NOTIFY:-} ]] || return 0
  [[ -f /.dockerenv || -n ${PAPER_AUDIT_CONTAINER:-} ]] && return 0
  local msg="paper-audit $ID $LEVEL: $1"
  ( PAPER_AUDIT_MESSAGE=$msg bash -c "$PAPER_AUDIT_NOTIFY" paper-audit-notify "$msg" ) > /dev/null 2>&1 < /dev/null &
  NOTIFY_OK=0   # one message per call of the script
}
usage() { sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//' >&2; [[ -n ${1:-} ]] && echo >&2 && die "$1"; exit 2; }

# --- 1. Arguments and requirements ----------------------------------------------------------------------
[[ $# -ge 1 ]] || usage "no paper given. Example: ./audit.sh 2604.01342"
SRC=$1; shift
[[ $SRC == -* ]] && usage "the first argument must be the paper, got the option '$SRC'"
LEVEL=L1; CODE=""; REPORT_ONLY=0; UNATTENDED=0; NO_CONTAINER=0; ACCEPT=0; NEGOTIATED=0; REVIEW_MODEL=(); APPROVE=""; STATUS=0; REUSE=0; RESUMED=0; EXTEND=""; CLAIMS=(); MODEL_ARGS=(); COMPUTE=""; GPU=""; HOST=""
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
    --unattended) UNATTENDED=1; shift ;;
    --no-container) NO_CONTAINER=1; shift ;;
    --accept-defaults) ACCEPT=1; shift ;;
    --negotiated) NEGOTIATED=1; shift ;;   # internal: docker-audit.sh records a rule the agents settled
    --accept-rule|--no-review) warn "$1 is no longer needed: unattended runs settle the L3 rule by agent negotiation. Ignored."; shift ;;
    --review-model) need_value "$1" "${2:-}"; REVIEW_MODEL=(--model "$2"); shift 2 ;;
    --approve) need_value "$1" "${2:-}"; APPROVE=$2; shift 2 ;;
    --status) STATUS=1; shift ;;
    --reuse) REUSE=1; shift ;;
    --resumed) RESUMED=1; shift ;;   # internal: docker-audit.sh starting the container again after an approval it made
    --extend) need_value "$1" "${2:-}"; EXTEND=$2; shift 2 ;;
    *) usage "unknown option '$1'" ;;
  esac
done
[[ $LEVEL =~ ^L[0-3]$ ]] || usage "--level must be L0, L1, L2 or L3, got '$LEVEL'"
[[ -z $APPROVE || $APPROVE == brief || $APPROVE == rule ]] || usage "--approve takes 'brief' or 'rule', got '$APPROVE'"
(( ! ACCEPT || UNATTENDED || ${#APPROVE} )) || usage "--accept-defaults goes with --unattended"
(( ! NEGOTIATED || ${#APPROVE} )) || usage "--negotiated goes with --approve rule"

# --- 2. Identify the paper and fetch it -----------------------------------------------------------------
if [[ -f $SRC ]]; then
  [[ $(head -c 4 "$SRC") == "%PDF" ]] || die "$SRC is not a PDF file." "Pass the paper as a PDF or an arXiv ID."
  ID=$(basename "$SRC" .pdf | tr -c 'A-Za-z0-9._\n-' '_')
elif [[ -d papers/$SRC && $SRC != */* ]]; then   # an audit that exists, named by its folder
  ID=$SRC
else
  ID=$(printf '%s' "$SRC" | sed -E 's#^https?://(www\.)?arxiv\.org/(abs|pdf)/##; s#\.pdf$##; s#v[0-9]+$##')
  [[ $ID =~ ^[0-9]{4}\.[0-9]{4,5}$ ]] || die "not a file or an arXiv ID: '$SRC'." \
    "Use an ID like 2604.01342, a link like https://arxiv.org/abs/2604.01342, or the path to a PDF that exists."
fi
P=papers/$ID
APPROVALS=approvals/$ID.txt   # outside papers/<id>/: the container running L2/L3 sees it read-only, or not at all

# --- Approvals and status: plain bash, no agent; run them on the host ----------------------------------------
sha() { if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1; }
approval_lines() {  # $1 brief|rule: its approval lines; for the rule, only those since L3 last started fresh
  local since=""; [[ $1 == rule && -s $P/logs/rule_reset.txt ]] && since=$(cat "$P/logs/rule_reset.txt")
  awk -v k="$1" -v s="$since" '$1 == k && $3 >= s' "$APPROVALS" 2>/dev/null || true
}
approved_hash() { approval_lines "$1" | tail -1 | cut -d' ' -f2; }
approved_at() { approval_lines "$1" | tail -1 | cut -d' ' -f3; }
approval_file() { case $1 in brief) echo "$P/brief.md" ;; rule) echo "$P/L3_rule.md" ;; esac; }
approval_state() {  # missing | draft | approved | changed
  local f; f=$(approval_file "$1")
  if [[ ! -s $f ]]; then echo missing
  elif [[ -z $(approved_hash "$1") ]]; then echo draft
  elif [[ $(approved_hash "$1") == "$(sha "$f")" ]]; then echo approved
  else echo changed; fi
}
in_container() { [[ -f /.dockerenv || -n ${PAPER_AUDIT_CONTAINER:-} ]]; }
approved_how() { approval_lines "$1" | tail -1 | cut -d' ' -f4; }   # empty = by the user; auto, auto-reviewed, auto-closed
review_state() {  # the separate agent's review of L3_rule.md as it is now: accept | closed | changes | none
  local f=$P/rule_review.md h
  [[ -s $f && -s $P/L3_rule.md ]] || { echo none; return; }
  h=$(sha "$P/L3_rule.md")
  # closed: the review loop hit its round cap and the author set each open point to the conservative default
  [[ $(sed -n 's/^Closed rule sha256: //p' "$f" | tail -1) == "$h" ]] && { echo closed; return; }
  [[ $(sed -n 's/^Reviewed rule sha256: //p' "$f" | tail -1) == "$h" ]] || { echo none; return; }
  case $(grep -E '^Verdict: ' "$f" | tail -1) in
    "Verdict: ACCEPT") echo accept ;; "Verdict: CHANGES NEEDED") echo changes ;; *) echo none ;;
  esac
}
review_round() { sed -n 's/^Review round: [a-z]* //p' "$P/rule_review.md" 2>/dev/null | tail -1 || true; }
review_stage() { sed -n 's/^Review round: \([a-z]*\) .*/\1/p' "$P/rule_review.md" 2>/dev/null | tail -1 || true; }
review_label() {  # "draft round 2"; reviews written before the loop existed have no round line
  local r; r=$(review_round); if [[ -n $r ]]; then echo "$(review_stage) round $r"; else echo "a single review"; fi
}
blocking_count() { grep -cE '^- \*\*R[0-9]+\.[0-9]+\*\* \[blocking\]' "$1" 2>/dev/null || true; }
open_points() {  # the blocking findings of the current review, one per line
  grep -E '^- \*\*R[0-9]+\.[0-9]+\*\* \[blocking\]' "$P/rule_review.md" 2>/dev/null | cut -c1-160 || true
}
data_check_state() {  # the data check of L3_rule.md as it is now: ok | problems | none
  local f=$P/data_check.md
  [[ -s $f && -s $P/L3_rule.md ]] || { echo none; return; }
  [[ $(sed -n 's/^Checked rule sha256: //p' "$f" | tail -1) == "$(sha "$P/L3_rule.md")" ]] || { echo none; return; }
  case $(grep -E '^Data check: ' "$f" | tail -1) in
    "Data check: OK") echo ok ;; "Data check: PROBLEMS") echo problems ;; *) echo none ;;
  esac
}
# The negotiation ledger (points.md): read by --status, the report note and the negotiation itself
POINT_RE='^- \*\*[RD][0-9]+(\.[0-9]+)?\*\* \[(blocking|advisory)\] (open|insist|ruling|resolved|conceded|ruled|noted):'
CLOSED='(resolved|conceded|ruled|noted)'
points() { grep -E "$POINT_RE" "$1" 2>/dev/null || true; }   # the ledger lines of a file
point_ids() {  # $1 file, $2 status pattern, $3 blocking | advisory | "" (both): the IDs, sorted
  points "$1" | grep -E "\[${3:-[a-z]+}\] $2:" | sed -E 's/^- \*\*([^*]+)\*\*.*/\1/' | sort -u || true
}
open_blocking() { point_ids "$1" '(open|insist|ruling)' blocking; }
ledger_stage() { sed -n 's/^Negotiation: \([a-z]*\) round .*/\1/p' "$P/points.md" 2>/dev/null | tail -1 || true; }
ledger_round() { sed -n 's/^Negotiation: [a-z]* round //p' "$P/points.md" 2>/dev/null | tail -1 || true; }
ledger_seed() {  # $1 findings file: each finding becomes an open point (one without a tag counts as blocking)
  grep -E '^- \*\*[RD][0-9]+(\.[0-9]+)?\*\*' "$1" | sed -E \
    -e 's/^- \*\*([^*]+)\*\* \[(blocking|advisory)\] ?(.*)$/- **\1** [\2] open: \3/' \
    -e '/\] open: /!s/^- \*\*([^*]+)\*\* ?(.*)$/- **\1** [blocking] open: \2/' | cut -c1-240 > "$P/points.md" || true
}
ledger_stamp() {  # $1 stage, $2 round: the script's own last line, then a copy with the logs
  local t; t=$(mktemp "$P/.points.XXXX")
  grep -v '^Negotiation: ' "$P/points.md" > "$t" || true; mv "$t" "$P/points.md"
  echo "Negotiation: $1 round $2" >> "$P/points.md"
  archive points.md "${1}_r${2}"
}
ledger_summary() {  # one line for --status and the report
  local f=$P/points.md c
  [[ -s $f ]] || return 0
  c() { point_ids "$f" "$1" blocking | grep -c . || true; }
  echo "$(ledger_stage) round $(ledger_round): $(open_blocking "$f" | grep -c . || true) blocking open, $(c resolved) resolved, $(c conceded) conceded by the raiser, $(c ruled) ruled over the author"
}

record_approval() {  # $1 brief|rule, $2 "" or auto
  local f; f=$(approval_file "$1")
  mkdir -p approvals
  echo "$1 $(sha "$f") $(date -u +%Y-%m-%dT%H:%M:%SZ)${2:+ $2}" >> "$APPROVALS"
  # a person's approval of the rule renews the run's negotiation allowance
  if [[ $1 == rule && -z ${2:-} && -d $P/logs ]]; then echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) reset" >> "$P/logs/negotiation.log"; fi
}

if [[ -n $APPROVE ]]; then
  in_container && die "approve on your own machine, not inside the container:" "./audit.sh $ID --approve $APPROVE"
  f=$(approval_file "$APPROVE")
  [[ -s $f ]] || die "$f does not exist yet." "Run ./audit.sh $ID --level L$([[ $APPROVE == brief ]] && echo 2 || echo 3) --unattended to draft it."
  if (( ACCEPT )); then  # used by docker-audit.sh --accept-defaults: approve an unreviewed draft, marked as such
    [[ $APPROVE == brief ]] || die "--accept-defaults approves only the brief."
    [[ $(approval_state brief) == draft ]] || die "--accept-defaults approves only a brief never approved before." \
      "This one was approved and then edited: review the change and run ./audit.sh $ID --approve brief"
    record_approval brief auto
    echo "[approved] $f as drafted (--accept-defaults: not reviewed by a person)"; exit 0
  fi
  if (( NEGOTIATED )); then  # used by docker-audit.sh after an unattended run: record a rule the agents settled
    [[ $APPROVE == rule ]] || die "--negotiated records only the L3 rule."
    case $(approval_state rule) in
      draft|changed) ;;   # unattended runs settle the rule by negotiation, whoever approved an earlier version
      *) die "$f is already approved as it is." ;;
    esac
    if [[ $(approval_state rule) == changed && $(data_check_state) == ok ]]; then   # amended after L2, settled with the data checker
      record_approval rule auto-reviewed
      echo "[approved] $f (amendments settled with the data checker, not by a person)"; exit 0
    fi
    case $(review_state) in
      accept) record_approval rule auto-reviewed
              echo "[approved] $f (accepted by a separate reviewing agent, not by a person)" ;;
      closed) record_approval rule auto-closed
              echo "[approved] $f (review rounds used up; open points set to the conservative default, see the rule)" ;;
      *) die "the negotiation has not settled $f as it is now (see $P/rule_review.md)." \
           "Review the rule yourself and run ./audit.sh $ID --approve rule, or rerun the unattended command." ;;
    esac
    exit 0
  fi
  record_approval "$APPROVE" ""
  echo "[approved] $f"
  echo "           sha256 $(sha "$f"), recorded in $APPROVALS. Any later edit needs a new approval."
  exit 0
fi

# --extend: more wall clock for the unattended run in progress, given by a person. It is written to the approvals
# file, which the container sees read-only, so the agent cannot extend its own run. The brief is not changed.
extend_hours() {  # hours added after line $1 of the extend lines (the count when the run started)
  { grep '^extend ' "$APPROVALS" 2>/dev/null || true; } | tail -n +"$(( $1 + 1 ))" | awk '{s += $2} END {print s + 0}'
}
extend_count() { grep -c '^extend ' "$APPROVALS" 2>/dev/null || true; }
if [[ -n $EXTEND ]]; then
  in_container && die "extend the run from your own machine, not inside the container:" "./audit.sh $ID --extend $EXTEND"
  [[ $EXTEND =~ ^[0-9]+(\.[0-9]+)?$ ]] && awk -v h="$EXTEND" 'BEGIN{exit !(h > 0 && h <= 24)}' \
    || die "--extend takes a number of hours, more than 0 and at most 24, got '$EXTEND'."
  [[ -s $P/.run_active ]] || die "no unattended run of $ID is in progress, so there is nothing to extend." \
    "For the next run, raise '- wall clock' in $P/brief.md and run ./audit.sh $ID --approve brief"
  IFS=$'\t' read -r r_name r_start r_hours r_n0 < "$P/.run_active"
  mkdir -p approvals
  echo "extend $EXTEND $(date -u +%Y-%m-%dT%H:%M:%SZ) $r_name" >> "$APPROVALS"
  total=$(awk -v a="$r_hours" -v b="$(extend_hours "$r_n0")" 'BEGIN{print a + b}')
  echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) [person] wall clock of $r_name extended by $EXTEND h (now $total h from $r_start)" >> "$P/status.md"
  echo "[extended] $r_name, started $r_start: wall clock now $total h ($r_hours h from the brief + $(extend_hours "$r_n0") h added)."
  echo "           If the run ended in the last few seconds, this has no effect; check with ./audit.sh $ID --status"
  exit 0
fi

if (( STATUS )); then
  [[ -d $P ]] || die "no audit for $ID yet ($P does not exist)."
  echo "$P"
  newest_level=""
  for f in L0_read L1_code L2_reproduce L3_test; do
    if [[ -s $P/$f.md ]]; then echo "  $f.md: done"; newest_level=$f; else echo "  $f.md: not yet"; fi
  done
  if [[ -s $P/report.md ]]; then  # a report older than a level file does not cover it
    stale=""; for f in L0_read L1_code L2_reproduce L3_test; do [[ -s $P/$f.md && $P/$f.md -nt $P/report.md ]] && stale="$stale $f"; done
    if [[ -n $stale ]]; then echo "  report.md: out of date (written before:$stale); rebuild: ./audit.sh $ID --report-only"
    else echo "  report.md: done (covers up to ${newest_level:-nothing})"; fi
  else echo "  report.md: not yet"; fi
  for a in brief rule; do
    st=$(approval_state $a); line="  $(basename "$(approval_file $a)"): $st"
    how=$(approved_how $a); how=${how/auto-reviewed/, settled by negotiation between agents, not by a person}
    how=${how/auto-closed/, after the review rounds ran out, open points set to the default}; how=${how/auto/, as drafted, not reviewed}
    [[ $st == approved || $st == changed ]] && line="$line (approved $(approved_at $a)$how)"
    [[ $a == rule && $st == approved && -z $(approved_how rule) && $(review_state) == changes ]] && \
      line="$line; approved over the agent review's open points"
    [[ $a == rule && $st == draft && $(review_state) != none ]] && line="$line; agent review: $(review_state)"
    if [[ $a == brief ]]; then
      [[ $st == changed ]] && line="$line: edited after approval, approve again"
      [[ $st == draft ]] && line="$line: review it, then ./audit.sh $ID --approve brief"
    else   # the rule: unattended runs settle it by negotiation; a person may approve it instead
      [[ $st == draft || $st == changed ]] && line="$line: the agents settle it in the next unattended run (or approve it yourself: ./audit.sh $ID --approve rule)"
    fi
    echo "$line"
  done
  if [[ -s $P/rule_review.md ]]; then
    if [[ $(review_state) == none && $(data_check_state) == ok ]]; then echo "  rule review: $(review_label), of the version before the amendments after L2 (those were settled with the data checker)"
    else echo "  rule review: $(review_label), $(review_state) for the rule as it is now"; fi
  fi
  [[ -s $P/data_check.md ]] && echo "  data check: $(data_check_state) for the rule as it is now"
  [[ -s $P/points.md ]] && echo "  negotiation: $(ledger_summary)"
  [[ -f $P/compute.txt ]] && echo "  compute: $(sed -n 's/^COMPUTE_SAVED=//p' "$P/compute.txt")"
  if [[ -s $P/.run_active ]]; then
    IFS=$'\t' read -r r_name r_start r_hours r_n0 < "$P/.run_active"
    echo "  unattended run: $r_name, started $r_start, wall clock $(awk -v a="$r_hours" -v b="$(extend_hours "$r_n0")" 'BEGIN{print a + b}') h" \
         "($r_hours h from the brief + $(extend_hours "$r_n0") h by --extend). If no container is running, it was interrupted."
  fi
  if [[ -s $P/logs/levels.log ]]; then echo "  level runs (newest last):"; tail -4 "$P/logs/levels.log" | sed 's/^/    /'; fi
  for f in "$P"/logs/decision_*.txt; do   # a level that started and has not finished
    if [[ -s $f ]]; then echo "  started, not finished: $(basename "$f" .txt | sed 's/^decision_//') ($(cat "$f"))"; fi
  done
  last=$(ls -td "$P"/results/*/ 2>/dev/null | head -1 || true); [[ -n $last ]] && echo "  newest results: $last"
  if [[ -s $P/status.md ]]; then echo "  agent progress ($P/status.md, last lines):"; tail -5 "$P/status.md" | sed 's/^/    /'; fi
  if [[ -s $P/BLOCKED.md ]]; then echo "  BLOCKED ($P/BLOCKED.md):"; sed 's/^/    /' "$P/BLOCKED.md"; fi
  exit 0
fi

NOTIFY_OK=1   # from here on, a stop, a wait or the end sends $PAPER_AUDIT_NOTIFY (if set)
command -v claude >/dev/null || die "the claude command was not found." \
  "Install Claude Code (https://claude.com/claude-code), then run 'claude' once to sign in."
for tool in git curl; do command -v $tool >/dev/null || die "the $tool command was not found; install it and rerun."; done
if [[ $LEVEL == L2 || $LEVEL == L3 ]] && ! command -v uv >/dev/null; then
  warn "uv was not found; L2/L3 use it for Python environments (https://docs.astral.sh/uv/)."
fi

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

# --- Unattended L2/L3: in a container, on targets that cost nothing; or on Lor, outside it, within the money cap --
if (( UNATTENDED )) && [[ $LEVEL == L2 || $LEVEL == L3 ]] && (( ! REPORT_ONLY )); then
  if [[ $COMPUTE == lor ]]; then  # the lor command and its sign-in are on this machine, not in the image
    in_container && die "--unattended --compute lor runs outside Docker: the image has no lor command or sign-in." \
      "Use: ./audit.sh $SRC --level $LEVEL --compute lor --unattended --no-container"
    command -v lor > /dev/null || die "the lor command was not found. Install it and sign in (lor login) first."
    # The agent's lor is a wrapper (compute/lor-shim/lor): it reads and handles instances, but anything that starts,
    # extends or approves paid work is refused, so instances and jobs start only through compute/lor-guard.sh (the cap check).
    # Lor shows no approval card for runs from this sign-in, so this is enforced here, not left to the instructions.
    PAPER_AUDIT_LOR_REAL=$(command -v lor); export PAPER_AUDIT_LOR_REAL
    export PATH="$PWD/compute/lor-shim:$PATH"
    LOR_DENY=(--disallowedTools "Bash(*PAPER_AUDIT_LOR_REAL*)" "Bash(*${PAPER_AUDIT_LOR_REAL}*)" "Bash(*.lor/bin*)"
                "Bash(*PAPER_AUDIT_BATCH*)" "Bash(*money_cap*)" "Edit(batches/**)")   # a batch's total cap (batch.sh)
  fi
  if ! in_container; then
    (( NO_CONTAINER )) || die "--unattended runs L2/L3 commands nobody approves, so it runs in Docker by default." \
      "Use: ./docker-audit.sh $SRC --level $LEVEL --unattended" \
      "Or, knowing the agent and the authors' code can then reach your home folder, keys and credentials:" \
      "./audit.sh $SRC --level $LEVEL --unattended --no-container"
    warn "--no-container: the agent runs commands without approval, with access to your user account's files."
  fi
  [[ $COMPUTE == local || $COMPUTE == ssh || $COMPUTE == lor ]] || die "--unattended supports --compute local, ssh and lor only for now." \
    "Other paid targets need a spending cap and a machine lifetime first (docs/autonomy-design.md, phase C)." \
    "Run $COMPUTE interactively: drop --unattended."
fi

# --- 3. Run the levels ----------------------------------------------------------------------------------
hardware() {  # one line describing the machine the runs will use, for the brief's defaults
  local os arch cores mem gpu disk where=""
  os=$(uname -s); arch=$(uname -m)
  local limit=""
  if [[ $os == Darwin ]]; then cores=$(sysctl -n hw.ncpu); mem=$(( $(sysctl -n hw.memsize) / 1073741824 ))
  else cores=$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN); mem=$(awk '/MemTotal/{printf "%.1f", $2/1048576}' /proc/meminfo 2>/dev/null)
    # a cgroup memory limit (docker run --memory) is lower than MemTotal; jobs over it are killed (oom_kill)
    limit=$(cat /sys/fs/cgroup/memory.max 2>/dev/null || true)
    [[ $limit =~ ^[0-9]+$ ]] && limit=" (cgroup limit $(awk -v b="$limit" 'BEGIN{printf "%.1f", b/1073741824}') GB)" || limit=""
  fi
  [[ -n ${PAPER_AUDIT_HOST_MEM_GB:-} ]] && limit="$limit; the host has ${PAPER_AUDIT_HOST_MEM_GB} GB, and Docker's memory setting decides how much the container gets"
  if command -v nvidia-smi >/dev/null && nvidia-smi -L >/dev/null 2>&1; then
    gpu=$(nvidia-smi --query-gpu=name,memory.total --format=csv,noheader 2>/dev/null | paste -sd';' -)
  elif [[ $os == Darwin && $arch == arm64 ]]; then gpu="Apple GPU (MPS), sharing the ${mem} GB memory"
  else gpu="none"; fi
  disk=$(df -Pk "$P" 2>/dev/null | awk 'NR==2{printf "%d", $4/1048576}')
  in_container && where=" (inside the Docker container: these are the container's limits; no GPU unless passed in)"
  [[ $COMPUTE == ssh ]] && where=" (this is the machine running audit.sh, not the ssh host $HOST: check that host instead)"
  echo "$os $arch, ${cores:-?} CPU cores, ${mem:-?} GB memory${limit}, GPU: ${gpu}, ${disk:-?} GB free disk${where}"
}

approval_note() {  # how L2/L3 were approved, for the report
  local deep=L3_test; [[ -s $P/L3_test.md ]] || deep=L2_reproduce
  if [[ $(mode_of "$deep") == interactive ]]; then
    echo "$deep ran interactively: a person approved each command$([[ $deep == L3_test ]] && echo " and the test rule") in the session (the brief and the approvals file apply to unattended runs only). Earlier runs of each level are listed in logs/levels.log."
    return
  fi
  [[ -s $P/brief.md ]] || { echo "L2/L3 ran interactively (no brief): nothing to add."; return; }
  local b r
  case $(approval_state brief) in
    approved) if [[ $(approved_how brief) == auto ]]; then b="the brief was accepted as drafted by the agent, without review (--accept-defaults)"
              else b="the brief was approved by the user on $(approved_at brief)"; fi ;;
    *) b="the brief is not approved in its current form" ;;
  esac
  case $(approval_state rule) in
    approved) case $(approved_how rule) in
                auto-reviewed) r="the L3 rule was approved automatically on $(approved_at rule) after the author settled it with the agents that raised points on it (the reviewer for the draft, $(review_label); the data checker for amendments after L2), not by a person" ;;
                auto-closed) r="the L3 rule was approved automatically on $(approved_at rule) after the negotiation with the reviewer ended without agreement ($(review_label)); each open point was set to the conservative default and is listed under 'Unresolved review points' in L3_rule.md; that closed version was not reviewed again and no person read it" ;;
                *) r="the L3 rule was approved by the user on $(approved_at rule)"
                   if [[ $(review_state) == changes ]]; then
                     r="$r, while the separate agent review of that same version still asked for changes (open points: $(open_points | sed -E 's/^- \*\*(R[0-9.]+)\*\*.*/\1/' | paste -sd, - | sed 's/^$/see rule_review.md/')); the user approved over them"
                   fi ;;
              esac ;;
    missing) r="there is no L3 rule file" ;;
    *) r="the L3 rule is not approved in its current form" ;;
  esac
  local pa; pa=$(approval_lines rule | awk 'NF == 3 {d = $3} END {print d}')   # a person's approval of an earlier version
  if [[ $(approval_state rule) == approved && $(approved_how rule) == auto-* && -n $pa ]]; then
    r="$r; an earlier version of the rule was approved by a person on $pa, and it was changed after that and settled by the agents in an unattended run, without a person"
  fi
  local l="" ids f   # what the negotiations settled: points the raiser conceded, and points it ruled over the author
  for f in "$P"/logs/points_*_final.md "$P/points.md"; do
    [[ -s $f ]] || continue
    ids=$(point_ids "$f" ruled blocking | paste -sd, -); [[ -n $ids ]] && l="$l ruled over the author's objection: $ids ($(basename "$f"));"
    ids=$(point_ids "$f" conceded blocking | paste -sd, -); [[ -n $ids ]] && l="$l conceded to the author: $ids ($(basename "$f"));"
  done
  [[ -n $l ]] && r="$r. In the negotiation of the rule, points were$l see the ledgers and the rulings in rule_review.md / data_check.md"
  local t=""   # the L3a prompt writes one of these two lines into the rule's header
  grep -q '^Drafted before L2' "$P/L3_rule.md" 2>/dev/null && t=" The L3 rule was drafted before L2 ran, before any result was seen."
  grep -q '^Drafted after L2' "$P/L3_rule.md" 2>/dev/null && t=" The L3 rule was drafted after the L2 results were seen, so it is not blind."
  local x; x=$(grep "^extend " "$APPROVALS" 2>/dev/null | awk '{printf "%s%s h during %s on %s", (NR>1 ? "; " : ""), $2, $4 (NF>4 ? " " $5 " " $6 : ""), $3}' || true)
  [[ -n $x ]] && t="$t A person extended the wall clock with --extend: $x."
  echo "L2/L3 ran unattended: $b; $r.$t"
}

LEVEL_NAMES=(L0_read L1_code L2_reproduce L3_test)
ASKED=${LEVEL_NAMES[${LEVEL#L}]}
# How an L2/L3 run starts: logs/decision_<level>.txt holds "<fresh|reuse> <time> <who> <why>" until the level
# finishes. fresh: from its start, with only the earlier levels as inputs. reuse: build on earlier work (--reuse).
# You choose with the command; with --unattended an agent chooses. A run that stopped and is started again by the
# same unattended command keeps its decision, so it continues.
decision_file() { echo "$P/logs/decision_$1.txt"; }
run_policy() { local f; f=$(decision_file "$1"); if [[ -s $f ]]; then cut -d' ' -f1 "$f"; else echo fresh; fi; }
decision_line() { local f; f=$(decision_file "$1"); [[ -s $f ]] && cut -d' ' -f2- "$f" || true; }
prev_name() {  # $1 file name without .md: where it is set aside (unique, even for two runs in the same second)
  local n=$P/logs/$1_prev_$STAMP.md i=2
  while [[ -e $n ]]; do n=$P/logs/$1_prev_${STAMP}_$i.md; i=$((i + 1)); done; echo "$n"
}
has_earlier() {  # $1 level name: is there earlier work of it (its file, a run that stopped, a set-aside file)?
  [[ -s $P/$1.md ]] && return 0
  [[ $1 == L3_test && -s $P/L3_rule.md ]] && return 0
  compgen -G "$P/logs/env_*_$1.txt" > /dev/null || compgen -G "$P/logs/$1_prev_*.md" > /dev/null
}
policy_text() {  # $1 level name: one paragraph for levels/reuse.md (no '#' or '&': it goes through sed)
  local d; d=$(decision_line "$1")
  case $(run_policy "$1") in
    reuse) echo "**This run builds on earlier work (reuse; decided: ${d:-by --reuse}).** First read the newest earlier file of this level in logs/ (${1}_prev_*.md), if there is one, and begin your level file with a section 'Continued from earlier work': what was decided (the rule, verdicts, open questions) and which results you reuse. Then continue the level: reuse every earlier result that matches (below) and compute only what is missing or does not match. Earlier verdicts are leads: apply the rule to the numbers yourself." ;;
    *) echo "**This is a fresh run of this level (decided: ${d:-first run}).** Use the earlier levels' files, and the results they cite, as inputs. Do not use any result of an earlier run of this level: the result folders that previous_work.md marks as made before this fresh start (unless an earlier level cites them), the level files set aside in logs/, and earlier verdicts. If this run stopped and was started again, continue from what it made after its start.$([[ " ${HINT_LEVELS:-} " == *" $1 "* ]] && echo " Earlier work of this level exists (see previous_work.md): in your first message, tell the person that this run starts the level over, and that to build on the earlier work instead they can type /exit and run the same command with --reuse.")" ;;
  esac
}

prompt() {  # the level's instructions, with the paper folder filled in
  sed "s#{{P}}#$P#g; s#{{ID}}#$ID#g; s#{{RULE_APPROVED}}#${RULE_APPROVED:-}#g; s#{{ROUND}}#${ROUND:-}#g; s#{{NROUND}}#${NROUND:-}#g; s#{{RULING}}#$( (( ${RULING:-0} )) && echo yes || echo no)#g; s#{{HARD_ROUNDS}}#$HARD_ROUNDS#g; s#{{STAGE}}#${STAGE:-}#g; s#{{REVIEW_INPUT}}#${REVIEW_INPUT:-}#g; s#{{REVIEW_HISTORY}}#${REVIEW_HISTORY:-none: this is the first round}#g; s#{{HARDWARE}}#${HARDWARE:-}#g; s#{{APPROVAL_NOTE}}#${APPROVAL_NOTE:-}#g; s#{{COMPUTE}}#$COMPUTE#g; s#{{GPU}}#${GPU:-not set, choose from the L1 needs}#g; s#{{HOST}}#${HOST:-none}#g; s#{{ENV_FILE}}#$P/logs/env_${STAMP}_${ENV_LEVEL:-}.txt#g; s#{{RUN_POLICY}}#${RUN_POLICY:-}#g" "levels/$1.md"
  if [[ -n ${NEGOTIATE:-} ]]; then NEGOTIATE=""; prompt negotiation; NEGOTIATE=1; fi
  if [[ $1 == L2_reproduce || $1 == L3_test ]]; then ENV_LEVEL=$1; RUN_POLICY=$(policy_text "$1"); prompt reuse; fi
}

agent_outcome() {  # the agent's last message and cost, from its stream-json log
  local res; res=$(grep '"type":"result"' "$1" | tail -1)
  [[ -n $res ]] || { tail -5 "$1"; return; }
  printf '%s\n' "$res" | grep -o '"result":"[^"]\{0,255\}' | sed 's/^"result":"/  agent: /; s/\\n/ /g'
  printf '%s\n' "$res" | grep -o '"total_cost_usd":[0-9.]*' | sed 's/"total_cost_usd":/  cost (USD, API terms): /'
}

LIMIT_HEAD="# Blocked: Claude usage limit"
limit_hit() {  # $1 stream-json log: did the agent stop at a Claude usage limit (or out of credits)? Prints its message
  local res msg; res=$(grep '"type":"result"' "$1" 2> /dev/null | tail -1)
  [[ $res == *'"is_error":true'* ]] || return 1
  msg=$(printf '%s' "$res" | grep -o '"result":"[^"]\{0,255\}' | sed 's/^"result":"//; s/\\n/ /g')
  if [[ $res == *'"api_error_status":429'* ]] || printf '%s' "$msg" | grep -qiE 'hit your .*limit|usage limit|out of usage|usage credits|spend limit|rate.?limit'; then
    echo "${msg:-API error 429}"; return 0
  fi
  return 1
}
limit_block() {  # $1 level name, $2 log, $3 the agent's message: stop, waiting for the limit to reset. Nothing to approve
  local how="run the same command again"   # an unattended L2/L3 continues with --reuse (the command is printed below)
  [[ -n ${STARTED_HINT:-} ]] && how="continue with: $(reuse_hint | head -1 | sed 's/^.*: //')"
  printf '%s\n\n%s stopped at %s: %s\n\nNothing needs changing. When the limit resets (or credits are added), %s.\nThis file is then set aside by itself. Finished files are kept. Log: %s\n' \
    "$LIMIT_HEAD" "$1" "$(date -u +%Y-%m-%dT%H:%MZ)" "$3" "$how" "$2" > "$P/BLOCKED.md"
  note "$1: stopped at a Claude usage limit ($3)"
  [[ -n ${STARTED_HINT:-} ]] && how="continue with the --reuse command below"
  WAIT_WHY="waiting: Claude usage limit" waiting "$1 stopped: Claude usage limit reached." "The agent said: $3" \
    "Nothing needs changing. When the limit resets (or credits are added), $how." \
    "Finished files are kept ($P/BLOCKED.md says so; it is set aside when you rerun)."
}
clear_limit_block() {  # a rerun after a usage limit: set the old stop aside, nothing to approve
  if [[ -s $P/BLOCKED.md && $(head -1 "$P/BLOCKED.md") == "$LIMIT_HEAD" ]]; then
    mv "$P/BLOCKED.md" "$P/logs/BLOCKED_limit_${STAMP}.md"
    note "resumed after a Claude usage limit (the stop: logs/BLOCKED_limit_${STAMP}.md)"
  fi
  return 0
}

check_written() {  # $1 level name, $2 file it must write, $3 log
  [[ -s $P/$2 ]] && return
  die "$1 finished but did not write $P/$2." "See the log: ${3:-the interactive session above}" \
    "${3:+$(agent_outcome "$3" | head -2)}" \
    "Common causes: not signed in (run 'claude'), usage limit reached, or the session was closed early. Rerun when fixed."
}

unattended() {  # L0, L1 and the report: limited tools, no approvals needed
  local name=$1 out=$2 tools=$3 log="$P/logs/${1}_${STAMP}${ROUND:+_r$ROUND}.jsonl"
  echo "[run] $name  (log: $log)"
  clear_limit_block
  local rc=0 lim
  claude -p "$(prompt "$name")" "${MODEL_ARGS[@]+"${MODEL_ARGS[@]}"}" --permission-mode acceptEdits \
      --allowedTools "$tools" --output-format stream-json --verbose > "$log" 2>&1 || rc=$?
  if lim=$(limit_hit "$log"); then limit_block "$name" "$log" "$lim"; fi
  if (( rc )); then
    die "$name failed." "Log: $log" "$(agent_outcome "$log")" \
      "Common causes: not signed in (run 'claude'), usage limit reached, unknown --model name, no network."
  fi
  agent_outcome "$log" | grep cost || true
  check_written "$name" "$out" "$log"
}

interactive() {  # L2 and L3: you approve every command and the test rule
  local name=$1 out=$2
  run_context "$name" interactive
  echo "[run] $name (interactive: approve commands as they come; when $out is written and no background job is left, type /exit)"
  claude "$(prompt "$name")" "${MODEL_ARGS[@]+"${MODEL_ARGS[@]}"}" || warn "the $name session ended with an error."
  check_written "$name" "$out"
  level_done "$name" interactive
  if [[ $name == L3_test && -s $P/L3_rule.md && $(approval_state rule) != approved ]]; then
    # the rule was written or changed in the session, where you approved it: record that, so later runs use it
    local ans=""
    if [[ -t 0 ]]; then
      read -r -p "[rule] $P/L3_rule.md is new or changed in this session. Record your approval of it as it is now? [y/N] " ans || ans=""
    fi
    if [[ $ans == [yY]* ]]; then record_approval rule ""; echo "[approved] $P/L3_rule.md (by you, in the session)"
    else echo "[rule] $P/L3_rule.md is not recorded as approved. To record it: ./audit.sh $ID --approve rule"; fi
  fi
}

# --- Earlier work: what a level run may reuse. Each L2/L3 run records the environment it ran in; results are
# reused only where that environment and the settings match (levels/reuse.md). Mode does not matter.
ENV_FILE=""
env_fingerprint() {  # the things that change computed numbers, one per line
  local code="none"
  if [[ -d $P/code/.git ]]; then code="git $(git -C "$P/code" rev-parse HEAD 2>/dev/null || echo unknown)"
  elif [[ -d $P/code ]]; then
    code="folder, sha256 of its files under 5 MB: $( (cd "$P/code" && find . -type f -size -5M ! -path './.git/*' -print0 \
      | LC_ALL=C sort -z | xargs -0 cat 2>/dev/null) | { if command -v sha256sum >/dev/null; then sha256sum; else shasum -a 256; fi; } | cut -c1-16)"
  fi
  if in_container; then echo "where: container, image ${PAPER_AUDIT_IMAGE:-unknown} id ${PAPER_AUDIT_IMAGE_ID:-unknown}"
  else echo "where: this machine, no container ($(uname -sm))"; fi
  echo "code: $code"
  echo "compute: $COMPUTE, GPU ${GPU:-none}, host ${HOST:-none}"
}
run_context() {  # $1 level name, $2 mode: record this run's environment; list earlier work for the agent
  ENV_FILE="$P/logs/env_${STAMP}_$1.txt"
  local pol=${3:-$(run_policy "$1")}
  { echo "run: $1, $2, $pol, $(date -u +%Y-%m-%dT%H:%M:%SZ)"; env_fingerprint; } > "$ENV_FILE"
  local pw=$P/previous_work.md f d fresh=""
  [[ $pol == fresh ]] && fresh=$(decision_file "$1")
  {
    echo "# Earlier work in $P (listed by the script at $(date -u +%Y-%m-%dT%H:%M:%SZ), for the $1 run, $2, $pol)"
    echo; echo "This run's environment ($ENV_FILE):"; sed 's/^/    /' "$ENV_FILE"
    echo; echo "## Earlier level runs (logs/levels.log)"
    if [[ -s $P/logs/levels.log ]]; then sed 's/^/- /' "$P/logs/levels.log"; else echo "none recorded"; fi
    echo; echo "## Earlier environments (logs/env_*.txt)"
    for f in "$P"/logs/env_*.txt; do if [[ -f $f && $f != "$ENV_FILE" ]]; then echo "- $(basename "$f"):"; sed "s/^/    /" "$f"; fi; done
    echo; echo "## Earlier level files set aside (rerun, or invalid)"
    ls "$P"/logs/*_prev_*.md "$P"/logs/*_INVALID_*.md 2>/dev/null | sed 's/^/- /' || true
    echo; echo "## Result folders"
    for d in "$P"/results/*/; do
      [[ -d $d ]] || continue
      local tag; if [[ -f $d/meta.json ]]; then tag="meta.json"; else tag="no meta.json: environment unknown"; fi
      if [[ -n $fresh && -f $fresh && ! $d -nt $fresh ]]; then tag="$tag; made before this fresh start of $1, so not usable for $1 unless an earlier level made it"; fi
      echo "- $d ($tag)"
    done
    if [[ -s $P/L3_rule.md ]]; then
      echo; echo "## L3 rule"
      echo "- $P/L3_rule.md: $(approval_state rule)$([[ -n $(approved_how rule) ]] && echo " ($(approved_how rule))")"
    fi
  } > "$pw"
}
level_done() {  # $1 level name, $2 mode: one line per finished L2/L3 run
  echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) $1 $2 $(run_policy "$1") env_${STAMP}_$1.txt" >> "$P/logs/levels.log"
  rm -f "$(decision_file "$1")"
}
mode_of() { awk -v l="$1" '$2 == l {m = $3} END {print m}' "$P/logs/levels.log" 2>/dev/null || true; }

READ_TOOLS="Read Glob Grep Write Edit Bash(ls:*) Bash(find:*) Bash(wc:*)"
CODE_TOOLS="$READ_TOOLS WebSearch WebFetch Bash(git clone:*) Bash(git -C:*) Bash(git log:*) Bash(git rev-parse:*) Bash(unzip:*)"
RUN_TOOLS="Read Glob Grep Write Edit Bash WebSearch WebFetch"   # unattended L2/L3: any command, no approvals
HARD_ROUNDS=${PAPER_AUDIT_REVIEW_HARD_ROUNDS:-6}     # rounds per negotiation (each approval starts a new one)
RUN_NEGOTIATIONS=${PAPER_AUDIT_NEGOTIATIONS:-4}      # negotiations per run, renewed by a person's approval of the rule or a fresh L3
RUN_ROUNDS=${PAPER_AUDIT_NEGOTIATION_ROUNDS:-24}     # rounds per run, renewed by a person's approval of the rule or a fresh L3

waiting() {  # stop until the human acts; no report rebuild. Exit 3 = waiting for you
  echo; echo "[waiting] $1"; shift; for line in "$@"; do echo "          $line"; done
  if [[ -n ${STARTED_HINT:-} ]]; then reuse_hint | sed 's/^/          /'; fi
  notify "${WAIT_WHY:-waiting for you}"; exit 3
}

brief_caps() {  # read the caps of the approved brief
  cap() { sed -nE "s/^- $1[^0-9]*([0-9]+(\.[0-9]+)?).*/\1/p" "$P/brief.md" | head -1; }
  AGENT_USD=$(cap 'agent cap'); HOURS=$(cap 'wall clock'); MONEY=$(cap 'money cap')
  [[ -n $AGENT_USD && -n $HOURS && -n $MONEY ]] || die "$P/brief.md lacks a cap line." \
    "It needs, one per line: '- money cap (compute): \$0', '- agent cap (tokens): \$<n>', '- wall clock: <n> h'." \
    "Fix it, approve it again (./audit.sh $ID --approve brief), and rerun."
  # \$0 of agent spend = free: the run must use a Claude plan, not API billing (an API key is never free)
  if awk -v a="$AGENT_USD" 'BEGIN{exit !(a == 0)}' && [[ -n ${ANTHROPIC_API_KEY:-} && -z ${CLAUDE_CODE_OAUTH_TOKEN:-} ]]; then
    die "the brief allows \$0 of agent spend (free, Claude plan only), but this run would be billed to ANTHROPIC_API_KEY." \
      "Use a Claude plan instead: unset ANTHROPIC_API_KEY and export CLAUDE_CODE_OAUTH_TOKEN (from 'claude setup-token')," \
      "or set '- agent cap (tokens): \$<n>' in the brief, approve it again, and rerun to allow API spending."
  fi
  awk -v m="$MONEY" 'BEGIN{exit !(m == 0)}' || [[ $COMPUTE == lor ]] || die "the brief allows \$$MONEY of paid compute; unattended runs allow it only on --compute lor for now." \
    "Set '- money cap (compute): \$0' and approve the brief again, or run L2/L3 interactively."
}

accept_brief() {  # --accept-defaults: take the drafted brief unread. Approvals are made outside the container only
  if in_container; then
    waiting "$P/brief.md is drafted; docker-audit.sh approves it as drafted (--accept-defaults) and starts again."
  fi
  record_approval brief auto
  echo "[approved] $P/brief.md as drafted (--accept-defaults: not reviewed by a person)"
}

brief_gate() {  # an approved brief, or stop here
  case $(approval_state brief) in
    missing) HARDWARE=$(hardware); unattended brief brief.md "$READ_TOOLS"
             if (( ACCEPT )); then accept_brief
             else waiting "the agent drafted $P/brief.md: the claims, scale and caps for the unattended run." \
               "Read and edit it, then: ./audit.sh $ID --approve brief" "Then rerun the same command." \
               "Or take it as drafted: add --accept-defaults to the command."; fi ;;
    draft)   if (( ACCEPT )); then accept_brief
             else waiting "$P/brief.md is not approved yet." "Read and edit it, then: ./audit.sh $ID --approve brief"; fi ;;
    changed) waiting "$P/brief.md changed after it was approved." "Check the change, then: ./audit.sh $ID --approve brief" ;;
  esac
  clear_limit_block   # a stop at a usage limit needs no answer
  if [[ -s $P/BLOCKED.md && ! $P/BLOCKED.md -ot $APPROVALS ]]; then
    STARTED_HINT=1; waiting "an earlier unattended run stopped with a question ($P/BLOCKED.md):" "$(sed -n '1,15p' "$P/BLOCKED.md")" \
      "Answer it in brief.md (or L3_rule.md) and approve again; or delete BLOCKED.md to retry unchanged."
  fi
  brief_caps
}

unattended_run() {  # $1 level name, $2 prompt text, $3 file it must write, $4 "rule" if it may edit L3_rule.md.
  # Caps from the brief, enforced here
  local name=$1 text=$2 out=$3 log="$P/logs/${1}_${STAMP}${ROUND:+_r$ROUND}.jsonl" secs pid dog rc=0 h_brief h_rule=""
  secs=$(awk -v h="$HOURS" 'BEGIN{printf "%d", h*3600}')
  if [[ $name == L2_reproduce || $name == L3_test ]]; then run_context "$name" unattended; fi
  h_brief=$(sha "$P/brief.md")
  [[ ${4:-} != rule && -s $P/L3_rule.md ]] && h_rule=$(sha "$P/L3_rule.md")
  if [[ -s $P/BLOCKED.md ]]; then  # answered by a new approval: keep the question with the logs, tell the agent
    mv "$P/BLOCKED.md" "$P/logs/BLOCKED_${STAMP}.md"
    text="$text

An earlier unattended run stopped with the question in $P/logs/BLOCKED_${STAMP}.md. The human's answer is in the
approved brief (and rule). Read both. Use the files already in work/, results/ and logs/ as this run's
instructions on earlier work allow (fresh or reuse)."
  fi
  local budget=(--max-budget-usd "$AGENT_USD") spend="\$$AGENT_USD agent spend"
  awk -v a="$AGENT_USD" 'BEGIN{exit !(a == 0)}' && { budget=(); spend="free: Claude plan only"; }
  echo "[run] $name, unattended (caps: $spend, $HOURS h; log: $log)"
  echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) [script] $name${ROUND:+ round $ROUND} started" >> "$P/status.md"
  rm -f "$P/.timed_out"
  local n0; n0=$(extend_count)   # extensions given with --extend from now on count for this run
  printf '%s\t%s\t%s\t%s\n' "$name${ROUND:+ round $ROUND}" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$HOURS" "$n0" > "$P/.run_active"
  set -m   # own process groups: the watchdog can stop the agent and every job it started
  claude -p "$text" "${MODEL_ARGS[@]+"${MODEL_ARGS[@]}"}" --permission-mode acceptEdits --allowedTools "$RUN_TOOLS" \
    "${LOR_DENY[@]+"${LOR_DENY[@]}"}" "${budget[@]+"${budget[@]}"}" --output-format stream-json --verbose > "$log" 2>&1 < /dev/null &
  pid=$!
  (  # the watchdog: the brief's cap plus any --extend a person adds while the run is going
    start=$(date +%s)
    while :; do
      sleep "${PAPER_AUDIT_WATCH_SECS:-15}"
      limit=$(awk -v s="$secs" -v e="$(extend_hours "$n0")" 'BEGIN{printf "%d", s + e * 3600}')
      (( $(date +%s) - start >= limit )) && break
    done
    touch "$P/.timed_out"; kill -TERM -- -"$pid"; sleep 20; kill -KILL -- -"$pid"
  ) > /dev/null 2>&1 &
  dog=$!
  set +m
  wait "$pid" || rc=$?
  kill -TERM -- -"$pid" 2> /dev/null || true   # background jobs the agent left running
  kill -TERM -- -"$dog" 2> /dev/null || true
  wait "$dog" 2> /dev/null || true
  if [[ $COMPUTE == lor && ( -s $P/logs/lor_instances.tsv || -s $P/logs/lor_jobs.tsv ) ]]; then  # machines and jobs the run left running, and their cost
    compute/lor-guard.sh "$P" stop-all 2>&1 | sed 's/^/        /' || true
    local usd; usd=$(compute/lor-guard.sh "$P" spend 2> /dev/null || echo "?")
    note "$name${ROUND:+ round $ROUND}: Lor compute spent so far \$$usd of the \$$MONEY money cap ($P/logs/lor_instances.tsv, lor_jobs.tsv)"
    echo "[lor] spent so far: \$$usd of \$$MONEY"
  fi
  rm -f "$P/.run_active"
  local added; added=$(extend_hours "$n0")
  awk -v e="$added" 'BEGIN{exit !(e > 0)}' && note "$name${ROUND:+ round $ROUND}: wall clock was extended by a person by $added h (--extend)"
  agent_outcome "$log" || true
  invalid() {  # the approval no longer covers this run: set its level file aside so it does not count
    [[ -s $P/$out ]] && mv "$P/$out" "$P/logs/${out%.md}_INVALID_${STAMP}.md"
    die "$1" "Its $out was moved to $P/logs/${out%.md}_INVALID_${STAMP}.md and does not count." "Log: $log"
  }
  [[ $(sha "$P/brief.md") == "$h_brief" ]] || invalid "$P/brief.md was changed during the run; the approval does not cover it."
  [[ -z $h_rule || $(sha "$P/L3_rule.md") == "$h_rule" ]] || invalid "$P/L3_rule.md was changed during the run; the test is not valid under the approved rule."
  if [[ -f $P/.timed_out ]]; then
    rm -f "$P/.timed_out"
    printf '# Blocked: wall-clock cap reached\n\n%s was stopped by the script after %s h (%s h brief cap + %s h added with --extend), at %s.\nRaise the cap or reduce the scale in brief.md, approve it again and rerun with --reuse to continue from what this run made (without --reuse the level starts fresh); finished files are kept.\n' \
      "$name" "$(awk -v a="$HOURS" -v b="$added" 'BEGIN{print a + b}')" "$HOURS" "$added" "$(date -u +%Y-%m-%dT%H:%MZ)" > "$P/BLOCKED.md"
  fi
  local lim
  if [[ ! -s $P/BLOCKED.md ]] && lim=$(limit_hit "$log"); then limit_block "$name" "$log" "$lim"; fi
  if [[ -s $P/BLOCKED.md ]]; then
    waiting "$name stopped and needs you ($P/BLOCKED.md):" "$(sed -n '1,15p' "$P/BLOCKED.md")" \
      "Answer it in brief.md (or L3_rule.md) and approve again."
  fi
  (( rc == 0 )) || die "$name failed (exit $rc)." "Log: $log" \
    "Common causes: agent spend cap reached, usage limit reached, not signed in. Finished files are kept."
  check_written "$name" "$out" "$log"
  echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) [script] $name${ROUND:+ round $ROUND} finished: $out written" >> "$P/status.md"
  if [[ $name == L2_reproduce || $name == L3_test ]]; then level_done "$name" unattended; fi
}

# --- The L3 rule: drafted before L2, settled by negotiation, checked against the data after L2 -----------------
# A negotiation: the agent that raised the points (the reviewer for the draft, the data checker after L2) judges the
# author's answers and has the final say. points.md holds every point and its status; the script reads it to measure
# progress. Each negotiation has HARD_ROUNDS rounds; the whole run has RUN_NEGOTIATIONS and RUN_ROUNDS, renewed by a
# person's approval of the rule or by a fresh L3 (both write a "reset" line to negotiation.log).
archive() { [[ -s $P/$1 ]] && cp "$P/$1" "$P/logs/${1%.md}_${2}.md"; true; }   # keep each round's file with the logs
note() { echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) [script] $*" >> "$P/status.md"; }
neg_log() { mkdir -p "$P/logs"; echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) $*" >> "$P/logs/negotiation.log"; }
since_reset() {  # "<negotiations> <rounds>" since a person last approved the rule
  awk '$2 == "reset" {s = 0; n = 0; next} $2 == "start" {s++} $2 == "round" {n++} END {print s + 0, n + 0}' \
    "$P/logs/negotiation.log" 2>/dev/null || echo "0 0"
}

history_for() {  # $1 stage, $2 round: earlier judgements, the author's answers, earlier ledgers, the rule diff
  local h prev
  case $1 in
    data) h=$(ls "$P"/logs/data_check_r*.md 2>/dev/null | paste -sd' ' - || true) ;;
    *)    h=$(ls "$P"/logs/rule_review_"$1"_r*.md 2>/dev/null | paste -sd' ' - || true) ;;
  esac
  h="$h $(ls "$P"/logs/rule_response_"$1"_r*.md "$P"/logs/points_"$1"_r*.md 2>/dev/null | paste -sd' ' - || true)"
  prev=$(ls "$P"/logs/L3_rule_"$1"_r*.md 2>/dev/null | tail -1 || true)
  if [[ -n $prev ]]; then
    diff "$prev" "$P/L3_rule.md" > "$P/logs/rule_diff_${1}_r${2}.txt" || true
    h="$h $P/logs/rule_diff_${1}_r${2}.txt"
  fi
  cp "$P/L3_rule.md" "$P/logs/L3_rule_${1}_r${2}.md"
  h=$(echo $h); echo "${h:-none: this is the first round}"
}

ledger_finish() {  # $1 stage, $2 round, $3 judge's file: the ledger the judge wrote, checked against its verdict
  local prev=$P/logs/points_${1}_r$(( $2 - 1 )).md open
  LEDGER_MISSING=""
  if [[ ! -s $P/points.md ]]; then
    if [[ -s $prev ]]; then cp "$prev" "$P/points.md"; LEDGER_MISSING=1
      note "negotiation $1 round $2: the judge wrote no points.md; the previous ledger was kept"
    else ledger_seed "$3"; fi
  fi
  ledger_stamp "$1" "$2"
  open=$(open_blocking "$P/points.md" | paste -sd, -)
  [[ -n $open ]] || return 0
  # blocking points still open in the ledger override a verdict that says the rule is settled
  if [[ $1 == data ]]; then
    [[ $(data_check_state) == ok ]] && printf '\n(Set by the script: points.md lists blocking points still open: %s.)\nData check: PROBLEMS\n' "$open" >> "$3"
  else
    [[ $(review_state) == accept ]] && printf '\n(Set by the script: points.md lists blocking points still open: %s.)\nVerdict: CHANGES NEEDED\n' "$open" >> "$3"
  fi
  true
}

ledger_progress() {  # $1 stage, $2 round: progress | stalled | cycle, against the ledger of the round before
  local prev=$P/logs/points_${1}_r$(( $2 - 1 )).md cur=$P/points.md cp cc reopened missing new
  [[ -s $prev ]] || { echo progress; return; }
  cp=$(point_ids "$prev" "$CLOSED" blocking); cc=$(point_ids "$cur" "$CLOSED" blocking)
  reopened=$(comm -23 <(echo "$cp") <(echo "$cc") | grep . | paste -sd, - || true)
  missing=$(comm -23 <(point_ids "$prev" '[a-z]+') <(point_ids "$cur" '[a-z]+') | grep . | paste -sd, - || true)
  new=$(comm -13 <(echo "$cp") <(echo "$cc") | grep -c . || true)
  note "negotiation $1 round $2: $new blocking point(s) closed this round, $(open_blocking "$cur" | grep -c . || true) open${reopened:+; reopened: $reopened}${missing:+; dropped: $missing}"
  if [[ -n $reopened || -n $missing || -n $LEDGER_MISSING ]]; then echo cycle
  elif (( new >= 1 )); then echo progress
  else echo stalled; fi
}

review_rule() {  # $1 stage (draft | advice), $2 round. A fresh agent, read-only except its own files, judges the rule
  local stage=$1 h saved=("${MODEL_ARGS[@]+"${MODEL_ARGS[@]}"}")
  ROUND=$2; NROUND=$2; STAGE=$stage
  h=$(sha "$P/L3_rule.md")
  REVIEW_HISTORY=$(history_for "$stage" "$ROUND")
  [[ $stage == advice ]] || { NEGOTIATE=1; rm -f "$P/points.md"; }   # the judge writes the whole ledger anew
  (( ${#REVIEW_MODEL[@]} )) && MODEL_ARGS=("${REVIEW_MODEL[@]}")
  rm -f "$P/rule_review.md"
  unattended rule_review rule_review.md "$READ_TOOLS"
  MODEL_ARGS=("${saved[@]+"${saved[@]}"}")
  [[ $(sha "$P/L3_rule.md") == "$h" ]] || die "the reviewing agent changed $P/L3_rule.md; its review does not count." \
    "Check the rule file (the change is not approved), then rerun."
  printf '\nReview round: %s %s\nReviewed rule sha256: %s\n' "$stage" "$ROUND" "$h" >> "$P/rule_review.md"   # by the script
  if [[ $stage != advice ]]; then ledger_finish "$stage" "$ROUND" "$P/rule_review.md"; neg_log "round $stage $ROUND"; fi
  archive rule_review.md "${stage}_r${ROUND}"
  note "rule review $stage round $ROUND: $(review_state)"
  ROUND=""; NROUND=""; NEGOTIATE=""
}

data_run() {  # $1 negotiation round, or empty for the first check of this version of the rule
  local n h
  n=$(sed -n 's/^Data check round: //p' "$P/data_check.md" 2>/dev/null | tail -1 || true); n=$(( ${n:-0} + 1 ))
  archive data_check.md "r$((n - 1))"
  if [[ -n ${1:-} ]]; then
    STAGE=data; NROUND=$1; NEGOTIATE=1; REVIEW_HISTORY=$(history_for data "$1"); rm -f "$P/points.md"
  fi
  rm -f "$P/data_check.md"
  h=$(sha "$P/L3_rule.md")
  ROUND=$n; unattended_run data_check "$(prompt data_check)" data_check.md; ROUND=""
  printf '\nData check round: %s\nChecked rule sha256: %s\n' "$n" "$h" >> "$P/data_check.md"
  if [[ -n ${1:-} ]]; then ledger_finish data "$1" "$P/data_check.md"; neg_log "round data $1"; fi
  note "data check round $n${1:+ (negotiation round $1)}: $(data_check_state)"
  NROUND=""; NEGOTIATE=""
}

revise_rule() {  # $1 stage, $2 round, $3 the judge's file. The author answers each point that is not closed
  local hp=""
  ROUND=$2; NROUND=$2; STAGE=$1; REVIEW_INPUT=$3; NEGOTIATE=1
  [[ -s $P/points.md ]] && hp=$(sha "$P/points.md")
  rm -f "$P/rule_response.md"
  unattended_run rule_revise "$(prompt rule_revise)" rule_response.md rule
  if [[ -n $hp && $(sha "$P/points.md" 2>/dev/null) != "$hp" ]]; then   # the ledger is the judge's: undo the author's edit
    cp "$P/logs/points_${1}_r${2}.md" "$P/points.md"; note "the author edited points.md in round $2; the edit was undone"
  fi
  archive rule_response.md "${1}_r${2}"
  ROUND=""; NROUND=""; REVIEW_INPUT=""; NEGOTIATE=""
}

close_rule() {  # $1 stage, $2 round: no agreement; the author sets each unsettled point to the conservative default
  ROUND=$2; STAGE=$1; REVIEW_INPUT=$P/rule_review.md
  rm -f "$P/rule_response.md"
  unattended_run rule_close "$(prompt rule_close)" rule_response.md rule
  archive rule_response.md "${1}_close"
  grep -q '^## Unresolved review points' "$P/L3_rule.md" || die "the closing step did not list the open points in $P/L3_rule.md." \
    "Review the rule yourself and run ./audit.sh $ID --approve rule"
  printf '\nClosed after %s rounds with blocking points unsettled. Each was set to the conservative default (see\n"Unresolved review points" in L3_rule.md). This closed version was not reviewed again.\nClosed rule sha256: %s\n' \
    "$2" "$(sha "$P/L3_rule.md")" >> "$P/rule_review.md"
  note "rule review $1 closed after $2 rounds"
  ROUND=""; REVIEW_INPUT=""
}

judge() { case $1 in draft) review_rule draft "$2" ;; data) data_run "$2" ;; esac; }
judge_file() { case $1 in draft) echo "$P/rule_review.md" ;; data) echo "$P/data_check.md" ;; esac; }
settled() { case $1 in draft) [[ $(review_state) == accept || $(review_state) == closed ]] ;; data) [[ $(data_check_state) == ok ]] ;; esac; }
unsettled_lines() { points "$P/points.md" | grep -E '\] (open|insist|ruling):' | head -6 | cut -c1-160 || true; }
neg_cap() {
  waiting "the agents used the run's negotiation allowance ($1 since a person last approved the rule)." \
    "Unsettled points ($P/points.md):" "$(unsettled_lines)" \
    "Edit $P/L3_rule.md as needed, then: ./audit.sh $ID --approve rule (your approval renews the allowance)."
}
neg_fallback() {  # $1 stage, $2 round, $3 why
  note "negotiation $1 ended without agreement after round $2: $3"
  if [[ $1 == draft ]]; then close_rule draft "$2"; return 0; fi
  waiting "the data negotiation ended without agreement ($3); a person needs to look." \
    "Unsettled points ($P/points.md):" "$(unsettled_lines)" \
    "Edit $P/L3_rule.md (dated amendments), then: ./audit.sh $ID --approve rule."
}

negotiate() {  # $1 stage (draft | data), $2 the findings that open it (the data check). Ends settled or closed, or waits
  local stage=$1 r=0 ruling=0 confirm=0 prog s n
  if [[ -s $P/points.md && $(ledger_stage) == "$stage" ]]; then r=$(ledger_round); r=${r:-0}   # continue it
  else
    [[ -s $P/points.md ]] && mv "$P/points.md" "$P/logs/points_$(ledger_stage)_final.md"
    read -r s n < <(since_reset)
    (( s >= RUN_NEGOTIATIONS )) && neg_cap "$s negotiations"
    if [[ $stage == data ]] && ls "$P"/logs/*_data_r* >/dev/null 2>&1; then   # files of an earlier data negotiation
      mkdir -p "$P/logs/earlier_data_$STAMP"; mv "$P"/logs/*_data_r* "$P/logs/earlier_data_$STAMP/"
    fi
    neg_log "start $stage"; note "negotiation $stage started"
    if [[ -n ${2:-} ]]; then
      ledger_seed "$2"; ledger_stamp "$stage" 0; cp "$P/L3_rule.md" "$P/logs/L3_rule_${stage}_r0.md"
    elif [[ $stage == draft && $(review_stage) == draft && $(review_state) != none ]]; then   # a review from before the ledger
      r=$(review_round); r=${r:-1}; ledger_seed "$P/rule_review.md"; ledger_stamp draft "$r"
    fi
  fi
  if [[ $stage == draft && $(review_state) == none ]]; then r=$((r + 1)); review_rule draft "$r"; fi
  while :; do
    settled "$stage" && return 0
    (( r >= HARD_ROUNDS )) && { neg_fallback "$stage" "$r" "the cap of $HARD_ROUNDS rounds"; return 0; }
    read -r s n < <(since_reset)
    (( n >= RUN_ROUNDS )) && neg_cap "$n rounds"
    revise_rule "$stage" "$r" "$(judge_file "$stage")"
    r=$((r + 1)); RULING=$(( ruling ? 1 : 0 )); judge "$stage" "$r"; RULING=0
    settled "$stage" && return 0
    if (( ruling )); then   # a rulings round: every blocking point must now be closed or carry a ruling
      ruling=0; confirm=1
      [[ -z $(point_ids "$P/points.md" '(open|insist)' blocking) ]] || { neg_fallback "$stage" "$r" "the rulings round left points without a ruling"; return 0; }
    elif (( confirm )); then
      neg_fallback "$stage" "$r" "the rulings were not all applied"; return 0
    else
      prog=$(ledger_progress "$stage" "$r")
      if [[ $prog != progress ]]; then ruling=1; note "negotiation $stage round $r: $prog; the next round rules on every open point"; fi
    fi
  done
}

accept_rule() {  # unattended: settle the rule by negotiation, then approve it (outside the container only)
  negotiate "$@"
  if in_container; then
    STARTED_HINT=""; waiting "the negotiation settled $P/L3_rule.md; docker-audit.sh records it and starts again."
  fi
  if [[ $1 == draft && $(review_state) == closed ]]; then record_approval rule auto-closed
    echo "[approved] $P/L3_rule.md (no agreement; unsettled points set to the conservative default)"
  else record_approval rule auto-reviewed
    echo "[approved] $P/L3_rule.md (settled with the agent that raised the points, not by a person)"; fi
}

rule_gate() {  # unattended: a settled rule before L2 runs (or before L3 if L2 is done already)
  local st stage; st=$(approval_state rule)
  if [[ $st == missing ]]; then
    unattended_run L3a_rule "$(prompt L3a_rule)" L3_rule.md
    st=draft
  fi
  case $st in
    approved) return 0 ;;
    draft) accept_rule draft ;;
    changed) stage=$(ledger_stage); accept_rule "${stage:-draft}" ;;   # edited after an approval, by agents or a person
  esac
}

data_gate() {  # after L2: can the rule be applied to the data L2 produced? Shapes and counts only, no outcomes
  [[ $(data_check_state) == ok ]] && return 0
  [[ $(data_check_state) == none ]] && data_run ""
  [[ $(data_check_state) == ok ]] && return 0
  [[ $(data_check_state) == problems ]] || die "$P/data_check.md does not end with 'Data check: OK' or 'Data check: PROBLEMS'." "Rerun to check again."
  accept_rule data "$P/data_check.md"   # the data checker and the author negotiate amendments; the checker judges
}

# --- How each L2/L3 level of this call starts: fresh, or building on earlier work -------------------------------
decided_so_far() {
  echo "[reuse] decided so far:"
  if [[ -s $P/report.md ]]; then sed -n '/^## 1\. Summary/,/^## 2\./p' "$P/report.md" | sed '$d' | sed 's/^/        /'; fi
  [[ -s $P/L3_rule.md ]] && echo "        L3 rule: $(approval_state rule)$([[ -n $(approved_how rule) ]] && echo " ($(approved_how rule))")"
  echo "        result folders: $(ls -d "$P"/results/*/ 2>/dev/null | wc -l | tr -d ' ') in $P/results/"
}

start_level() {  # $1 level name, $2 fresh|reuse, $3 the run's mode (interactive | unattended | script), $4 why: set earlier work aside, record the decision
  local i j f g had moved="" earlier=0 t; t=$(date -u +%Y-%m-%dT%H:%M:%SZ)
  for i in 0 1 2 3; do [[ ${LEVEL_NAMES[$i]} == "$1" ]] && break; done
  has_earlier "$1" && earlier=1
  mkdir -p "$P/logs"
  for (( j = i; j <= 3; j++ )); do   # this level's file, and the later levels built on it
    f=${LEVEL_NAMES[$j]}; had=0
    if [[ -s $P/$f.md ]]; then had=1; mv "$P/$f.md" "$(prev_name "$f")"; moved="$moved $f.md"; fi
    if (( j == 3 )) && { { (( j == i )) && [[ $2 == fresh ]]; } || (( j > i && had )); }; then
      for g in L3_rule rule_review points data_check; do   # L3 starts over: its rule is written again
        if [[ -s $P/$g.md ]]; then mv "$P/$g.md" "$(prev_name "$g")"; moved="$moved $g.md"; fi
      done
      echo "$t" > "$P/logs/rule_reset.txt"; echo "$t reset" >> "$P/logs/negotiation.log"
    fi
    if (( j > i && had && j >= 2 )); then echo "fresh $t script ${1} ran again" > "$(decision_file "$f")"; fi
  done
  if (( i <= 2 )) && [[ -s $P/data_check.md ]]; then   # new L2 data: the rule is checked against it again
    mv "$P/data_check.md" "$(prev_name data_check)"; moved="$moved data_check.md"
  fi
  (( i >= 2 )) && echo "$2 $t $3 $4" > "$(decision_file "$1")"
  (( earlier || ${#moved} )) || [[ $2 == reuse ]] || return 0   # a first run: nothing to say
  local L=L$i
  if [[ $2 == reuse ]]; then echo "[reuse] $L builds on earlier work ($3: $4).${moved:+ Set aside in $P/logs/ (suffix _prev_$STAMP):$moved}"
    decided_so_far
  else echo "[fresh] $L runs from its start ($3: $4).${moved:+ Set aside in $P/logs/ (suffix _prev_$STAMP):$moved}"
    if [[ $3 != script ]] && (( i >= 2 )); then echo "        To build on the earlier work of $L instead, stop now (Ctrl-C) and add --reuse."; fi
  fi
  note "$L starts $2 ($3: $4)${moved:+; set aside$moved}"
}

reuse_hint() {  # the command that continues a stopped unattended run, for its stop message
  local c=./audit.sh a=(--level "$LEVEL" --unattended)
  if in_container; then c=./docker-audit.sh; else a+=(--no-container); fi
  (( ACCEPT )) && a+=(--accept-defaults)
  (( ${#MODEL_ARGS[@]} )) && a+=("${MODEL_ARGS[@]}")
  (( ${#REVIEW_MODEL[@]} )) && a+=(--review-model "${REVIEW_MODEL[1]}")
  echo "To continue this run, building on what it made: $c $ID ${a[*]} --reuse"
  echo "Without --reuse, the level starts fresh: what this run made moves to logs/ and is not used."
}

plan_level() {  # $1 L2/L3 level name that runs in this call: fresh, reuse, or (unattended) resume
  local f; f=$(decision_file "$1")
  # docker-audit.sh starting the container again after an approval it made itself (--resumed): the run resumes.
  # Any command a person types follows its flag: without --reuse the level starts fresh, with it it builds on
  # earlier work. So every stop of an unattended run prints the --reuse command (reuse_hint)
  (( UNATTENDED )) && STARTED_HINT=1
  if (( UNATTENDED && RESUMED )) && [[ -s $f && ! -s $P/$1.md && $(cut -d' ' -f3 "$f") != interactive ]]; then
    echo "[resume] $1: the unattended run that started $(cut -d' ' -f2 "$f") ($(cut -d' ' -f1 "$f"), $(cut -d' ' -f4- "$f")) resumes from what it made."
    return 0
  fi
  if has_earlier "$1"; then (( UNATTENDED )) || HINT_LEVELS="${HINT_LEVELS:-} $1"; fi
  local mode=interactive; (( UNATTENDED )) && mode=unattended
  if (( REUSE )); then start_level "$1" reuse "$mode" "--reuse"
  else start_level "$1" fresh "$mode" "the command has no --reuse"; fi
}

if (( ! REPORT_ONLY )); then
  first=${LEVEL#L}; RUN_LIST=()   # the levels that run in this call: the one asked for, and earlier ones not done
  for (( i = 0; i <= first; i++ )); do
    f=${LEVEL_NAMES[$i]}
    if (( i == first )) || [[ ! -s $P/$f.md ]]; then RUN_LIST+=("$f"); fi
  done
  for f in "${RUN_LIST[@]}"; do
    case $f in
      L0_read|L1_code) if [[ -s $P/$f.md ]]; then
                         (( REUSE )) && warn "--reuse applies to L2 and L3; $f runs from its start."
                         start_level "$f" fresh script "asked again"; fi ;;
      *) (( UNATTENDED )) || plan_level "$f" ;;   # unattended: after the brief is approved
    esac
  done

  [[ -s $P/L0_read.md ]] || unattended L0_read L0_read.md "$READ_TOOLS"
  if [[ $LEVEL != L0 ]]; then [[ -s $P/L1_code.md ]] || unattended L1_code L1_code.md "$CODE_TOOLS"; fi
  if (( UNATTENDED )) && [[ $LEVEL == L2 || $LEVEL == L3 ]]; then
    brief_gate
    for f in "${RUN_LIST[@]}"; do if [[ $f == L2_reproduce || $f == L3_test ]]; then plan_level "$f"; fi; done
    # L3: the rule is written and settled before L2 runs, so it is fixed before any result is seen
    if [[ $LEVEL == L3 ]]; then rule_gate; fi
    [[ -s $P/L2_reproduce.md ]] || unattended_run L2_reproduce "$(prompt L2_reproduce; prompt unattended)" L2_reproduce.md
    if [[ $LEVEL == L3 ]]; then
      data_gate
      RULE_APPROVED="$(approved_at rule), sha256 $(approved_hash rule)"
      unattended_run L3_test "$(prompt L3_test; prompt L3b_run; prompt unattended)" L3_test.md
    fi
  else
    if [[ $LEVEL == L2 || $LEVEL == L3 ]]; then [[ -s $P/L2_reproduce.md ]] || interactive L2_reproduce L2_reproduce.md; fi
    if [[ $LEVEL == L3 ]]; then [[ -s $P/L3_test.md ]] || interactive L3_test L3_test.md; fi
  fi
fi
# keep the previous report until the new one is written; put it back if this step fails or is interrupted
[[ -s $P/report.md ]] && mv "$P/report.md" "$P/report.prev.md"
trap '[[ ! -s $P/report.md && -s $P/report.prev.md ]] && mv "$P/report.prev.md" "$P/report.md" && echo "[warn] previous report kept" >&2' EXIT
APPROVAL_NOTE=$(approval_note)
unattended report report.md "$READ_TOOLS"
rm -f "$P/report.prev.md"

echo
echo "[done] $P/report.md"
notify done
sed -n '/^## 1\. Summary/,/^## 2\./p' "$P/report.md" | sed '$d'
