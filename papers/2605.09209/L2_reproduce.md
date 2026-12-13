# L2 reproduce: Select-then-differentiate: Solving Bilevel Optimization with Manifold Lower-level Solution Sets (2605.09209)

Scope (agreed before the run): C1 only, MNIST data hyper-cleaning, HG-baseline vs HG-MS, ρ = 0.4 and 0.6, 60 s per
method, 5 runs, `--outer-iterations` 1000 and 30000. C2-C5 not run (L1: launchers for the reported settings are not
in the repo; hundreds of GPU-hours). C6 is theory.

## Setup
- **Hardware:** RunPod Community Cloud pod `mffl6rv2j1lf8n`, 1× NVIDIA H100 PCIe 80 GB, driver 595.112.07 (CUDA 13.2
  driver), host CPU Intel Xeon Platinum 8352Y @ 2.20 GHz, 128 logical CPUs (`logs/hardware_runpod_20261213T141448Z.txt`).
  The paper used "a single NVIDIA H100 GPU" with no variant stated (`Appendix_neurips.tex:3785-3787`).
- **Environment:** uv project `work/` (Python 3.12.3 on the pod, torch 2.7.1+cu126, torchvision 0.22.1+cu126, numpy
  2.2.6, pandas 3.1.2, matplotlib 3.11.2); `work/uv.lock` sha256 `cb20c2a612d9577abd6b99163902c1b3910d3c02431019e159189af1500d704e`.
  L1 found no pinned versions for the MNIST code, so these versions are ours.
- **Code:** https://github.com/msmasiha1997/Experiment_HG_MS_paper at `dd3e6bde7babc28b6122f7186aad180a019bca8d`, run
  unchanged (`code/data_hyper_cleaning/code/run_all_algorithms.py`). Entry point `work/run.sh` (sha256 `17387051…afc1f2`),
  totals by `work/summarize.py` (sha256 `a1c60786…7d`). Bundle sent to the pod: sha256
  `4a0eda10d1de9d44a6824ee4063bbc80e4053116e2a67eab26ee823375edbe1d`, checked on the pod (`OK`).
- **Data:** MNIST, downloaded with torchvision's md5-checked downloader with TLS verification on (`work/fetch_mnist.py`),
  checked by sha256 before every run (`work/data/MNIST_sha256.txt`). Training images
  `ba891046e6505d7aadcbbe25680a0738ad16aec93bde7f9b65e87a2fc25776db`, training labels
  `65a50cbbf4e906d70832878ad85ccda5333a97f0f4c3dd2ef09a8a9eef7101c5`. The code draws train/val/test (5,000 / 100 /
  10,000) from the training split only (L1).
- **Command** (rebuilt; no launcher for ρ = 0.4/0.6 exists): flags from
  `run_data_hyper_cleaning_rho0p8_time120_inv50_all_gpu_r5.sbatch`, with `--pollute-rate {0.4,0.6}
  --time-budget-seconds 60 --runs 5 --only-hg --hgms-lr-x-schedule cosine --hgms-lr-x-final 0.01
  --outer-iterations {1000,30000}` (`work/run.sh`). Seeds 2424-2428, shared by both methods, so runs are paired.
- **Runs:** 14:14:53-14:56:26 UTC 2026-12-13, one anchor at a time on the GPU. CPU dry run on the Mac
  (`logs/L2_smoke_cpu_20261212T204425Z.log`) and a 5 s CUDA smoke test on the pod (`logs/L2_smoke_cuda_20261213T141422Z.log`)
  passed first.

