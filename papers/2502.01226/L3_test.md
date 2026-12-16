# L3 test: Adaptive Prior Selection in Gaussian Process Bandits with Thompson Sampling (2502.01226)

## Continued from earlier work
- **Earlier L3 level file:** none. There is no `logs/L3_test_prev_*.md`; this is the first L3 test run. The only earlier
  level runs are L0–L2 (`logs/levels.log`). L2 stopped early at a Claude usage limit, with 59 of 190 seeds
  (`L2_reproduce.md`, `results/l2_partial_20261215T205204Z/`).
- **Rule:** `L3_rule.md` was kept as written (sha256 d91e51dc…3245, approved 2026-12-15T23:56:28Z, auto-reviewed;
  `approvals/2502.01226.txt`). It was drafted before L2 and amended (A1–A6) after the data check, before any L3 run.
- **Reused results:** none. The only earlier result folder, `results/l2_partial_20261215T205204Z/` (L2, Mac arm64,
  `where: this machine`), does not match this test. It has other seeds (1–59), another device and CPU architecture,
  and another `compute` setting in practice. The rule says it is **not pooled** into Δ. Its per-|P| means and OLS
  slope are only *reported* below, as the rule asks ("Reported but not judged"). They are marked "L2" in the tables
  and are kept apart from the numbers computed here. I read its `meta.json` and timings only for planning (c ≈ 12.6 ms
  on the M1, peak RSS ≈ 0.7 GB).
- **Earlier verdicts:** none for C4. L2 made no L3 verdict, as unattended rule 9 requires.

