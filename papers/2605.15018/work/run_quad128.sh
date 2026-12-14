#!/bin/bash
# Extra: quadratic surrogate at n=128. main_surrogate.py:1044 uses n < quadratic_max_n, so 128 needs 129.
P=$(cd "$(dirname "$0")/.." && pwd); cd $P/code/exp1_simulation
export OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 NUMBA_NUM_THREADS=1
uv run --project $P/work python -u main_surrogate.py --save_dir $P/results/full/surrogate_n128_quad --scenario all --n_grid 128 --nreps 5 --quadratic_max_n 129 2>&1 | tee $P/logs/full_c3sur_n128_quad_$(date -u +%Y%m%dT%H%M%SZ).log
