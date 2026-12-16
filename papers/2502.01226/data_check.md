# Data check: Adaptive Prior Selection in Gaussian Process Bandits with Thompson Sampling (2502.01226), round 2

Checked: `L3_rule.md` (sha256 d91e51dc…3245, the same file as `logs/L3_rule_data_r1.md`), the diff
`logs/rule_diff_data_r1.txt` (amendments A1–A6 were added, and nothing else changed), the author's answers
`logs/rule_response_data_r0.md`, my round-1 check `logs/data_check_r1.md`, the pinned code `code/` (`cea169f`), and the
L2 run files under `work/code_cea169f/experiment_output/`. `L2_reproduce.md` has not changed since round 1 (mtime
15:52, before round 1 at 18:54), so the round-1 L2 statement checks still stand. Outcomes: none loaded. The only new
scratch script, `work/data_check/a1a2_check.py`, reads `.out` lines and the first `.log` line (header fields) and no
regret values.

## C4
- quantities: present. D1.1 is resolved by A1, and every round-1 quantity is still present.
  - A1: `print("Done")` is at `DiscretePriorGPBandit.py:206` (checked). I applied A1's exact-line test to the L2 files
    (`a1a2_check.py`): 481 of 487 `.out` files contain a line that is exactly `Done`. The 6 without it are the runs
    cut off by the usage-limit stop that round 1 already identified. So the setup check can now be passed.
  - A2: the header is built at `DiscretePriorGPBandit.py:26-38`. `--lb`/`--ub`/`--sigma_y` are floats (:76-78),
    `--oracle` is a `store_true` bool (logged `True`/`False`), and seed/num_arms/horizon/true_prior_index are ints.
    The real headers read `SigmaY=0.25, LB=0.0, UB=20.0, … Oracle=False|True, TruePriorIndexArgument=-1`
    (`subspace-ol-16-4-3-5/hpgpts-1.log`, `ogpts-1.log`, line 1). I applied A2's comparisons to all 485 L2 headers
    (`a1a2_check.py`): 485 of 485 pass. No field fails because of its string format.
  - A4: the device is chosen only by `torch.cuda.is_available()` (`DiscretePriorGPBandit.py:136-139`), so a
    `.device` file from the same interpreter and environment records the path the run took. This agrees with the
    rule's CPU path, `CUDA_VISIBLE_DEVICES=` empty (Settings), under which `is_available()` is False.
  - A6: `plot/scaling.py:102` is the `aggregate_regret(df.filter(pl.col('time_step') == df['time_step'].max()), …)`
    line (checked).
- counts: unchanged from round 1. The amendments change no threshold, gate or unit count. N seeds,
  300 ≤ N ≤ 1000 in steps of 50, give 4 runs per seed. Every branch reachable: **yes**. Round 1 found branches 3–6
  reachable on permuted L2 values (`work/data_check/reach_out.txt`), except that 2a failed every run because of the
  "ends in `Done`" wording. With A1 that obstacle is gone: on the L2 files, every finished run passes the `Done`
  test and the A2 header test, so 2a can be passed as well as failed. Branch 2 (inconclusive) is still reachable, for
  example through a missing `.device` file (A4) or mixed paths.
- meaning: ok.
  - A5's kill test on the L3 wrapper (A3: GNU time `-v`, or no `time`): in a Debian container,
    `/usr/bin/time -v sh -c 'kill -9 $$'` exits **137** and writes `Command terminated by signal 9` to stderr, which
    goes to `.out`. Without `time`, bash gives 137 (checked locally). So under A3, "exit 137" in `.exit` identifies
    a kill. A `Killed` line does not appear in `.out` (bash prints that line to the wrapper's own stderr), but A5
    accepts either sign, so the exit code alone is enough. For the record: BSD `/usr/bin/time -l`, as in the macOS
    `run_one.sh`, exits **1** when the child gets SIGKILL (checked locally). Without A3 the kill test would not work;
    with A3 it does.
  - A5's renamed files end in `.log.try1`, so the authors' reader, which takes only names ending in `.log`
    (`plot/utils.py:120`), never picks them up. `.device` files are ignored in the same way.
  - A small gap in A5 is listed as advisory D2.1.

## L2 statements checked
`L2_reproduce.md` has not changed since round 1. All the round-1 results stand (`logs/data_check_r1.md`, "L2
statements checked"), and no L2 statement about the code is wrong. The checks below repeat them:
- "The code never uses MPS." (Setup): correct (`DiscretePriorGPBandit.py:136-139`).
- "`work/run_one.sh` runs one (algorithm, |P|, seed) with the subspace flags of `subspace.sh:36-45`": correct.
- "one algorithm per process instead of 8 per job": correct (`subspace.sh:49-112`).
- "the thread variables are set to 1": correct (`run_one.sh`, `export OMP_NUM_THREADS=1 …`).
- "All 472 analysed runs passed the checks (500 rows, `Done`, exit 0, flags, spec)": correct. The `Done` test there
  is the exact-line test that A1 now writes into the rule.
- "the paper's per-seed values (`README.md:53`)" are architecture-dependent (note 1): correct.

## Findings
- **D2.1** [advisory] C4, A5: A5 says to rename a run's files to `.try1` "before a retry", and that `.try1` files
  showing "anything other than a kill" make the seed failed. A rerun after a wave stops (for example the
  usage-limit stop and resume that L2 went through) is not a kill retry. Its first attempt has no `.exit` file, or a
  SIGTERM code such as 143. If the wrapper renames on every rerun, that seed would be dropped as failed. The same
  happens if a kill also takes down the wrapper before it writes `.exit`. The drop does not depend on the outcome,
  and it only lowers N_eff, so no verdict changes. Suggested wording: "a rerun of a run whose first attempt has no
  `.exit` file or an exit code from a wave stop (143) is a resume, not a retry: its partial files are moved to
  `.stop<k>` and do not count as the one retry; the resume and its cause are listed."
- **D2.2** [advisory] C4, A5: the "`Killed` line" alternative never appears in `.out` under A3. GNU time writes
  `Command terminated by signal 9`, and bash's `Killed` message goes to the wrapper's stderr. In practice exit 137
  is the only sign. The wording can stay as it is, since either sign is accepted; it could add
  "`Command terminated by signal 9`" as an equivalent.

## Rulings
- None.

Data check: OK

Data check round: 2
Checked rule sha256: d91e51dc4aad12a78f4de62b10aefa6facb93201433b6cc0466e042e19c33245

Data check round: 2
Checked rule sha256: d91e51dc4aad12a78f4de62b10aefa6facb93201433b6cc0466e042e19c33245