## C4: HP-GP-TS regret does not increase with |P|
- **Rule:** as in `L3_rule.md` C4 (approved 2026-12-15T23:56:28Z, sha256
  d91e51dc4aad12a78f4de62b10aefa6facb93201433b6cc0466e042e19c33245). Its rule, word for word:

  > - **Rule:** conditions are checked in this order; the first that applies decides. Ties: a seed with d_s = 0 exactly
  >   adds 0 to Δ and counts for neither side in the sign counts (reported only).
  >   1. **Quick mode** (`run_l3.sh quick`): VERDICT.txt says "QUICK: no verdict" and lists the checks below that it could
  >      run. Nothing else is decided.
  >   2. **Inconclusive (setup or reference):** any of
  >      a. any analysed run fails the setup check, or runs from both the CPU and the CUDA path are in the analysed set;
  >      b. any analysed run has a per-step regret < −1e-6 (reference f_opt broken);
  >      c. the parser's mean total regret for any analysed (algorithm, |P|) cell differs from the authors'
  >         `plot/utils.py` aggregation on the same logs by more than 1e-6;
  >      d. N_eff < 300;
  >      e. failed seeds are more than 1% of the analysed set (with N = 1000, more than 10 seeds), since missing runs
  >         could be selective.
  >   3. **Inconclusive (interval methods disagree):** the t interval and the bootstrap interval for Δ would lead to
  >      different branches among 4, 5 and 6 below.
  >   4. **Does not hold:** the lower end of the 95% t interval for Δ is > 0 (HP-GP-TS's mean total regret at |P| = 16
  >      is above its mean at |P| = 5, clearly beyond seed noise). If the upper end is also < m, the verdict adds "the
  >      increase is smaller than Table 5's own rise (margin m)" with its size.
  >   5. **Holds:** the upper end of the 95% t interval for Δ is < m (= r × mean R_HP(5) over the analysed seeds,
  >      r = 2.5/88.3 from Table 5, `main.tex:1469`). This includes decreases.
  >   6. **Inconclusive (too few seeds for this effect):** otherwise (the interval contains 0 and reaches m or beyond).
  >
  >   *Strength (checklist 8, brief's step rule).* A "holds" or "does not hold" verdict is **strong** only if N_eff ≥ 500
  >   and the deciding bound clears its threshold by at least one s.e. of Δ (branch 4: lower end > s.e.; branch 5: upper
  >   end < m − s.e.). Otherwise it is **weak**, and N_eff < 500 is always weak.
  >
  >   *Verdict line.* The first line of VERDICT.txt is
  >   `C4: <holds|does not hold|inconclusive> (<strong|weak|—>; pinned code, no paper-era commit available; subspace |P|=5 vs 16 only; lengthscale family and |P|=8,12 not tested by L3)`,
  >   followed by Δ̂, its s.e., both 95% intervals, m, N_eff and the branch number that decided.

- **Amendments:** all six are dated 2026-12-15 and were written before any L3 run. Word for word from `L3_rule.md`:

  > - **A1 (2026-12-15, answers D1.1).** In C4 "Setup check", the words "its stdout must end in `Done`" are replaced by:
  >   "its saved stdout/stderr file (`<alg>-<s>.out`) contains a line that is exactly `Done` (printed at
  >   `DiscretePriorGPBandit.py:206`); the wrapper's `time` resource report may follow it". Reason: `work/run_one.sh`
  >   sends `/usr/bin/time`'s report into the same file, so `Done` is never the last line (e.g.
  >   `subspace-ol-16-4-3-5/hpgpts-1.out`: `Done` on line 6 of 24). `per_run.csv`'s `Done` column is this exact-line test.
  >   Nothing else in the setup check changes.
  > - **A2 (2026-12-15, answers D1.2).** In C4 "Setup check", "LB = 0, UB = 20" means the logged values `LB=0.0, UB=20.0`
  >   (`DiscretePriorGPBandit.py:32-33`, float arguments at :77-78), compared as numbers: LB = 0 and UB = 20. The same
  >   numeric comparison applies to SigmaY (logged `0.25`); Seed, NumArms, Horizon and TruePriorIndexArgument are
  >   compared as integers, Oracle as the string `True`/`False`.
  > - **A3 (2026-12-15, answers D1.3).** In C4 "Test", "through `work/run_one.sh`" is replaced by "through
  >   `work/run_one_linux.sh`, a copy of `work/run_one.sh` for the Lor x86 Linux node". It may differ from
  >   `run_one.sh` only in: (i) the Python interpreter path (the node's uv environment in `work/`, recorded in the run
  >   log); (ii) the resource report, which uses GNU time `-v` if `/usr/bin/time` is present and is omitted otherwise
  >   (wall time stays in the `.exit` file); (iii) the device record of A4 and the retry handling of A5. It keeps the
  >   same flags, the same `.log`, `.out` and `.exit` files, and saves stdout and stderr to `.out`, so the A1 test
  >   applies unchanged. Its header lists these differences.
  > - **A4 (2026-12-15, answers D1.4).** `per_run.csv`'s "device path" comes from a file `<alg>-<s>.device` that the
  >   wrapper writes immediately before each run, in the same environment: the value of `CUDA_VISIBLE_DEVICES` (or
  >   `unset`) and the output of `python -c "import torch; print(torch.cuda.is_available())"` with the run's
  >   interpreter. Device path = CUDA if that prints `True`, CPU if `False` (the code picks the device only from
  >   `torch.cuda.is_available()`, `DiscretePriorGPBandit.py:136-139`). A run with no `.device` file, or one whose
  >   file cannot be read as above, fails the setup check (check 2a). Check 2a's "both CPU and CUDA in the analysed
  >   set" is read from this column.
  > - **A5 (2026-12-15, answers D1.6).** Before a retry, the wrapper renames the first attempt's `.out`, `.exit`,
  >   `.log` and `.device` files to `<name>.try1` (e.g. `hpgpts-1001.exit.try1`); they are never overwritten. In
  >   "Analysed seed set", "killed without a traceback (exit 137 or `Killed`) on both the original run and its one
  >   retry" is read as: the `.try1` files show exit 137 or a `Killed` line with no `Traceback (most recent call last)`
  >   line, and the retry's files show the same. A run is `retried` in `per_run.csv` iff `.try1` files exist for it. A
  >   run that has `.try1` files showing anything other than a kill (e.g. a traceback) counts as failed on the first
  >   attempt, as the rule already says (tracebacks are not retried), whatever the retry shows.
  > - **A6 (2026-12-15, answers D1.5).** In C4 "Per-run quantity", the cite `plot/scaling.py:101` is corrected to
  >   `plot/scaling.py:102` (the `df.filter(pl.col('time_step') == df['time_step'].max())` line). No other change.

  No amendment was made during this run.

