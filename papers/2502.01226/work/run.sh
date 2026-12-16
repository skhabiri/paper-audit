#!/usr/bin/env bash
# L2 entry point. quick: HP-GP-TS and Oracle GP-TS, |P|=16, seed 1, one at a time.
# full <S> <workers>: seeds 1..S, |P| in 5 8 12 16, both algorithms, seed-major, <workers> runs at once.
# Finished runs are skipped (run_one.sh), so full can be restarted.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
MODE=${1:-quick}
if [ "$MODE" = quick ]; then
  bash "$HERE/run_one.sh" hp 16 1
  bash "$HERE/run_one.sh" or 16 1
elif [ "$MODE" = full ]; then
  S=${2:?seeds}; W=${3:?workers}
  for s in $(seq 1 "$S"); do for P in 5 8 12 16; do for a in hp or; do echo "$a $P $s"; done; done; done \
    | xargs -P "$W" -L 1 bash "$HERE/run_one.sh"
else
  echo "usage: run.sh quick | full <seeds> <workers>"; exit 2
fi
echo "EXIT_CODE=$?"
