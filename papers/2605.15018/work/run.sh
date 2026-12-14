#!/bin/bash
# usage: work/run.sh quick|full   (run from anywhere). Wrapper only; code/ is not edited.
# Changes vs authors' scripts: none to code; all paper settings passed as flags; outputs redirected via --save_dir to results/.
set -uo pipefail
MODE=${1:-quick}
P=$(cd "$(dirname "$0")/.." && pwd)
SIM=$P/code/exp1_simulation
R=$P/results/$MODE; L=$P/logs; mkdir -p $R $L
TS=$(date -u +%Y%m%dT%H%M%SZ)
export OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 NUMEXPR_NUM_THREADS=1 NUMBA_NUM_THREADS=1
PY="uv run --project $P/work python -u"
run(){ name=$1; shift; (cd $SIM && $PY "$@") 2>&1 | tee $L/${MODE}_${name}_$TS.log; }
if [ $MODE = quick ]; then
  run c2 main_mixing.py --save_dir $R/mixing --small_n_grid 8 --graph_p_grid 0.2 --u_lambda_grid 1 --omega_intervals "0.5,1.0" --num_chains 1000 --graph_reps 1 --init_reps 1 --num_workers 2 &
  run c3acc main_accuracy.py --save_dir $R/accuracy --scenario scenario1 --n_grid 32 --num_samples 2000 --burnin_exponent 2.5 --init_mode greedy --nreps 1 &
  run c3sur main_surrogate.py --save_dir $R/surrogate --scenario scenario1 --n_grid 64 --num_samples 2000 --nreps 1 --quadratic_max_n 128 &
  run c4 main_sweep.py --save_dir $R/sweep --p_grid 0.5 --lam_bar_grid 1,32 --beta_grid 1 --nreps 1 --num_samples 1000 --burn_in 10000 &
  wait
else
  case ${2:-all} in
  c2|all)
  run c2_paper main_mixing.py --save_dir $R/mixing_paper --small_n_grid 8,16,24 --graph_p_grid 0.2,1.0 --num_chains 1000 --graph_reps 3 --init_reps 3 --num_workers 4
  run c2_default main_mixing.py --save_dir $R/mixing_default --small_n_grid 8 --graph_p_grid 0.2,1.0 --num_chains 10000 --graph_reps 1 --init_reps 1 --num_workers 4 ;;&
  c3|all)
  run c3acc_paper main_accuracy.py --save_dir $R/accuracy_paper --scenario all --n_grid 32,64,128 --num_samples 20000 --burnin_exponent 2.5 --init_mode greedy --nreps 5 &
  run c3acc_default main_accuracy.py --save_dir $R/accuracy_default --scenario all --n_grid 32 &
  run c3sur main_surrogate.py --save_dir $R/surrogate --scenario all --n_grid 64,128 --nreps 5 --quadratic_max_n 128 &
  wait ;;&
  c4|all)
  run c4_paper main_sweep.py --save_dir $R/sweep_paper --burn_in 10000 --nreps 5 --beta_grid 1,10,100 &
  run c4_default main_sweep.py --save_dir $R/sweep_default --burn_in 50000 --nreps 5 --beta_grid 1,10,100 &
  wait ;;
  esac
fi
