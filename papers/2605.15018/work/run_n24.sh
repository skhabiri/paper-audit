#!/bin/bash
# C2 n=24 at 2x2 reps, 1 worker (n=24 needs ~4 GB/worker; 3 workers were killed). Wrapper only.
P=$(cd "$(dirname "$0")/.." && pwd); cd $P/code/exp1_simulation
export OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 NUMBA_NUM_THREADS=1
uv run --project $P/work python -u main_mixing.py --save_dir $P/results/full/mixing_paper_n24 --small_n_grid 24 --graph_p_grid 0.2,1.0 --num_chains 1000 --graph_reps 2 --init_reps 2 --num_workers 1 2>&1 | tee $P/logs/full_c2_paper_n24_2x2_$(date -u +%Y%m%dT%H%M%SZ).log
