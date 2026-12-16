# L3 rule: Adaptive Prior Selection in Gaussian Process Bandits with Thompson Sampling (2502.01226)
Drafted 2026-12-15 (UTC) by the agent. Approve with ./audit.sh 2502.01226 --approve rule. Changes after approval are dated
amendments at the end of this file and need a new approval before the run they affect.
Drafted before L2
Revisions:
- 2026-12-15, after review round 1: R1.1 the "holds" margin m is now the paper's own rise from |P| = 5 to 16
  (2.5/88.3 ≈ 2.83% of mean R_HP(5), `main.tex:1469`) instead of 5%; branches 4 and 5, the strength rule and the
  Counts arithmetic follow. R1.2 failed-seed definition made exact. R1.3 `Done` and Python errors are read from each
  run's saved stdout/stderr. R1.4 arm/f identity across HP-GP-TS and Oracle GP-TS is checked by hash in quick mode
  and marked *inferred* for the other seeds. R1.5 line cites fixed (`HyperPrior.py:127`, `PriorEliminationGP.py:220`).

The brief selects one claim for L3 (C4). C1, C2, C3 and C5 are not selected for L3 in the brief and get no rule.

## C4: HP-GP-TS regret does not increase with |P|
- **Claim (quote):** "Additionally, we find that the regret of HP-GP-TS does not increase with $|P|$ in our scaling
  experiments." (Sec. 1, `paper/src/main.tex:325`) and "the regret of HP-GP-TS does not empirically increase with $|P|$"
  (Sec. 1, contribution list, `main.tex:334`). Supporting numbers: Table 5 (`tab:subspaces`, `main.tex:1469`), HP-GP-TS
  "88.3 $\pm$ 0.9 & 88.8 $\pm$ 0.9 & 89.5 $\pm$ 0.9 & 90.8 $\pm$ 0.9" for |P| = 5, 8, 12, 16; Oracle GP-TS
  "86.0 $\pm$ 1.0 & 84.1 $\pm$ 0.9 & 84.6 $\pm$ 1.0 & 84.8 $\pm$ 1.0" (`main.tex:1472`).
- **What the claim bounds:** the mean total regret of HP-GP-TS (sum of the per-step regret over T = 500) as |P| grows,
  in the paper's scaling experiments. The words commit to a direction: the mean at a larger |P| is not above the mean
  at a smaller |P|. They give no tolerance. The words do not bound the regret's level, its gap to the oracle, or any
  other algorithm. This test covers one of the two scaling families (subspace) and only its two ends, |P| = 5 and
  |P| = 16 (the brief's scope). The lengthscale family (Table 4, |P| = 8…128) is **not tested** within the brief, and
  an increase at |P| = 8 or 12 that is gone by 16 cannot be seen by this test; the verdict says both.
  - *Strict and loose readings (checklist 9).* "Does not hold" uses the literal reading: any increase that is
    statistically clear, however small, contradicts "does not increase". "Holds" cannot be shown for an exact zero,
    so it uses an equivalence margin equal to **the paper's own rise in Table 5**, as a share:
    **m = r × mean R_HP(5)**, with r = (90.8 − 88.3)/88.3 ≈ 0.0283 (`main.tex:1469`) and mean R_HP(5) the measured mean
    HP-GP-TS total regret at |P| = 5 over the analysed seeds (m ≈ 2.5 points if that mean is near 88.3). "Holds" then
    requires the data to rule out a rise as large as the one Table 5 shows, which is the rise this test exists to
    check. The margin is the auditor's choice, not the paper's; it is still looser than the literal words. For scale,
    the paper's own contrast, the elimination methods' "approximately as $\sqrt{|P|}$" growth (`main.tex:617`), is
    √(16/5) − 1 ≈ 79% over the same range. The verdict reports the smallest margin at which "holds" would have applied
    (as a share of mean R_HP(5)), so a reader can apply a stricter one or see where a looser one, e.g. 5%, would land.
    (Revised 2026-12-15, R1.1; the draft used 5%.)
- **Hypothesis:** `weak_statistics` (L0, L1). Table 5's HP-GP-TS values rise monotonically, 88.3 → 90.8 (+2.5, about
  2.0 s.e. of an unpaired difference, √(0.9² + 0.9²) ≈ 1.27), while Oracle GP-TS falls 86.0 → 84.8. "Does not
  increase" reads the rise as noise. If the rise is real and near +2.5, a paired comparison on N = 1000 new seeds
  should separate it from zero (paired s.e. ≤ about 0.9, see Counts).
