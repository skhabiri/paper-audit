#!/usr/bin/env bash
# Run audit.sh inside the paper-audit Docker image. Same arguments as audit.sh.
#
#   ./docker-audit.sh <arXiv ID | arXiv URL | paper.pdf> [audit.sh options]
#
# Needs: Docker running, the image built (docker build -t paper-audit .), and your own credential in the
# environment: CLAUDE_CODE_OAUTH_TOKEN (Claude subscription, from `claude setup-token`) or ANTHROPIC_API_KEY.
# If both are set, only the subscription token is passed. Without either, the token is read from a file readable
# only by you: --token-file <path>, or $PAPER_AUDIT_TOKEN_FILE, or ~/.config/paper-audit/token (chmod 600), so the
# run can start from any shell. The container sees only papers/ (L0, L1, --report-only) or papers/<id>/ (L2, L3), plus a local PDF
# or --code folder you pass, read-only. A new paper asked for at L2/L3 runs L0/L1 first (all of papers/ mounted), then
# continues with only papers/<id>/. Phase 1 (docs/docker-design.md): --compute local or colab only, CPU only.
# Set PAPER_AUDIT_IMAGE to use another image tag. With --unattended --accept-defaults, a brief the agent drafts is
# approved here as drafted (marked "not reviewed") and the run starts again. With --unattended, an L3 rule the agents
# settled by negotiation is recorded here too (marked as such), and the run starts again.
set -euo pipefail
REPO=$(cd "$(dirname "$0")" && pwd)
IMAGE=${PAPER_AUDIT_IMAGE:-paper-audit}

die() { echo "[error] $1" >&2; shift; for line in "$@"; do echo "        $line" >&2; done; exit 1; }

[[ $# -ge 1 ]] || die "no paper given." "Example: ./docker-audit.sh 2604.01342  (same options as ./audit.sh)"
for a in "$@"; do  # approvals, --extend and status are plain bash on your own machine; never made inside
  [[ $a == --approve || $a == --status || $a == --extend ]] && exec "$REPO/audit.sh" "$@"
done
command -v docker >/dev/null || die "the docker command was not found." "Install Docker (https://docs.docker.com/get-docker/)."
docker info >/dev/null 2>&1 || die "Docker is not running." "Start Docker Desktop (or the Docker service) and rerun."
docker image inspect "$IMAGE" >/dev/null 2>&1 || die "the image '$IMAGE' was not found." \
  "Build it: docker build -t paper-audit $REPO" \
  "or pull the published one: docker pull ghcr.io/skhabiri/paper-audit:v0.9 && export PAPER_AUDIT_IMAGE=ghcr.io/skhabiri/paper-audit:v0.9"
SRC=$1; shift
ARGS=(); MOUNTS=(); ENVS=(); LEVEL=L1; REPORT_ONLY=0; COMPUTE=""; ACCEPT=0; UNATTENDED=0
TOKEN_FILE=${PAPER_AUDIT_TOKEN_FILE:-$HOME/.config/paper-audit/token}
while [[ $# -gt 0 ]]; do
  case $1 in
    --token-file) [[ -n ${2:-} ]] || die "--token-file needs a path"; TOKEN_FILE=$2; shift 2 ;;
    --level) LEVEL=${2:-}; ARGS+=("$1" "${2:-}"); shift 2 ;;
    --report-only) REPORT_ONLY=1; ARGS+=("$1"); shift ;;
    --accept-defaults) ACCEPT=1; ARGS+=("$1"); shift ;;
    --unattended) UNATTENDED=1; ARGS+=("$1"); shift ;;
    --compute) COMPUTE=${2:-}; ARGS+=("$1" "${2:-}"); shift 2 ;;
    --code)
      code=${2:-}
      if [[ -d $code ]]; then  # a local folder: mount it read-only and point audit.sh at the mount
        code_abs=$(cd "$code" && pwd)
        MOUNTS+=(-v "$code_abs:/input/code/$(basename "$code_abs"):ro")
        ARGS+=("$1" "/input/code/$(basename "$code_abs")")
      else
        ARGS+=("$1" "$code")
      fi
      shift 2 ;;
    *) ARGS+=("$1"); shift ;;
  esac
done

if [[ -z ${CLAUDE_CODE_OAUTH_TOKEN:-} && -z ${ANTHROPIC_API_KEY:-} && -f $TOKEN_FILE ]]; then
  perms=$(stat -f %Lp "$TOKEN_FILE" 2>/dev/null || stat -c %a "$TOKEN_FILE")
  [[ $perms == 600 || $perms == 400 ]] || die "$TOKEN_FILE can be read by other users (mode $perms)." "Run: chmod 600 $TOKEN_FILE"
  CLAUDE_CODE_OAUTH_TOKEN=$(tr -d '[:space:]' < "$TOKEN_FILE"); export CLAUDE_CODE_OAUTH_TOKEN
