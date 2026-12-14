#!/usr/bin/env bash
# Run audit.sh inside the paper-audit Docker image. Same arguments as audit.sh.
#
#   ./docker-audit.sh <arXiv ID | arXiv URL | paper.pdf> [audit.sh options]
#
# Needs: Docker running, the image built (docker build -t paper-audit .), and your own credential in the
# environment: CLAUDE_CODE_OAUTH_TOKEN (Claude subscription, from `claude setup-token`) or ANTHROPIC_API_KEY.
# If both are set, only the subscription token is passed. The container sees only papers/ (L0, L1, --report-only) or papers/<id>/ (L2, L3), plus a local PDF
# or --code folder you pass, read-only. Phase 1 (docs/docker-design.md): --compute local or colab only, CPU only.
# Set PAPER_AUDIT_IMAGE to use another image tag. With --unattended --accept-defaults, a brief the agent drafts is
# approved here as drafted (marked "not reviewed") and the run starts again. With --accept-rule, an L3 rule that a
# separate reviewing agent accepted is approved here too (marked as such); one it rejects waits for you.
set -euo pipefail
REPO=$(cd "$(dirname "$0")" && pwd)
IMAGE=${PAPER_AUDIT_IMAGE:-paper-audit}

die() { echo "[error] $1" >&2; shift; for line in "$@"; do echo "        $line" >&2; done; exit 1; }

[[ $# -ge 1 ]] || die "no paper given." "Example: ./docker-audit.sh 2604.01342  (same options as ./audit.sh)"
for a in "$@"; do  # approvals and status are plain bash on your own machine; approvals cannot be made inside
  [[ $a == --approve || $a == --status ]] && exec "$REPO/audit.sh" "$@"
done
command -v docker >/dev/null || die "the docker command was not found." "Install Docker (https://docs.docker.com/get-docker/)."
docker info >/dev/null 2>&1 || die "Docker is not running." "Start Docker Desktop (or the Docker service) and rerun."
docker image inspect "$IMAGE" >/dev/null 2>&1 || die "the image '$IMAGE' was not found." \
  "Build it: docker build -t paper-audit $REPO" \
  "or pull the published one: docker pull ghcr.io/skhabiri/paper-audit:v0.3 && export PAPER_AUDIT_IMAGE=ghcr.io/skhabiri/paper-audit:v0.3"
if [[ -n ${CLAUDE_CODE_OAUTH_TOKEN:-} ]]; then
  AUTH=(-e CLAUDE_CODE_OAUTH_TOKEN)          # Claude subscription
elif [[ -n ${ANTHROPIC_API_KEY:-} ]]; then
  AUTH=(-e ANTHROPIC_API_KEY)                # API, billed per token
else
  die "no credential set: the image has none, so pass your own." \
    "Claude subscription: run 'claude setup-token', then export CLAUDE_CODE_OAUTH_TOKEN=<the token it prints>" \
    "API key: export ANTHROPIC_API_KEY=<your key> (a key with a spending limit is best)"
fi

SRC=$1; shift
ARGS=(); MOUNTS=(); ENVS=(); LEVEL=L1; REPORT_ONLY=0; COMPUTE=""; ACCEPT=0; ACCEPT_RULE=0
while [[ $# -gt 0 ]]; do
  case $1 in
    --level) LEVEL=${2:-}; ARGS+=("$1" "${2:-}"); shift 2 ;;
    --report-only) REPORT_ONLY=1; ARGS+=("$1"); shift ;;
    --accept-defaults) ACCEPT=1; ARGS+=("$1"); shift ;;
    --accept-rule) ACCEPT_RULE=1; ARGS+=("$1"); shift ;;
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
if [[ $LEVEL == L2 || $LEVEL == L3 ]] && (( ! REPORT_ONLY )); then
  [[ -d $REPO/papers/$ID ]] || die "papers/$ID does not exist yet." \
    "Run L0/L1 first: ./docker-audit.sh $SRC   (L2/L3 mount only the paper's own folder)"
  MOUNTS+=(-v "$REPO/papers/$ID:/audit/papers/$ID")
  ENVS+=(-e "UV_PROJECT_ENVIRONMENT=/home/auditor/venvs/$ID")
else
  mkdir -p "$REPO/papers"
  MOUNTS+=(-v "$REPO/papers:/audit/papers")
fi

TTY=(); [[ -t 0 && -t 1 ]] && TTY=(-it)
USR=(); [[ $(uname -s) == Linux ]] && USR=(--user "$(id -u):$(id -g)")  # Docker Desktop maps file owners itself

run_container() {
  docker run --rm --init --shm-size=2g "${TTY[@]+"${TTY[@]}"}" "${USR[@]+"${USR[@]}"}" \
    --hostname paper-audit \
    "${MOUNTS[@]}" "${APPROVAL_MOUNT[@]+"${APPROVAL_MOUNT[@]}"}" \
    -e PAPER_AUDIT_CONTAINER=1 \
    -v paper-audit-claude:/home/auditor/.claude \
    -v paper-audit-uv-cache:/home/auditor/.cache/uv \
    -v paper-audit-venvs:/home/auditor/venvs \
    "${AUTH[@]}" \
    "${ENVS[@]+"${ENVS[@]}"}" \
    "$IMAGE" "$SRC_IN" "${ARGS[@]+"${ARGS[@]}"}"
}

# --accept-defaults / --accept-rule: the container stops (exit 3) when the brief is drafted or the rule has passed
# its separate review, since nothing inside it may approve. Approve here, on your machine, and start again.
# Each approval happens at most once; anything else that stops the run (a rule the review rejected, a question in
# BLOCKED.md) is left to you.
APPROVALS=$REPO/approvals/$ID.txt
rc=0; run_container || rc=$?
for _ in 1 2; do
  (( rc == 3 )) || break
  if (( ACCEPT )) && [[ -s $REPO/papers/$ID/brief.md ]] && ! grep -q '^brief ' "$APPROVALS" 2>/dev/null; then
    "$REPO/audit.sh" "$ID" --approve brief --accept-defaults || break
  elif (( ACCEPT_RULE )) && [[ -s $REPO/papers/$ID/L3_rule.md ]] && ! grep -q '^rule ' "$APPROVALS" 2>/dev/null \
       && grep -q '^Verdict: ACCEPT$' "$REPO/papers/$ID/rule_review.md" 2>/dev/null; then
    "$REPO/audit.sh" "$ID" --approve rule --accept-rule || break
  else
    break
  fi
  rc=0; run_container || rc=$?
done
exit $rc