- **Test:** HP-GP-TS at |P| = 5 and at |P| = 16 on the same seed numbers s = 1001 … 1000+N, through `work/run_one.sh`
  with the subspace flags of the brief (`subspace.sh:36-45`, L1's fix 1 for the output path; output root
  `experiment_output_l3/`). Oracle GP-TS runs at both |P| on the same seeds for context and for the pairing check.
  - *Unit and independence (checklist 5).* The unit is the seed. For one seed number, the |P| = 5 and |P| = 16 runs
    start from the same `torch.manual_seed(s)` (`DiscretePriorGPBandit.py:140`), so their p*, arms
    (`BaseGPModels.py:387-388`) and f draws are not independent of each other (*inferred*: the same RNG stream
    feeds both). They are therefore analysed as a **pair**: d_s = R_HP(16, s) − R_HP(5, s), and the judged quantity
    is Δ = mean_s d_s with s.e. = sd(d_s)/√N. Different seeds are treated as independent problem draws. The verdict
    generalizes to random problem instances from the paper's subspace generator at |P| = 5 vs 16, with this code, on
    the one device path and CPU architecture used (Lor x86 node), not to other |P|, other families or other hardware.
  - *Per-run quantity.* R = sum of the `regret` column after the `Data:` line (`DiscretePriorGPBandit.py:194`;
    header `HyperPrior.py:87`, row `HyperPrior.py:127` (the `logging.info` call spans :126-128); Oracle GP-TS header
    `PriorEliminationGP.py:199`, row `:220` (call :219-221)). This is the authors' own total regret: `plot/utils.py:105` takes the cumulative sum of `regret`, and
    `plot/scaling.py:101` keeps the last time step. Per-step regret is f(x*) − f(x_t) with f_opt = max of the
    noiseless f over the 500 arms (`HyperPrior.py:106`, `BaseGPModels.py:346-350`).
  - *Interval.* Two-sided 95% interval for Δ: t interval, Δ ± t_{0.975, N−1}·s.e. Cross-check: percentile bootstrap
    over seeds (10,000 resamples of the N seed pairs, numpy generator seed 0). Both are computed; see the Rule.
  - *The reference (checklist 6).* The reference for each regret value is f_opt, the exact maximum of f over a finite
    set of 500 arms, so it is a brute-force maximum by construction. It is checked two ways: (i) every logged
    per-step regret in an analysed run must be ≥ −1e-6 (the log keeps 6 decimals; a negative regret means f_opt is not
    the maximum); (ii) the test's own parser must reproduce, for every analysed (algorithm, |P|) cell, the mean total
    regret that the authors' `plot/utils.py` `read_log_into_df` (:78) plus `aggregate_regret` (:136) give on the
    same logs, to within 1e-6. The comparison baseline for Δ is HP-GP-TS's own |P| = 5 cell, run in the same wave
    with the same code and path, so no external number is needed. The design premise "the average difficulty of the
    problem is kept constant such that the regret of the oracle models is constant" (`main.tex:615`) is reported
    (the oracle's paired change), not judged; see "Reported but not judged".
  - *Pairing check.* For each seed and |P|, the HP-GP-TS and Oracle GP-TS logs must carry the same `TruePriorIndex`
    (`DiscretePriorGPBandit.py:37`). This matters only for the reported oracle gap; a failure removes that seed from
    the gap figures and is listed, it does not touch Δ. `TruePriorIndex` does not show that the arms and f are the
    same: the oracle branch calls `create_from_specification` once more (`DiscretePriorGPBandit.py:161`) before
    `GPBlackbox` draws the arms and f (:167; `BaseGPModels.py:381,388`). Reading the pinned code, model construction
    draws no random numbers (`BaseGPSubspaceModel`, `BaseGPModels.py:143-175`, only sets fixed kernel values), so
    identity is expected but *inferred*. Quick mode checks it: a wrapper in `work/` runs the authors' unchanged
    `DiscretePriorGPBandit.py` with `GPBlackbox` wrapped to print the sha256 of `query_points` and `f` after
    construction, for HP-GP-TS and Oracle GP-TS at seed 1001 and |P| = 5 and 16, on the wave's device path. If any
    pair of hashes differs, the gap figures (G and its change) are labelled "arms/f not shared; gap unpaired" and
    reported as unpaired (Welch) differences only; otherwise they are labelled "arm/f identity checked on seed 1001
    only, *inferred* for other seeds". Neither outcome touches Δ or the verdict.
  - *Setup check.* Each analysed run's first log line (`DiscretePriorGPBandit.py:26-38`) must show Seed = s,
    NumArms = 500, SigmaY = 0.25, LB = 0, UB = 20, Horizon = 500, TruePriorIndexArgument = -1, Oracle = True only for
    Oracle GP-TS, and the logged prior specification (`DiscretePriorGPBandit.py:41-48,192`) must equal
    `dim16_subdim4_overlaps3_P<P>.yml` for its |P|. The run must have exactly 500 data rows and its stdout must end in
    `Done` (`DiscretePriorGPBandit.py:206`). `Done` is printed to stdout, not written to the `.log` file (the logger
    writes only to the file, `DiscretePriorGPBandit.py:22-24`), so `work/run_one.sh` saves each run's stdout and
    stderr to its own file (`<alg>-<s>.out` next to the `.log`) and records the exit code. `per_run.csv`'s `Done`
    column, exit code and "Python error" flag (a `Traceback (most recent call last)` line in that file) are read
    from it.
- **Code:** pinned `cea169f1dc19b1ba4a06bfd736d5543a3506c606` only (brief `code: pinned`). No paper-era commit exists
  (L1 "Code version"; the public history is one squashed commit dated after every arXiv version), so the pinned code
  decides the verdict and the verdict says "(pinned code; no paper-era commit available)". A verdict here is about
  what the released code does, not proof of what produced Table 5.
- **Settings:** as the brief. Subspace setup, d = 16, 4 active dims per prior, RBF ℓ = 8, 500 arms uniform in
  [0, 20]^16, σ = 0.25, T = 500, p* uniform; `--spec experiment_specfiles/subspace/overlapping/dim16_subdim4_overlaps3_P{5,16}.yml`;
  HP-GP-TS = `--name "HP-GP-TS" --algorithm hpts`; Oracle GP-TS = `--name "Oracle GP-TS" --algorithm pets --delta 0.05 --oracle`;
  `OMP_NUM_THREADS=1 MKL_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 TQDM_DISABLE=1`. Seeds 1001 … 1000+N, N set by the brief's
  L3 step rule (a multiple of 50, 300 ≤ N ≤ 1000; planned 1000), seed-major order. One Lor 8x H100 node, CPU path
  (`CUDA_VISIBLE_DEVICES=` empty) unless the smoke picks the CUDA path; one path for every run, recorded per run.
  - *Counts (checklist 4).* Expected units: N = 1000 seeds → 1000 HP-GP-TS pairs (2000 HP runs) plus 2000 Oracle
    runs. Floor: 300 analysed seeds. Reachability, with the brief's per-seed SD ≈ 20 per cell: if the two cells of a
    seed were uncorrelated, sd(d_s) ≈ 28, so the s.e. of Δ is ≈ 0.9 at N = 1000 and ≈ 1.6 at N = 300 (positive
    within-seed correlation only lowers these). The 95% half-width is then ≈ 1.8 (N = 1000) or ≈ 3.2 (N = 300).
    "Does not hold" needs Δ̂ above the half-width; "holds" needs Δ̂ below m minus the half-width (with m ≈ 2.5:
    ≈ 2.5 − 1.8 = 0.7 at N = 1000, ≈ 2.5 − 3.2 = −0.7 at N = 300). A **strong** "holds" needs Δ̂ below
    m − half-width − s.e. (≈ −0.2 at N = 1000). All are reachable at every allowed N: "holds" at N = 300 needs an
    observed decrease, so it is unlikely there unless the true change is negative, and it is weak anyway (N < 500).
    At N = 300 a true rise of the paper's +2.5 would most likely land in "inconclusive". Positive within-seed
    correlation narrows every interval and makes each branch easier to reach.
  - *Analysed seed set.* Seeds are taken in order from 1001. The analysed set is the longest run of consecutive seed
    numbers starting at 1001 in which every seed is either complete (all four runs pass the setup check) or failed.
    A seed is **failed** if any of its four runs ended with a Python traceback (in its saved stderr; not retried), or
    was killed without a traceback (exit 137 or `Killed`) on both the original run and its one retry (brief,
    "Allowed", last bullet). A killed run whose retry passes the setup check counts as complete and is listed. Failed
    seeds are dropped from every figure and listed. Complete runs for seeds after that range are reported, not judged.
    N_eff = number of complete seeds in the analysed set.
- **Rule:** conditions are checked in this order; the first that applies decides. Ties: a seed with d_s = 0 exactly
  adds 0 to Δ and counts for neither side in the sign counts (reported only).
  1. **Quick mode** (`run_l3.sh quick`): VERDICT.txt says "QUICK: no verdict" and lists the checks below that it could
     run. Nothing else is decided.
  2. **Inconclusive (setup or reference):** any of
     a. any analysed run fails the setup check, or runs from both the CPU and the CUDA path are in the analysed set;
     b. any analysed run has a per-step regret < −1e-6 (reference f_opt broken);
     c. the parser's mean total regret for any analysed (algorithm, |P|) cell differs from the authors'
        `plot/utils.py` aggregation on the same logs by more than 1e-6;
     d. N_eff < 300;
     e. failed seeds are more than 1% of the analysed set (with N = 1000, more than 10 seeds), since missing runs
        could be selective.
  3. **Inconclusive (interval methods disagree):** the t interval and the bootstrap interval for Δ would lead to
     different branches among 4, 5 and 6 below.
  4. **Does not hold:** the lower end of the 95% t interval for Δ is > 0 (HP-GP-TS's mean total regret at |P| = 16
     is above its mean at |P| = 5, clearly beyond seed noise). If the upper end is also < m, the verdict adds "the
     increase is smaller than Table 5's own rise (margin m)" with its size.
  5. **Holds:** the upper end of the 95% t interval for Δ is < m (= r × mean R_HP(5) over the analysed seeds,
     r = 2.5/88.3 from Table 5, `main.tex:1469`). This includes decreases.
  6. **Inconclusive (too few seeds for this effect):** otherwise (the interval contains 0 and reaches m or beyond).

  *Strength (checklist 8, brief's step rule).* A "holds" or "does not hold" verdict is **strong** only if N_eff ≥ 500
  and the deciding bound clears its threshold by at least one s.e. of Δ (branch 4: lower end > s.e.; branch 5: upper
  end < m − s.e.). Otherwise it is **weak**, and N_eff < 500 is always weak.

  *Verdict line.* The first line of VERDICT.txt is
  `C4: <holds|does not hold|inconclusive> (<strong|weak|—>; pinned code, no paper-era commit available; subspace |P|=5 vs 16 only; lengthscale family and |P|=8,12 not tested by L3)`,
  followed by Δ̂, its s.e., both 95% intervals, m, N_eff and the branch number that decided.
- **Reported but not judged:**
  - Mean ± s.e. of R for HP-GP-TS and Oracle GP-TS at |P| = 5 and 16, next to Table 5's values.
  - The unpaired (Welch) 95% interval for Δ, and the within-seed correlation of R_HP(5, s) and R_HP(16, s).
  - Sign counts of d_s: seeds where |P| = 16 is higher, lower, equal.
  - The smallest margin, as a share of mean R_HP(5), at which branch 5 would have applied (upper end / mean R_HP(5)),
    next to r ≈ 2.83% and the draft's 5%.
  - The oracle's paired change ΔO = mean_s [R_OR(16, s) − R_OR(5, s)] with its 95% interval (the paper's "constant"
    oracle premise, `main.tex:615`); if it is clearly non-zero, the verdict notes that problem difficulty was not
    constant across |P| in this run.
  - The paired gap to the oracle G(P, s) = R_HP(P, s) − R_OR(P, s) at each |P|, and its change mean_s [G(16, s) − G(5, s)]
    with a 95% interval, over seeds that pass the pairing check. This bears on Sec. 5's "MAP- and HP-GP-TS are
    consistently close to the constant regret of the oracle" (`main.tex:617`); the size is not judged; 'close' is
    not tested.
  - HP-GP-TS's prior-selection accuracy Σ_t 1{p_t = p*}/T (`p_t` column, `HyperPrior.py:126-127`; p* = `TruePriorIndex`)
    at |P| = 5 and 16 (App. F reports "around 96%" at |P| = 5).
  - If `L2_reproduce.md` exists when the test runs: L2's per-|P| HP-GP-TS and Oracle GP-TS means at |P| = 5, 8, 12, 16
    and an ordinary least-squares slope of per-seed HP-GP-TS R on |P| with seed-clustered s.e. L2's seeds are **not
    pooled** into Δ: they run on another CPU architecture (this Mac, arm64; per-seed values are
    architecture-dependent, `README.md:53`), and their results will have been seen before the L3 run.
  - Device path, c_node, K, wall time, cost (from the run's own logs).
- **Run:** `bash papers/2502.01226/work/run_l3.sh quick|full` writes `results/<UTC time>_<mode>/VERDICT.txt`, plus
  `per_run.csv` (seed, |P|, algorithm, total regret, TruePriorIndex, data rows, Done, exit code, Python error,
  retried, min per-step regret, accuracy, device path, log file, stdout/stderr file), the quick-mode arm/f hashes, and `summary.json` (every number above), from which every condition is computed.

## Amendments
Each amendment is dated, names the data-check point it answers, and replaces only the text it names. All are written
before any L3 run.

- **A1 (2026-12-15, answers D1.1).** In C4 "Setup check", the words "its stdout must end in `Done`" are replaced by:
  "its saved stdout/stderr file (`<alg>-<s>.out`) contains a line that is exactly `Done` (printed at
  `DiscretePriorGPBandit.py:206`); the wrapper's `time` resource report may follow it". Reason: `work/run_one.sh`
  sends `/usr/bin/time`'s report into the same file, so `Done` is never the last line (e.g.
  `subspace-ol-16-4-3-5/hpgpts-1.out`: `Done` on line 6 of 24). `per_run.csv`'s `Done` column is this exact-line test.
  Nothing else in the setup check changes.