fi
if [[ -n ${CLAUDE_CODE_OAUTH_TOKEN:-} ]]; then
  AUTH=(-e CLAUDE_CODE_OAUTH_TOKEN)          # Claude subscription
elif [[ -n ${ANTHROPIC_API_KEY:-} ]]; then
  AUTH=(-e ANTHROPIC_API_KEY)                # API, billed per token
else
  die "no credential set: the image has none, so pass your own." \
    "Claude subscription: in a terminal (never through a chat's ! input, which shows it in the chat), run" \
    "'claude setup-token' and save the token: mkdir -p ~/.config/paper-audit && pbpaste > ~/.config/paper-audit/token && chmod 600 ~/.config/paper-audit/token" \
    "or export CLAUDE_CODE_OAUTH_TOKEN=<the token> in that shell." \
    "API key: export ANTHROPIC_API_KEY=<your key> (a key with a spending limit is best)"
fi

# The host's memory: in Docker Desktop the container gets only what Docker's settings allow, often far less.
if [[ $(uname -s) == Darwin ]]; then HOST_MEM=$(( $(sysctl -n hw.memsize) / 1073741824 ))
else HOST_MEM=$(awk '/MemTotal/{printf "%d", $2/1048576}' /proc/meminfo 2>/dev/null || true); fi
[[ -n $HOST_MEM ]] && ENVS+=(-e "PAPER_AUDIT_HOST_MEM_GB=$HOST_MEM")
# The image, so each run can record the environment its results came from (results are reused only on a match)
ENVS+=(-e "PAPER_AUDIT_IMAGE=$IMAGE" -e "PAPER_AUDIT_IMAGE_ID=$(docker image inspect -f '{{.Id}}' "$IMAGE" | cut -c1-19)")

# The paper's ID, worked out exactly as audit.sh does.
if [[ -f $SRC ]]; then
  src_abs=$(cd "$(dirname "$SRC")" && pwd)/$(basename "$SRC")
  ID=$(basename "$SRC" .pdf | tr -c 'A-Za-z0-9._\n-' '_')
  MOUNTS+=(-v "$src_abs:/input/$(basename "$SRC"):ro")
  SRC_IN=/input/$(basename "$SRC")
else
  ID=$(printf '%s' "$SRC" | sed -E 's#^https?://(www\.)?arxiv\.org/(abs|pdf)/##; s#\.pdf$##; s#v[0-9]+$##')
  SRC_IN=$SRC
fi

# Phase 1 runs only targets that need no keys or cloud tools inside the container.
if [[ -z $COMPUTE && -f $REPO/papers/$ID/compute.txt ]]; then
  COMPUTE=$(sed -n 's/^COMPUTE_SAVED=//p' "$REPO/papers/$ID/compute.txt")
fi
if [[ -n $COMPUTE && $COMPUTE != local && $COMPUTE != colab && ( $LEVEL == L2 || $LEVEL == L3 ) ]]; then
  die "--compute $COMPUTE is not supported in Docker yet (phase 1: local and colab only)." \
      "Run it without Docker: ./audit.sh $SRC ${ARGS[*]}"
fi

# Approvals: read-only, so nothing inside the container can approve its own brief or rule.
# Mounted whenever it exists, so the report can say how the run was approved.
APPROVAL_MOUNT=()
if [[ -n $ID && ( $LEVEL == L2 || $LEVEL == L3 ) ]] && (( ! REPORT_ONLY )); then
  mkdir -p "$REPO/approvals"; touch "$REPO/approvals/$ID.txt"
fi
[[ -f $REPO/approvals/$ID.txt ]] && APPROVAL_MOUNT=(-v "$REPO/approvals/$ID.txt:/audit/approvals/$ID.txt:ro")

# Mount: all of papers/ for L0, L1 and --report-only; only papers/<id>/ for L2 and L3 (the authors' code runs).
mkdir -p "$REPO/papers"
WIDE=(-v "$REPO/papers:/audit/papers")
NARROW=(-v "$REPO/papers/$ID:/audit/papers/$ID" -e "UV_PROJECT_ENVIRONMENT=/home/auditor/venvs/$ID")
if [[ $LEVEL == L2 || $LEVEL == L3 ]] && (( ! REPORT_ONLY )); then PAPER_MOUNT=("${NARROW[@]}"); else PAPER_MOUNT=("${WIDE[@]}"); fi

