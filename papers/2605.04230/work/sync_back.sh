#!/usr/bin/env bash
# Copy logs/ and results/ from the Lor instance into papers/2605.04230/ (via a staging folder), once or every N seconds.
#   work/sync_back.sh <instance-id> [interval_s]
set -uo pipefail
P=$(cd "$(dirname "$0")/.." && pwd); ID=$1; EVERY=${2:-0}
while true; do
  st=$P/remote_sync; rm -rf "$st"; mkdir -p "$st"
  lor compute instance cp -r "$ID:/root/b/logs" "$st/logs" > /dev/null 2>&1 && rsync -a "$st/logs/" "$P/logs/"
  lor compute instance cp -r "$ID:/root/b/results" "$st/results" > /dev/null 2>&1 && rsync -a "$st/results/" "$P/results/remote/"
  echo "$(date -u +%FT%TZ) synced: $(ls "$P"/logs/c1_*.log 2>/dev/null | wc -l | tr -d ' ') c1 logs, $(grep -l 'Training complete! Total' "$P"/logs/c1_*.log 2>/dev/null | wc -l | tr -d ' ') finished"
  [[ $EVERY -gt 0 ]] || break; sleep "$EVERY"
done