- **Results:** all numbers below were computed in this run. None are reused. Source:
  `results/20261216T003742Z_full/` (`VERDICT.txt`, `summary.json`, `per_run.csv`, `per_seed.csv`). That is 300 seeds
  (1001–1300) × HP-GP-TS and Oracle GP-TS × |P| ∈ {5, 16}, 1,200 runs, all on the CUDA path of one Lor 8x H100 node.
  The L2 rows come from another run and are marked.

  | Setting | Paper (Table 5, `main.tex:1469,1472`) | Ours | Source file |
  |---|---|---|---|
  | Δ = mean_s [R_HP(16,s) − R_HP(5,s)], paired (**judged**) | +2.5 (90.8 − 88.3, unpaired) | **+1.360 ± 1.893** (s.e.) | `results/20261216T003742Z_full/VERDICT.txt` |
  | 95% t interval for Δ (**judged**) | — | **[−2.366, +5.086]** | same |
  | 95% bootstrap interval for Δ (10,000 resamples, seed 0) | — | [−2.373, +5.020] | same |
  | Margin m = r × mean R_HP(5), r = 2.5/88.3 = 0.0283 | 2.5 | 2.523 (mean R_HP(5) = 89.103) | same |
  | N_eff (complete seeds in the analysed set 1001–1300); failed seeds | 500 seeds ("500 seeds on each setup", Sec. 5) | 300; 0 failed | same |
  | Checks 2a–2e (setup, f_opt, authors' aggregation, N_eff, failures) | — | all pass: 1,200/1,200 runs pass the setup check; one path (CUDA); min per-step regret 0.0; parser vs `plot/utils.py` \|diff\| ≤ 2.8e-14 | `VERDICT.txt`, `summary.json` |
  | HP-GP-TS, \|P\| = 5 | 88.3 ± 0.9 | 89.103 ± 1.316 | `summary.json` (`cells`) |
  | HP-GP-TS, \|P\| = 16 | 90.8 ± 0.9 | 90.463 ± 1.467 | same |
  | Oracle GP-TS, \|P\| = 5 | 86.0 ± 1.0 | 83.296 ± 1.124 | same |
  | Oracle GP-TS, \|P\| = 16 | 84.8 ± 1.0 | 80.616 ± 1.137 | same |
  | Welch (unpaired) 95% interval for Δ; within-seed corr(R_HP5, R_HP16) | — | [−2.511, +5.231]; 0.078 | `VERDICT.txt` |
  | Sign counts of d_s (\|P\| = 16 higher / lower / equal) | — | 158 / 142 / 0 | same |
  | Smallest margin at which branch 5 would apply (t upper end / mean R_HP(5)) | — | 5.71% (r = 2.83%; the draft's 5% would also not suffice) | same |
  | Oracle paired change ΔO = R_OR(16) − R_OR(5) ("constant" oracle premise, `main.tex:615`) | −1.2 (84.8 − 86.0) | −2.680 ± 1.415, 95% [−5.464, +0.104]: not clearly non-zero | same |
  | Paired gap HP − Oracle at \|P\| = 5 | 2.3 | +5.807 ± 1.318 | same |
  | Paired gap HP − Oracle at \|P\| = 16 | 6.0 | +9.847 ± 1.543 | same |
  | Change of the gap, 16 − 5 (Sec. 5 "consistently close to the constant regret of the oracle", `main.tex:617`; not judged) | +3.7 | +4.040 ± 1.866, 95% [+0.368, +7.711] | same |
  | HP-GP-TS prior-selection accuracy, \|P\| = 5 / 16 | "around 96%" at \|P\| = 5 (App. F) | 0.958 / 0.964 | same |
  | *L2 (reported, not pooled; Mac arm64, seeds 1–59):* HP-GP-TS at \|P\| = 5 / 8 / 12 / 16 | 88.3 / 88.8 / 89.5 / 90.8 | 87.91 / 93.65 / 91.96 / 92.40 (s.e. 2.3–4.3) | `results/l2_partial_20261215T205204Z/summary.json` |
  | *L2 (reported, not pooled):* OLS slope of HP-GP-TS R on \|P\|, seed-clustered s.e. | — | +0.291 ± 0.313 per prior | same |

  Pairing and identity checks, reported and not judged:
  - At every analysed seed and |P|, the HP-GP-TS and Oracle GP-TS logs have the same `TruePriorIndex` (pairing
    failures: none).
  - In quick mode, seed 1001 on the CUDA path gave identical sha256 of `query_points` and `f` for HP-GP-TS and
    Oracle GP-TS at both |P| (`results/20261216T002509Z_quick/quick/hashes.txt`). The same holds on the CPU path. The
    gap label is therefore "arm/f identity checked on seed 1001 only, *inferred* for other seeds".
  - p* is spread over all priors on the CUDA path: |P| = 5 counts 61/68/57/63/51, and every one of the 16 priors
    occurs at |P| = 16 (12–25 seeds each) (`per_seed.csv`).

- **Verdict: inconclusive**, by branch 6 ("too few seeds for this effect"). Checks 2a–2e all pass, and the t and
  bootstrap intervals both land in branch 6, so branch 3 does not apply. The 95% t interval for Δ, [−2.37, +5.09],
  contains 0, so branch 4 ("does not hold") does not apply. Its upper end, +5.09, is above m = 2.52, so branch 5
  ("holds") does not apply either. Strength: none ("—"). The rule gives no strength to an inconclusive result, and
  N_eff = 300 is the brief's floor, where the rule's Counts already said "a true rise of the paper's +2.5 would most
  likely land in 'inconclusive'".
  - The point estimate, +1.36, is about half of Table 5's +2.5 and 0.7 s.e. from zero. These 300 seeds are
    consistent with no increase and also with an increase of up to about 5 points, which is 5.7% of R_HP(5) and twice
    the paper's own rise.
  - Seed noise dominates: sd(d_s) ≈ 32.8 (s.e. 1.893 × √300), and the within-seed correlation is 0.08. Pairing
    across |P| therefore gains almost nothing, as L2 had already shown (0.03).
  - The verdict is about the pinned code (`cea169f`; no paper-era commit exists), on the CUDA path of one H100 node.
    It covers the subspace family at |P| = 5 vs 16 only. The lengthscale family (Table 4) and |P| = 8, 12 were not
    tested by L3.
- **Kind of problem:** `weak_statistics`. Table 5's monotone rise of +2.5 is about 2 unpaired s.e. at the paper's 500
  seeds. Here, 300 new seeds give Δ̂ = +1.4 with a 95% interval from −2.4 to +5.1. So the data neither show the
  increase that "does not increase" would deny, nor rule out a rise as large as the paper's own. The paper's claim
  reads a rise it cannot resolve as "no increase", and this test cannot resolve it either.
- **Where the claim holds:** the claim was not shown to hold in any setting. In the one setting tested (subspace,
  |P| = 5 vs 16, T = 500, 300 seeds, CUDA path), the data do not contradict it: no statistically clear increase. They
  are equally consistent with an increase of up to about 5 points. Reported only, not judged: Oracle GP-TS fell by
  −2.7 (95% [−5.5, +0.1]), and the paired HP − Oracle gap grew from +5.8 to +9.8, a change of +4.0, 95%
  [+0.4, +7.7]. The gap to the oracle does widen with |P| in this run.
- **Rerun:** `bash papers/2502.01226/work/run_l3.sh quick`. It needs a running Lor instance:
  `INSTANCE=<gpu-instance-id> bash papers/2502.01226/work/run_l3.sh quick`, then `… run_l3.sh full`, which applies
  the step rule to the newest quick `smoke.json`, or `… run_l3.sh full 300 32 cuda` to repeat this exact wave. To
  re-apply the rule to the copied-back files without any compute:
  `bash papers/2502.01226/work/run_l3.sh analyze full papers/2502.01226/results/20261216T003742Z_full`.
  (`work/run.sh` is L2's entry point. The rule's "Run" line names `work/run_l3.sh`.)

## Notes

### Brief limits (copied from `brief.md`, C4 L3 line)
- can show: "at N = 1000, whether HP-GP-TS's regret at |P|=16 exceeds that at |P|=5 by about the paper's 2.5 points
  (difference s.e. ≈ 20·√(2/1000) ≈ 0.9, so the paper's own rise would sit near 2.8 s.e.); whether the paired gap to
  the oracle grows (its s.e. is likely much smaller than 0.9, sized by L2's paired SD); both on the paper's own setup
  and code."
- cannot show: "a rise smaller than about 2 s.e. (≈ 1.8 points at N = 1000, ≈ 2.5 at N = 500); anything beyond
  |P|=16, or for the lengthscale family, or at T = 1500; the paper's GPU per-seed values; whether the 0.9 s.e.s in
  Table 5 came from exactly 500 seeds (*inferred* from "500 seeds on each setup")."
- This run reached N = 300, not 1000, so the measured s.e. of Δ is 1.89, not ≈ 0.9. At this N, even a rise twice the
  paper's could not be separated from zero. The brief says "A run with N < 500 is reported as weak (difference
  s.e. ≥ 1.3)".

### Why N = 300 (the brief's step rule, `results/20261216T003742Z_full/step_rule.txt`)
- The instance was requested at 00:05:57Z with `--hours 1.5`, so it expired at 01:35:56Z. It sat in Lor's queue
  (ACCEPTED, then PENDING) until **00:25:03Z**, 19 minutes of its lifetime with no node and no work
  (`status.md`; Mac clock). The setup and smoke then took until 00:37Z.
- Step rule at 00:37:42Z: W = 0.720 h, CUDA path, c_node = 18.72 ms (32 full runs, 4 per GPU, in 149.8 s, divided by
  8,000 model-steps), K = 32, t_seed = 215 s. N = min(1000, ⌊0.9 × 32 × 2593 / 215⌋) = 347, which rounds down to
  **300**, the brief's floor.
- The brief allows no longer instance and no second instance for this purpose, so N was not raised. The wave finished
  all 300 seeds at 01:10:52Z, 10 minutes before the expiry − 15 min cut-off, so no seed was cut off.

### Smoke and the path choice (`results/20261216T002509Z_quick/`, brief "L3 smoke")
- Node: Intel Xeon Platinum 8481C. `nproc` 208, cgroup `cpu.max` 19200000/100000 = **192 CPUs**, `memory.max`
  549755813888 = **512 GiB**, so the human's `lor_pod.json` request took effect. GPUs: 8x NVIDIA H100 80GB HBM3,
  driver 580.196.07, CUDA 13.0. Packages: Python 3.11.18, torch 2.12.0+cu130, gpytorch 1.15.2, botorch 0.18.1,
  linear-operator 0.6.1, numpy 2.4.6, polars 1.41.2. The `uv.lock` sha256 dfa7a0d6…ade50 is the same lock as L2's.
  `uv sync --frozen` succeeded with `jax[cuda13]`, so the brief's fallback was not needed.
  Sources: `logs/hardware_lor_20261216T002643Z.txt`, `results/20261216T002509Z_quick/setup/`.
- (a) HP-GP-TS at |P| = 16, seed 1001, full T, alone, CPU path: 105 s, so c_node = 13.12 ms. Peak RSS was 1.22 GB
  (GNU time). This is the single-job memory measurement taken before any parallel run (unattended rule 6).
- (b) HP-GP-TS at |P| = 16, T = 100, run as K copies at once on the CPU path:

  | K | Wall | Runs per minute | Load factor |
  |---|---|---|---|
  | 1 | 13.9 s | — | — |
  | 32 | 32.2 s | 59.6 | 2.33 |
  | 64 | 49.4 s | 77.7 | 3.56 |
  | 128 | 89.1 s | 86.2 | 6.43 |

  The best CPU setting is K = 128. Its estimated rate is 0.187 full |P| = 16 runs/s.
- (c) CUDA path, 32 full runs (4 per GPU): all 32 finished in 149.8 s, which is 0.214 runs/s.
- The CUDA rate is higher than the CPU rate at its best K, so by the brief the whole wave ran on the CUDA path with
  K = 32. Every analysed run's `.device` file reads `cuda_available=True` (check 2a). Memory: the wave's highest peak
  RSS was 1.71 GB per run, so 32 × 1.71 GB is about 11% of 512 GiB. `oom_kill` stayed 0 throughout
  (`results/20261216T003742Z_full/full/monitor.log`).
- Quick-mode checks (`results/20261216T002509Z_quick/VERDICT.txt`, "QUICK: no verdict"):
  - setup check passed on run (a);
  - min per-step regret 0.0;
  - parser vs `plot/utils.py` |diff| 5.3e-13;
  - the arm/f hashes matched HP vs Oracle at |P| = 5 and 16 on both paths;
  - all 32 CUDA copies of seed 1001 gave the same total regret (106.041339), so the CUDA path was deterministic for
    that seed.
- Run (a) on the CPU path gave 81.153 for the same seed. Per-seed values depend on the device, as the brief expected
  (`README.md:53`).
- The quick mode ran on the Lor node in about 12 minutes, not on a laptop, because the rule's quick checks must run on
  the wave's device path.

### What was built (`work/`, the authors' code unedited)
- **`run_one_linux.sh`** (A3): the L2 wrapper with the node's interpreter, GNU `time -v`, the `.device` file (A4) and
  one retry after exit 137, with `.try1` renames (A5).
  - A resume after a wave stop moves the partial files to `.stopN`. This is D2.1's suggested reading. It was never
    triggered: no run was retried or resumed.
  - A `HORIZON` variable is used only by the smoke's T = 100 copies (b). Every analysed run has Horizon = 500,
    which the setup check verifies.
- **`hash_blackbox.py`:** runs the unchanged `DiscretePriorGPBandit.main()` with `GPBlackbox` subclassed to print the
  sha256 of `query_points` and `f`.
- **`run_l3.sh`:** the entry point, with the `quick`, `full`, `finish` and `analyze` modes on the Mac and the node
  functions.
- **`smoke_pick.py`, `step_rule.py`:** the brief's smoke arithmetic and step rule.
- **`analyze_l3.py`:** the rule, check by check.
- **`make_meta_l3.py`:** writes `meta.json`.
- Each run's command, flags and output paths are in `per_run.csv` and the `.log`/`.out`/`.exit`/`.device` files under
  `results/20261216T003742Z_full/node_files/experiment_output_l3/`.
- The bundle sha256 was checked on the node: `logs/l3_bundle_sha_remote_*.txt`. The two bundles differ only because
  `cp` gives new file times.
- Dry test on the Mac before any paid compute: T = 20, 3 seeds, plus a forced double kill
  (`logs/l3_dryrun_mac_20261216T000409Z.log`; the scratch folder was deleted afterwards).

### Incidents, in the open (none touches a run or a measured number)
- **Quick analysis bug.** The first `analyze quick` crashed because the authors' aggregation returns no s.e. for a
  single log (`logs/l3_analyze_quick_20261216T003650Z.log`). I fixed `analyze_l3.py` and reran it on the same files
  (`logs/l3_analyze_quick_20261216T003749Z.log`).
- **No `xz` in the image.** The interim copy-backs packed nothing (`tar cJf` failed). The pack step was switched to
  gzip, both on the node and in `work/run_l3.sh`, at about 01:00Z. A second bug was fixed at the same time:
  `node-pack` dropped its `all` argument. Only the packing code changed. The node's wave process kept running from
  its already-open script.
- **Final copy-back.** The Mac's polling loop was asleep (10-minute interval) when the wave ended, and its script had
  been edited in place, so I stopped that Mac process. I ran the same final steps with the new
  `run_l3.sh finish …` (`logs/l3_runsh_finish_20261216T011107Z.log`). That run packed **all** 4,800 wave files
  (74 MB, 7 chunks), checked the sha256, and unpacked them. The rule ran on those files only.
- **`meta.json`.** In `results/20261216T003742Z_full/meta.json`, the `seeds` field first held the wrong line of
  `step_rule.txt`. I corrected it by hand, and its `note` field says so.

### Compute and cost
- One Lor instance, `43f3e637-0eb5-4f4d-8d42-ffa6ed2acea1` (`apsgp-l3`): preemptible, asia-south-1, 8x H100, image
  `ghcr.io/skhabiri/paper-audit@sha256:92ff2dea…1e04` (v1.0), `--pod-config papers/2502.01226/lor_pod.json`.
- It was started through `compute/lor-guard.sh` (worst case $24.00, committed $0, cap $30; batch committed $0 of $30)
  (`logs/lor_create_*.log`). There was no preemption.
- Timeline (Mac clock): running 00:25:03Z; wave 00:38:43Z–01:10:52Z (node clock); copy-back done 01:12:18Z; stop
  requested at about 01:13Z; state `COMPUTE_RUN_STATE_CANCELLED`.
- **Cost: $12.94** (`lor compute instance get`, final). Lor usage for the day: 0.806 node-hours, 6.45 GPU-hours,
  $12.90 at the time of reading (`logs/lor_usage_*.txt`). `compute/lor-guard.sh … spend` gave $12.90.
- Agent spend: Claude plan only, no API billing (brief: agent cap $0).

### Logs
- `logs/l3_runsh_quick_20261216T002509Z.log`, `logs/l3_runsh_full_20261216T003742Z.log`,
  `logs/l3_runsh_finish_20261216T011107Z.log`.
- `logs/l3_wave_20261216T003742Z.log`: one line per run, 1,200 lines, all exit 0.
- `logs/l3_analyze_full_20261216T011218Z.log`.
- `results/20261216T003742Z_full/full/monitor.log`.

### Effect on earlier levels
- This run does not change any L2 conclusion. L2's anchors are consistent with these numbers: HP-GP-TS at |P| = 5 and
  16 is within about 1 s.e. of Table 5 here as well.
- The Oracle GP-TS means here (83.3 and 80.6) are 1.8 and 2.8 combined s.e. below Table 5's 86.0 and 84.8. This is
  on another device path and with other seeds, and it is reported, not judged.