TTY=(); [[ -t 0 && -t 1 ]] && TTY=(-it)
USR=(); [[ $(uname -s) == Linux ]] && USR=(--user "$(id -u):$(id -g)")  # Docker Desktop maps file owners itself

host_clock() {  # the container's clock can drift (Docker Desktop's VM); record the host's own time for each run
  [[ -d $REPO/papers/$ID/logs ]] && echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) $*" >> "$REPO/papers/$ID/logs/host_clock.txt"
  true
}

run_container() {
  local rc=0
  host_clock "container start: $*"
  docker run --rm --init --shm-size=2g "${TTY[@]+"${TTY[@]}"}" "${USR[@]+"${USR[@]}"}" \
    --hostname paper-audit \
    "${MOUNTS[@]+"${MOUNTS[@]}"}" "${PAPER_MOUNT[@]}" "${APPROVAL_MOUNT[@]+"${APPROVAL_MOUNT[@]}"}" \
    -e PAPER_AUDIT_CONTAINER=1 \
    -v paper-audit-claude:/home/auditor/.claude \
    -v paper-audit-uv-cache:/home/auditor/.cache/uv \
    -v paper-audit-venvs:/home/auditor/venvs \
    "${AUTH[@]}" \
    "${ENVS[@]+"${ENVS[@]}"}" \
    "$IMAGE" "$SRC_IN" "$@" || rc=$?
  host_clock "container end: exit $rc"
  return $rc
}

# A new paper asked for at L2/L3: run L0 and L1 first in their own container (they create papers/<id>/ and need
# no code execution), then go on with only the paper's folder mounted.
if [[ $LEVEL == L2 || $LEVEL == L3 ]] && (( ! REPORT_ONLY )) && [[ ! -s $REPO/papers/$ID/L1_code.md ]]; then
  PRE=(); prev=""
  for a in "${ARGS[@]}"; do [[ $prev == --level ]] && a=L1; PRE+=("$a"); prev=$a; done
  [[ $prev == --level ]] && PRE+=(L1)
  echo "[docker] papers/$ID has no L1 yet: running L0 and L1 first, then $LEVEL"
  SAVED=("${PAPER_MOUNT[@]}"); PAPER_MOUNT=("${WIDE[@]}")
  run_container "${PRE[@]}"
  PAPER_MOUNT=("${SAVED[@]}")
  [[ -s $REPO/papers/$ID/L1_code.md ]] || die "L1 did not finish for $ID; see the messages above."
fi

# --accept-defaults / --unattended: the container stops (exit 3) when the brief is drafted or the agents have settled
# the rule, since nothing inside it may approve. Record it here, on your machine, and start again. audit.sh decides
# whether that is allowed (a brief only once; a rule only as the negotiation settled it); anything else that stops
# the run (a question in BLOCKED.md) is left to you.
# At most: brief, rule before L2, and two amended rules after data checks. The run started again this way resumes
# (--resumed); a command a person types follows its own flag (without --reuse a level starts fresh).
APPROVALS=$REPO/approvals/$ID.txt
rc=0; run_container "${ARGS[@]+"${ARGS[@]}"}" || rc=$?
for _ in 1 2 3 4; do
  (( rc == 3 )) || break
  if (( ACCEPT )) && [[ -s $REPO/papers/$ID/brief.md ]] && ! grep -q '^brief ' "$APPROVALS" 2>/dev/null; then
    "$REPO/audit.sh" "$ID" --approve brief --accept-defaults || break
  elif (( UNATTENDED )) && [[ -s $REPO/papers/$ID/L3_rule.md ]] \
       && "$REPO/audit.sh" "$ID" --approve rule --negotiated; then
    :
  else
    break
  fi
  rc=0; run_container "${ARGS[@]+"${ARGS[@]}"}" --resumed || rc=$?
done
if [[ -n ${PAPER_AUDIT_NOTIFY:-} ]]; then  # sent here, on your machine: the paper and the state, never results or paths
  case $rc in
    0) state=done ;;
    3) state="waiting for you"
       [[ $(head -1 "$REPO/papers/$ID/BLOCKED.md" 2> /dev/null) == "# Blocked: Claude usage limit" ]] && state="waiting: Claude usage limit" ;;
    *) state=failed ;;
  esac
  msg="paper-audit $ID $LEVEL: $state"
  ( PAPER_AUDIT_MESSAGE=$msg bash -c "$PAPER_AUDIT_NOTIFY" paper-audit-notify "$msg" ) > /dev/null 2>&1 < /dev/null &
fi
exit $rc
