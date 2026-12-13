# work/ for 2605.09209 L2 (C1 only)

- `pyproject.toml` / `uv.lock`: Python 3.12, torch 2.7.1 (Linux wheel = CUDA 12.6), torchvision 0.22.1, numpy 2.2.6,
  pandas 3.1.2, matplotlib 3.11.2. L1 found no pinned versions for the MNIST code, so these are chosen by us.
- `fetch_mnist.py`: downloads MNIST with torchvision's md5-checked downloader, TLS verification on. The authors'
  scripts disable TLS checks (`ITD_baseline.py:1-2`); with `work/data/MNIST/raw` present they skip the download.
  Checksums: `data/MNIST_sha256.txt`.
- `run.sh`: one entry point. It runs `code/data_hyper_cleaning/code/run_all_algorithms.py` unchanged, from `work/`
  as the working directory. No code was copied or edited.
- The rho=0.4/0.6, 60 s launcher is missing from the repo (L1). The command is rebuilt: flags copied from
  `run_data_hyper_cleaning_rho0p8_time120_inv50_all_gpu_r5.sbatch`, with rho, the 60 s budget, `--only-hg` and the
  paper's "cosine schedule to 0.01" in place of `inv`/50. `--outer-iterations` (cosine horizon) is unknown: 1000 and 30000.
- Not `python -I`: the authors' script imports its sibling modules from its own folder, which `-I` removes from
  `sys.path`. The code was read in L1 before running.
- CPU dry run on the Mac (2026-12-12): `bash work/run.sh quick cpu`, both methods, no errors, no download
  (`logs/L2_smoke_cpu_*.log`, `results/L2_smoke_cpu/`).

## L3 (2026-12-13)
- `run.sh quick|full` now runs the L3 test (C1, matched outer steps, rule in `L3_test.md`). The L2 modes were renamed
  `l2-quick` / `l2-full`; `anchor` and `hardware` are unchanged. The authors' code is still run unchanged.
- Each (rho, seed) is one invocation `--runs 1 --seed-offset <seed-2424> --outer-iterations <steps>` with no time
  budget; the jobs run in parallel (step-matched, so timing does not affect results).
- `l3_verdict.py` applies the written rule to each job's `history_all_runs.csv` and writes `VERDICT.txt`.
- CPU dry run on the Mac: `bash work/run.sh quick cpu 3` (`results/20261213T151420Z_quick/`, `logs/L3_quick_*`,
  `logs/L3_dryrun_cpu_*.log`), all jobs exit 0, no download.
