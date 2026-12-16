# L2 reproduce: Adaptive Prior Selection in Gaussian Process Bandits with Thompson Sampling (2502.01226)

**PARTIAL: the run was stopped early at a Claude usage limit, 2026-12-15T20:52Z.** 59 complete seeds of the planned
190 are analysed. Resume with `bash work/run.sh full 190 6` (finished runs are skipped), then rerun
`work/analyze_l2.py` and finish this file.

## Setup
- Hardware: Apple M1 Pro (6 performance + 2 efficiency cores), 16 GB, macOS 14.6.1, CPU only. The code never uses MPS.
  Other apps kept the load average at 9–16 throughout (`logs/hardware_local_20261215T195108Z.txt`).
- Environment: the authors' locked uv project in `work/code_cea169f/` (`uv sync --frozen`, `logs/uv_sync_*.log`;
  its `uv.lock` sha256 dfa7a0d6…ade50 is identical to `code/uv.lock`). Versions: Python 3.11.18, torch 2.12.0,
  gpytorch 1.15.2, botorch 0.18.1, linear-operator 0.6.1, numpy 2.4.6, polars 1.41.2.
- Code: pinned `cea169f` (`git archive` into `work/code_cea169f/`, unchanged). No paper-era commit exists (L1).
- Data: none; the setup is synthetic.
- Wrappers: `work/run_one.sh` runs one (algorithm, |P|, seed) with the subspace flags of `subspace.sh:36-45`.
  `work/run.sh quick|full` drives the runs. `work/analyze_l2.py` parses the logs and checks its result against
  the authors' `plot/utils.py` aggregation.

## Anchors (C4, Table 5; seeds 1–59, newly computed, `results/l2_partial_20261215T205204Z/summary.json`)
| Claim | Setting | Paper | Ours (mean ± s.e., n=59) | Source file | Match? |
|---|---|---|---|---|---|
| C4 | HP-GP-TS, \|P\|=5 | 88.3 ± 0.9 | 87.91 ± 2.33 | summary.json | yes (z=−0.15) |
| C4 | HP-GP-TS, \|P\|=8 | 88.8 ± 0.9 | 93.65 ± 4.26 | summary.json | yes (z=+1.11) |
| C4 | HP-GP-TS, \|P\|=12 | 89.5 ± 0.9 | 91.96 ± 2.51 | summary.json | yes (z=+0.92) |
| C4 | HP-GP-TS, \|P\|=16 | 90.8 ± 0.9 | 92.40 ± 2.82 | summary.json | yes (z=+0.54) |
| C4 | Oracle GP-TS, \|P\|=5 | 86.0 ± 1.0 | 85.45 ± 2.81 | summary.json | yes (z=−0.19) |
| C4 | Oracle GP-TS, \|P\|=8 | 84.1 ± 0.9 | 85.01 ± 3.29 | summary.json | yes (z=+0.27) |
| C4 | Oracle GP-TS, \|P\|=12 | 84.6 ± 1.0 | 88.05 ± 3.08 | summary.json | yes (z=+1.07) |
| C4 | Oracle GP-TS, \|P\|=16 | 84.8 ± 1.0 | 83.84 ± 2.14 | summary.json | yes (z=−0.41) |

"Match" means within 2 combined s.e. At 59 seeds this is a **weak** match: our s.e.s are 2–4 points, so these
numbers cannot resolve Table 5's 2.5-point rise. Per-run quantities are in `per_run.csv` and `per_seed.csv` in the
same folder. Reported, not judged: HP-GP-TS's |P|=5 prior-selection accuracy is 0.964 (App. F says "around 96%").
The paired HP 16−5 difference is +4.49 ± 3.60. The within-seed correlation of HP at |P|=5 and |P|=16 is 0.03, which
is near zero, so pairing across |P| does not narrow the L3 interval. The per-seed SD is about 18–33. All 472
analysed runs passed the checks (500 rows, `Done`, exit 0, flags, spec), every HP/Oracle pair has the same
`TruePriorIndex`, and the smallest per-step regret is 0.0. Our parser agrees with the authors' aggregation to
within 1e-13.

## Notes
- Brief's line for C4. Can show: whether the authors' code gives HP-GP-TS means near Table 5's 88.3–90.8 and the
  Oracle near 86–85, the per-seed paired gap and its SD, and the |P|=5 accuracy. Cannot show: the 2.5-point rise
  from |P|=5 to 16, the PE methods' √|P| growth or MAP GP-TS (not run), the paper's per-seed values
  (`README.md:53`), or anything beyond |P|=16.
- Quick (`logs/l2_quick_20261215T194*.log`): HP-GP-TS at |P|=16, seed 1, run alone, took 101 s, so
  c = 12.6 ms; peak RSS was 675 MB, so 6 workers. Step rule: S = 200. Under the Mac's real load a seed cost 371
  worker-seconds, so the rule re-applied with the measured rate gave S = 190 (`status.md`).
- Wave log: `logs/l2_full_20261215T195020Z.log`. The wave was killed at 20:52Z for the usage limit, which ended the
  runs in progress; finished runs are kept. Analysis log: `logs/l2_analyze_20261215T205204Z.log`.
- Deviations: 2 of the 8 algorithms; seeds 1–59 instead of 500; output path per L1 fix 1; one algorithm per
  process instead of 8 per job; the thread variables are set to 1.