- **A2 (2026-12-15, answers D1.2).** In C4 "Setup check", "LB = 0, UB = 20" means the logged values `LB=0.0, UB=20.0`
  (`DiscretePriorGPBandit.py:32-33`, float arguments at :77-78), compared as numbers: LB = 0 and UB = 20. The same
  numeric comparison applies to SigmaY (logged `0.25`); Seed, NumArms, Horizon and TruePriorIndexArgument are
  compared as integers, Oracle as the string `True`/`False`.
- **A3 (2026-12-15, answers D1.3).** In C4 "Test", "through `work/run_one.sh`" is replaced by "through
  `work/run_one_linux.sh`, a copy of `work/run_one.sh` for the Lor x86 Linux node". It may differ from
  `run_one.sh` only in: (i) the Python interpreter path (the node's uv environment in `work/`, recorded in the run
  log); (ii) the resource report, which uses GNU time `-v` if `/usr/bin/time` is present and is omitted otherwise
  (wall time stays in the `.exit` file); (iii) the device record of A4 and the retry handling of A5. It keeps the
  same flags, the same `.log`, `.out` and `.exit` files, and saves stdout and stderr to `.out`, so the A1 test
  applies unchanged. Its header lists these differences.
- **A4 (2026-12-15, answers D1.4).** `per_run.csv`'s "device path" comes from a file `<alg>-<s>.device` that the
  wrapper writes immediately before each run, in the same environment: the value of `CUDA_VISIBLE_DEVICES` (or
  `unset`) and the output of `python -c "import torch; print(torch.cuda.is_available())"` with the run's
  interpreter. Device path = CUDA if that prints `True`, CPU if `False` (the code picks the device only from
  `torch.cuda.is_available()`, `DiscretePriorGPBandit.py:136-139`). A run with no `.device` file, or one whose
  file cannot be read as above, fails the setup check (check 2a). Check 2a's "both CPU and CUDA in the analysed
  set" is read from this column.
- **A5 (2026-12-15, answers D1.6).** Before a retry, the wrapper renames the first attempt's `.out`, `.exit`,
  `.log` and `.device` files to `<name>.try1` (e.g. `hpgpts-1001.exit.try1`); they are never overwritten. In
  "Analysed seed set", "killed without a traceback (exit 137 or `Killed`) on both the original run and its one
  retry" is read as: the `.try1` files show exit 137 or a `Killed` line with no `Traceback (most recent call last)`
  line, and the retry's files show the same. A run is `retried` in `per_run.csv` iff `.try1` files exist for it. A
  run that has `.try1` files showing anything other than a kill (e.g. a traceback) counts as failed on the first
  attempt, as the rule already says (tracebacks are not retried), whatever the retry shows.
- **A6 (2026-12-15, answers D1.5).** In C4 "Per-run quantity", the cite `plot/scaling.py:101` is corrected to
  `plot/scaling.py:102` (the `df.filter(pl.col('time_step') == df['time_step'].max())` line). No other change.
