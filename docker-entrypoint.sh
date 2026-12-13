#!/usr/bin/env bash
# Entry point of the paper-audit image.
#   docker run ... paper-audit <paper> [options]   -> runs audit.sh, as always
#   docker run ... paper-audit bash -c '...'       -> runs that program instead (checks, cloud pods' start commands)
# A program is run only if its name is a command on the PATH and not a file argument such as a local PDF.
set -euo pipefail
if [[ -n ${1:-} && $1 != -* && ! -f $1 ]] && command -v -- "$1" >/dev/null 2>&1; then
  exec "$@"
fi
exec /audit/audit.sh "$@"
