#!/bin/bash
# L3 test entry point.  usage: work/run_l3.sh quick|full [c1|c2|c3|all]
# Writes papers/<id>/results/<UTC time>_<mode>/VERDICT.txt. Does not edit code/.
# Named run_l3.sh because work/run.sh is the L2 wrapper (see L3_rule.md note 1).
set -uo pipefail
MODE=${1:-quick}; WHICH=${2:-all}
P=$(cd "$(dirname "$0")/.." && pwd)
TS=$(date -u +%Y%m%dT%H%M%SZ)
R=$P/results/${TS}_${MODE}; L=$P/logs; mkdir -p "$R" "$L"
export OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 NUMEXPR_NUM_THREADS=1 NUMBA_NUM_THREADS=1
PY="uv run --project $P/work python -I"
# rule integrity
H0=$(sha256sum "$P/L3_rule.md" | cut -d' ' -f1); echo "L3_rule.md sha256 before: $H0" | tee "$L/l3_${MODE}_${TS}.log"
run(){ name=$1; shift; "$@" 2>&1 | tee -a "$L/l3_${MODE}_${name}_${TS}.log"; }
if [[ $WHICH == c1 || $WHICH == all ]]; then run c1 $PY $P/work/l3/c1.py $MODE $R; fi
if [[ $WHICH == c3 || $WHICH == all ]]; then
  RR=""
  if [[ $MODE == full ]]; then
    # Reported item 1: rerun main_surrogate.py with the L2 flags + 400 unique checkpoints (needs --quadratic_max_n 129 for quadratic at n=128)
    ( cd $P/code/exp1_simulation && run c3rerun uv run --project $P/work python -u main_surrogate.py --save_dir $R/surrogate_rerun --scenario all --n_grid 64,128 --nreps 5 --quadratic_max_n 129 --num_unique_checkpoints 400 )
    RR=$R/surrogate_rerun
  fi
  run c3 $PY $P/work/l3/c3.py $MODE $R $RR
fi
if [[ $WHICH == c2 || $WHICH == all ]]; then run c2 $PY $P/work/l3/c2.py $MODE $R; fi
H1=$(sha256sum "$P/L3_rule.md" | cut -d' ' -f1)
{ echo "VERDICT (mode=$MODE, claims=$WHICH, run $TS UTC)"; echo "L3_rule.md sha256 before=$H0 after=$H1 $([ "$H0" = "$H1" ] && echo unchanged || echo CHANGED)"; echo
  for c in c1 c3 c2; do [ -f $R/VERDICT_$c.txt ] && { echo "=================== $c"; cat $R/VERDICT_$c.txt; echo; }; done; } > $R/VERDICT.txt
echo "wrote $R/VERDICT.txt"