## Anchors
Test accuracy (%), mean ± 95% t half-width over 5 runs, value at the 60 s grid point (`summary_last_time_mean_ci.csv`,
the file the paper's table matches; see Notes). "Match" = |ours − paper| smaller than both half-widths.

| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| C1 | HG-baseline, ρ=0.4, 60 s (outer-it 1000) | 81.22 ± 1.45 | 82.47 ± 1.59 | `results/L2_rho0p4_oi1000/summary_last_time_mean_ci.csv` | yes (+1.25) |
| C1 | HG-baseline, ρ=0.4, 60 s (outer-it 30000) | 81.22 ± 1.45 | 82.27 ± 1.72 | `results/L2_rho0p4_oi30000/summary_last_time_mean_ci.csv` | yes (+1.05) |
| C1 | HG-MS, ρ=0.4, 60 s, outer-it 1000 | 86.98 ± 1.02 | 87.76 ± 1.94 | `results/L2_rho0p4_oi1000/summary_last_time_mean_ci.csv` | yes (+0.78) |
| C1 | HG-MS, ρ=0.4, 60 s, outer-it 30000 | 86.98 ± 1.02 | 86.45 ± 1.94 | `results/L2_rho0p4_oi30000/summary_last_time_mean_ci.csv` | yes (−0.53) |
| C1 | HG-baseline, ρ=0.6, 60 s (outer-it 1000) | 73.09 ± 4.86 | 73.46 ± 1.98 | `results/L2_rho0p6_oi1000/summary_last_time_mean_ci.csv` | yes (+0.37) |
| C1 | HG-baseline, ρ=0.6, 60 s (outer-it 30000) | 73.09 ± 4.86 | 73.85 ± 1.55 | `results/L2_rho0p6_oi30000/summary_last_time_mean_ci.csv` | yes (+0.76) |
| C1 | HG-MS, ρ=0.6, 60 s, outer-it 1000 | 80.08 ± 2.52 | 79.67 ± 3.38 | `results/L2_rho0p6_oi1000/summary_last_time_mean_ci.csv` | yes (−0.41) |
| C1 | HG-MS, ρ=0.6, 60 s, outer-it 30000 | 80.08 ± 2.52 | 80.51 ± 1.26 | `results/L2_rho0p6_oi30000/summary_last_time_mean_ci.csv` | yes (+0.43) |
| C1 | Gap HG-MS − HG-baseline, ρ=0.4 | 5.76 (from table means) | paired 5.28 ± 1.69 (oi 1000); 4.18 ± 0.72 (oi 30000) | `results/L2_summary.csv` | yes; same sign, CI excludes 0 |
| C1 | Gap HG-MS − HG-baseline, ρ=0.6 | 6.99 (from table means) | paired 6.21 ± 3.04 (oi 1000); 6.66 ± 2.66 (oi 30000) | `results/L2_summary.csv` | yes; same sign, CI excludes 0 |
| C1 (context) | Train acc. (clean labels), ρ=0.4: HG-baseline / HG-MS | 79.69 ± 1.78 / 89.00 ± 1.60 | 80.72 ± 1.07 / 89.62 ± 1.96 (oi 1000) | `results/L2_rho0p4_oi1000/summary_last_time_mean_ci.csv` | yes |
| C1 (context) | Train acc., ρ=0.6: HG-baseline / HG-MS | 70.19 ± 7.56 / 81.12 ± 2.71 | 71.09 ± 2.21 / 80.81 ± 3.67 (oi 1000) | `results/L2_rho0p6_oi1000/summary_last_time_mean_ci.csv` | yes |
| C1 (context) | Outer steps in 60 s, ρ=0.4: HG-MS / HG-baseline | 312 (310-313) / 1,191 (`tab:mnist-outer-updates`) | 46.6 (46-48) / 273.6 (267-280) (oi 1000) | `results/L2_rho0p4_oi1000/finals_mean_std.csv`, `history_all_runs.csv` | **no** (6.7× / 4.4× fewer) |
| C1 (context) | Outer steps in 60 s, ρ=0.6: HG-MS / HG-baseline | 311 (310-312) / 1,200 | 47.0 (46-48) / 266.8 (257-272) (oi 1000) | `results/L2_rho0p6_oi1000/finals_mean_std.csv` | **no** (6.6× / 4.5× fewer) |

Per-seed paired differences (HG-MS − HG-baseline, test accuracy at 60 s, seeds 2424-2428), from `results/L2_summary.csv`:
ρ=0.4: 4.72 4.73 3.59 6.76 6.61 (oi 1000), 4.82 3.81 4.20 3.43 4.66 (oi 30000).
ρ=0.6: 2.30 5.74 7.20 7.02 8.81 (oi 1000), 6.29 3.19 8.29 8.47 7.08 (oi 30000).
HG-MS wins on all 20 paired seeds.

**Verdict: reproduced.** All eight method × setting test accuracies are within both CIs of the paper's numbers, and the
HG-MS advantage is positive on every paired seed. Strength: strong for the sign of the gap. The point estimates of the
gap are 0.5-1.6 points smaller than the paper's at ρ=0.4. The ρ=0.6 per-seed spread is wide (2.3-8.8). Both are
within noise. Caveat: the reproduction holds the 60 s budget fixed, but it does not reproduce the step counts. See
Notes 1.

## Notes
1. **Step counts are 4-7× lower than the paper's (deviation, hardware).** Same 60 s budget, but HG-baseline completed
   ~270 outer steps (paper 1,191) and HG-MS ~47 (paper 312). HG-MS takes 1.28-1.30 s per outer step and HG-baseline
   0.22 s (`finals_mean_std.csv`, `sec_per_outer`). The ratio of baseline to HG-MS steps is 5.8 here vs 3.8 in the
   paper. Likely cause (*inferred*, not profiled): both methods are small-MLP workloads bound by kernel launches and
   CPU. They do per-step evaluation on 10,000 test points inside the timed loop, and HG-MS calls `.item()` per
   parameter per branch step (L1, `DHC/ITD_minima_selection.py:262`). So the host CPU (Xeon 8352Y, 2.2 GHz base,
   shared Community host) and the PCIe card count more than the GPU type. Accuracies still match. *Inferred*: the
   60 s accuracy of both methods is not very sensitive to the step count in this range. A step-matched run
   (L3) would test that directly. The pod's `verbose` per-step printing was left on, as in the authors' launcher.
2. **The table comes from the last-point summary, not the best-so-far file.** `summary_best_time_mean_ci.csv` gives
   HG-baseline 88.20 ± 0.76 and HG-MS 88.79 ± 0.85 at ρ=0.4, and 82.35 / 82.65 at ρ=0.6. These are best-so-far **test**
   accuracy, and they are far from the paper's 81.22 / 86.98 and 73.09 / 80.08. The last-point file matches. This
   settles L1's open `data_leakage` question for C1: the reported numbers are not selected on test. On the best-so-far
   metric the HG-MS advantage almost vanishes (+0.6 / +0.3). Recorded here, not tested.
3. **Cosine horizon (`--outer-iterations`) does not matter at 60 s.** With ~47 HG-MS steps, the cosine LR is ≈0.0995
   for horizon 1000 and ≈0.1000 for 30000 (*inferred* from L1's schedule formula). Both horizons reproduce the paper
   within noise. The paper's "cosine schedule to 0.01" is in effect a constant LR of 0.1 in these runs, as L1
   expected. HG-baseline does not use the horizon. Its two runs per ρ differ slightly (82.47 vs 82.27) only because
   wall-clock stopping cuts at different steps (*inferred*). Its best-so-far numbers are identical (88.200).
4. **Validation set is 100 points (code), not 500 (paper)**, as found in L1. We ran the code as is. The matching numbers
   suggest (*inferred*) that the paper's numbers also came from the 100-point code path.
5. **No `python -I`.** L1 suggested it. It removes the script's folder from `sys.path`, and the authors' script imports
   its sibling modules from there. The code was read in L1 before running. MNIST was fetched by our own script, so the
   authors' TLS-disabled download path was never taken (no "download" in any log).
6. **Pod operations.**
   - Auto-stop guard: started 14:12:01 UTC with 4,800 s, using the pod's built-in key (`logs/guard_runpod_20261213.log`).
     A read-only `runpodctl get pod` with that key returned `Unauthorized`. With the user's OK we went on, and the user
     watched the clock. The same key later removed the pod, so the guard would probably have worked. It never fired.
   - The first Mac-side sync loop failed: the macOS rsync 2.6.9 does not accept two remote sources in one call. It was
     replaced by one rsync per folder. Nothing was lost.
   - Pod removed with `runpodctl remove pod mffl6rv2j1lf8n` at 14:56:47 UTC, after the results were checked on the Mac.
     SSH then refused connections.
   - Cost: from first login (14:11:46) to removal is 45 min, which is $2.18 at $2.90/h. Time between pod start and
     first login is not known here. The final cost is to be confirmed in the RunPod console.
7. **No failed runs.** All four anchor logs end with `"errors": []` and the run exited 0.
   - `logs/L2_rho0p4_oi1000_20261213T141453Z.log`
   - `logs/L2_rho0p6_oi1000_20261213T142507Z.log`
   - `logs/L2_rho0p4_oi30000_20261213T143521Z.log`
   - `logs/L2_rho0p6_oi30000_20261213T144534Z.log`
