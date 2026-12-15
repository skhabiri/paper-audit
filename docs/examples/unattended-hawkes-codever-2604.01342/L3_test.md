# L3 test: Massively Parallel Exact Inference for Hawkes Processes (2604.01342)

Run: `L3_test, unattended, fresh, 2026-12-15T10:25:23Z` (first line of `logs/env_20261215T102523Z_L3_test.txt`). Rule: `L3_rule.md`, approved 2026-12-15T10:25:22Z, sha256 d0156edb404e9b8400559ca811fa0a5546329f168a8bfd51a7883a1119026f35 (checked: `sha256sum` equal before the run; the run's `meta.json` records it).
Result folder: `results/20261215T102927Z_full/` (`VERDICT.txt`, `meta.json`, `c1/*/{result.json,raw.npz,meta.json}`, `c2/result.json`). Logs: `logs/l3_*`. Full run wall time 1423 s (`meta.json`, container clock). A quick run (`results/20261215T102859Z_quick/`) was made first and is never a verdict.
**Reused results from earlier runs: none.** Every number below was computed in this run (C1 cells were rerun from scratch with `work/c1_l3.py`, a copy of L2's `c1_cell.py`; the numbers equal L2's, e.g. A N=1e6 gamma 1.35 and P 3.75, so L2 reproduces exactly). Package versions: python 3.14.10, torch 2.15.0+cu132, numpy 2.5.5, numba 0.68.1, aarch64, 8 threads, no GPU.
Brief limits ("can show / cannot show", copied): C1 can show whether float32 error against a float64 reference is above the paper's limits, whether it grows with N, whether the April gamma gradient is worse than the later one; cannot show a worst-case bound, or behaviour at N > 1e6. C2 can show how much of the scan's speedup over the Python loop remains against a compiled loop on this CPU; cannot show the A100 comparison, and says nothing about GPU timing.
Allowed-without-asking changes used: none. Dropped nothing; all 19 cells per commit ran (plus N=3e3 x3 for the reference checks, and 3 time-scaled cells per commit). 858dc43 is the same tree as 52b7bbf (L2), so it was not run separately (Amendment 4). C3, C4 were out of scope (no rule).
Test code: `work/c1_l3.py`, `work/nb_seq.py` (numba sequential loop, S1 and S8), `work/c2_l3.py`, `work/apply_rule.py`, `work/run_l3.sh`. Authors' `code/` untouched. Memory: peak RSS 2.1 GB (naive N=2^12), jobs one at a time; `memory.events` before/after (`logs/oom_before_L3full.txt`) shows no `oom_kill` change.

## C1: exactness of the scan against the sequential recurrence
- **Rule:** as in `L3_rule.md` C1 (approved 2026-12-15T10:25:22Z), word for word:

- **Rule** (checked in this order; the first that applies decides):
  1. **Does not hold (paper-era 8b34e6a):** in at least one cell of the decisive commit where scan-f32 and seq-f32 ran and their float32 dtype check passed, R1 intensity error >= 1e-5 or any R1 gradient error (mu, alpha, gamma) >= 1e-4. One cell suffices because the claim is a maximum "across all". This rule does not use the float64 reference. (Evidence against = a measured error above the threshold, not a failure to meet it.)
  2. **Inconclusive (cells):** the decisive commit's scan-f32 and seq-f32 runs (float32 dtype check passed) did not produce results at N = 1e2, 1e3, 1e4 and 1e5 in at least 5, 5, 5 and 2 cells respectively; or the N=1e6 cell is missing (R1 passed on all that ran, so "holds" cannot cover "all sequence lengths"). The verdict lists every skipped cell and its reason.
  3. **R2 inconclusive:** R1 passed in all cells that ran (rules 1 and 2 did not fire), but the reference check fails (any error > 1e-9 where computed), or a float64 dtype check fails, or seq-f64 did not run in at least the cell counts of rule 2 (and N=1e6). The verdict is "R1 holds against float32 sequential; R2 inconclusive", and "Holds" is not stated.
  4. **Holds as worded, only against float32 sequential:** R1 passes in all cells that ran (at least the rule-2 counts plus N=1e6; every R1 intensity error < 1e-5 and every R1 gradient error < 1e-4), the reference check passes, and R2 fails in at least one cell (any R2 intensity >= 1e-5 or gradient >= 1e-4).
  5. **Holds:** as rule 4, but R2 passes in all cells that ran.
  - **Strength:** the verdict line states the largest R1 and R2 error per quantity, as a multiple of its threshold. If the largest error that decides is within a factor 2 of the threshold (0.5x to 2x), it is called weak. "Negligible" and "exact in practice" in the claim are tested only through these two numeric thresholds; no other size is judged.

- **Amendments:** (all dated 2026-12-15, in `L3_rule.md`, approved with it; word for word)

### Amendment 3, 2026-12-15 (answers D1.4; replaces the "Reference check" bound in C1 and its use in rule 3)
In C1, the reference check (seq-f64 vs naive-f64 and vs scan-f64) is judged as: intensity: paper's formula (no exclusion) <= 1e-9
(intensities are positive, no near-zero problem); mu, alpha, gamma gradients: max_j |a_j - b_j| / max_j |b_j| per tensor <= 1e-9.
The paper's per-entry formula for the gradients is still written (L2 already records 1.6e-9 for gamma, seq64 vs scan64) but not judged
in the reference check. In rule 3, "any error > 1e-9 where computed" means this amended metric. The R1 and R2 decisive errors
are unchanged (paper's formula, no exclusion).

### Amendment 4, 2026-12-15 (answers D1.3; replaces the commit list and cell counts in C1 "Code" and "Settings")
B = 858dc43 is the same tree as P (L2, empty `git diff --stat`). B is not run separately: the commits are A = 8b34e6a and
P = 52b7bbf (= B), 19 cells each, 38 distinct cells in all. Where the rule says "B", read "P (= B)". "If A and B give different
verdicts" reads "If A and P give different verdicts". Rule 1-5 are unchanged and still decided by A; if A cannot be run, P (= B)
decides with the stated first line.

### Amendment 5, 2026-12-15 (answers D1.5; adds to C1 "Hypothesis" and abbreviations; no rule changes)
The seq gradient (P `_hawkes_reference.py:~519-575`, gamma term `(1 - gamma*t)` at about `:552-556`) also uses absolute times at both
commits, so an R1 or R2 gamma disagreement is not assigned to the scan from these data alone; the verdict reports the gamma
disagreement without attributing it. The seq per-event intensity is not output by the authors' code (`_hawkes_reference.py:464-483`
returns only the summed log); it comes from the agent's copy in `work/hk.py:125-139`, and the verdict says so. Line cites in the rule

  (Amendments 1 and 2 concern only C2's reference check.)
- **Results:** (all newly computed; source `results/20261215T102927Z_full/VERDICT.txt`, per-cell `results/20261215T102927Z_full/c1/<commit>_N<N>_s<seed>/result.json`). Max over seeds of the paper's formula, no exclusion; "x" = multiple of the threshold (1e-5 intensity, 1e-4 gradients). Epoch-10 parameters for N<=1e4, true parameters for N>=1e5. Data from my generator (*inferred*, see L2), M=10, K=3.

  | N (cells) | Commit | R1 int | R1 mu | R1 alpha | R1 gamma | R2 int | R2 mu | R2 alpha | R2 gamma |
  |---|---|---|---|---|---|---|---|---|---|
  | 1e2 (5) | A 8b34e6a | 2.22e-7 | 2.89e-6 | **1.26e-3** | 7.45e-5 | 1.41e-5 | 2.02e-5 | 2.14e-3 | 9.76e-5 |
  | 1e2 (5) | P 52b7bbf | 1.69e-7 | 3.76e-6 | **6.53e-4** | **1.19e-4** | 1.41e-5 | 2.22e-5 | 2.62e-3 | 6.22e-5 |
  | 1e3 (5) | A | 2.31e-7 | 1.96e-6 | **1.84e-4** | **0.426** | 1.63e-4 | 2.15e-5 | 2.05e-2 | 0.362 |
  | 1e3 (5) | P | 2.36e-7 | 1.08e-6 | **2.59e-4** | **15.1** | 1.63e-4 | 1.80e-5 | 2.06e-2 | 0.378 |
  | 1e4 (5) | A | 2.41e-7 | 1.07e-6 | 6.02e-5 | **0.0585** | 1.69e-3 | 4.93e-5 | 1.24e-3 | 0.033 |
  | 1e4 (5) | P | 2.38e-7 | 5.06e-7 | 7.54e-5 | **0.0565** | 1.69e-3 | 5.03e-5 | 1.23e-3 | 0.0206 |
  | 1e5 (3) | A | 2.67e-7 | **2.71e-4** | **1.20** | **0.324** | 2.21e-2 | 0.257 | 1.07 | 0.693 |
  | 1e5 (3) | P | 2.67e-7 | 3.30e-5 | **1.20** | **1.21** | 2.21e-2 | 0.246 | 1.07 | 0.0842 |
  | 1e6 (1) | A | 2.67e-7 | 0 | **0.552** | **1.35** | 0.197 | 0.0647 | 7.18 | 12.3 |
  | 1e6 (1) | P | 2.67e-7 | 0 | **0.552** | **3.75** | 0.197 | 0.651 | 7.18 | 1.96 |

  Bold = at or above the paper's limit for R1. Largest R1 (decisive commit A): intensity 2.67e-7 (0.027x), mu 2.71e-4 (2.7x), alpha 1.2 (1.2e4x), gamma 1.35 (1.35e4x). Largest R1 (P): intensity 0.027x, mu 0.33x, alpha 1.2e4x, gamma 15.1 (1.5e5x). R1 violations: 27 (A), 26 (P) of 76 (19 cells x 4 quantities) checks per commit. R2 violations: 62 (A), 61 (P). Log-likelihood R1 (reported only): 3.8e-2 at N=1e2 down to 1.7e-3 at 1e6; it is dominated by the authors' sequential forward using `alpha[:, :, m]` (L2 Notes, `check_seq_nll`), not by float32 rounding.
  Reference check (Amendment 3: seq64 vs scan64, N<=1e5, and vs naive64, N<=3e3): intensity <= 5.9e-16, scaled gradients <= 3.2e-11 (P) / 2.1e-11 (A) against the 1e-9 limit: passed in every cell. Dtype checks passed in every cell (the script asserts float32/float64 per run).
  Filtered version (|b| < 1e-6 max|b| excluded): no entry was excluded in any cell, so it equals the unfiltered one.
  Reported, not judged: naive vs scan float32 at N=3e3 seed 1 intensity 0.172 (a tied float32 time pair that the naive code masks, L2 `ties.py`); all other naive-vs-scan intensities 1.2e-7 to 2.4e-7. Time-scaled x100 (true rescaled parameters, no fit, 1 seed): R1 at N=1e4 A: int 2.2e-7, alpha 1.3e-3, gamma 1.05e-2; P: gamma 3.1e-3 (so the large times did not make the gamma gradient worse than the N=1e4 values above; see `VERDICT.txt`). Per-seed values: `VERDICT.txt` and `result.json`.
- **Verdict:** **does not hold** (paper-era 8b34e6a); P (= 858dc43) gives the same verdict, so A and P do not differ on the verdict. Rule 1 fired: in many cells scan-f32 vs seq-f32 exceeds 1e-4 for the alpha or gamma gradient (first at N=1e2 seed 0, alpha 1.08e-4, then at every N from 1e3 up). **Strength: not weak for the decision**: the largest R1 errors are 1.2e4x (alpha) and 1.35e4x (gamma) the limit, far outside the factor-2 band; but the smallest violations (1.0x to 1.1x at N=1e2) are in the band, and many of the large ones sit on small gradient entries (L2, `results/c1_worst_entries.txt`: at N=1e5 the worst alpha entry has |ref| = 3.2e-5 against a largest entry of 1.1e-2). At N=1e6 the gamma disagreement is of the size of the largest gradient entry (L2: 0.32 to 0.94 of it), so it is not only small entries. The intensity bound holds everywhere (0.027x at most). mu exceeds 1e-4 only for A at N=1e5 (2.7x, weak). The paper's Table maxima (alpha 6.7e-5, gamma 3.8e-5 at 1e6) are not reproduced with my data and my epoch-10-only parameters. The test generalizes only to my generated sequences (the generator is mine; the authors' is not in the repo). Per Amendment 5, the gamma disagreement is not attributed to the scan or the sequential loop (both use absolute times); alpha, gamma and R2 errors also include data-cast error at large T (float32 times rounded). R2 (against float64) fails by larger margins still, but rule 1 does not use it. Not judged: that "scan is exact against truth".
- **Kind of problem:** `numerics`: float32 with absolute-time differences gives gradient disagreement of order 1e-4 to 1 between two float32 evaluations of the same recurrence, far above the stated 1e-4 bound.
- **Where the claim holds:** the per-event intensity bound (<1e-5) holds in every cell, N=1e2 to 1e6, both commits (max 2.7e-7); the mu gradient holds below 1e-4 in all cells except A at N=1e5; the scan and the float64 sequential loop agree to 1e-9 or better (scaled) in float64, so the scan's algebra matches the recurrence exactly; scan and naive intensity agree to float32 rounding at N<=1e3.
- **Rerun:** `bash papers/2604.01342/work/run_l3.sh quick`  (full: `... full`, about 24 min)

## C2: scan is "orders of magnitude" faster than the alternatives
- **Rule:** as in `L3_rule.md` C2 (approved 2026-12-15T10:25:22Z), word for word:

- **Rule** (in order; the first that applies decides):
  1. **Inconclusive:** a reference check fails; or in more than 1 of the 4 N cells (for either baseline judged) the relative spread (max - min over the 5 repeats)/median of the baseline or the scan time is above 0.5; or an N cell is missing.
  2. **Judge each accounting:** for S1 and, if run, S8, define the accounting as "holds" if r_N >= 100 at all 4 N, "does not hold" if r_N < 100 at 3 or more of the 4 N, and "mixed" otherwise. A tie (0.9 <= r_N <= 1.1) is no speedup and counts as r_N < 100 here; it is flagged "tie" in the table.
  3. **Verdict:** the verdict stands only if the judged accountings agree. If S1 and S8 are both judged and differ (including any "mixed"), the verdict is "inconclusive: accountings disagree". If only S1 is judged, "mixed" gives "inconclusive". When they agree: "holds on CPU against a compiled sequential loop" or "does not hold on CPU against a compiled sequential loop (pinned code)".
  - **Strength:** weak if the decisive accounting has r_N within a factor 2 of 100 (50 to 200) at any of the four N. If the baseline is faster than the scan (r_N < 1) at any N, the verdict line says so.

- **Amendments:** Amendment 1 and Amendment 2 (dated 2026-12-15, in `L3_rule.md`, word for word):

### Amendment 1, 2026-12-15 (answers D1.1, C2 nll reference check; replaces the nll part of the C2 "Reference check")
The repo's Python seq forward uses `alpha[:, :, m]` (`_hawkes_reference.py:483`) while the scan, naive and the backward use row m,
so its nll differs from the scan's by construction for non-symmetric alpha (hub-and-spoke has one nonzero row). The Python seq is
therefore NOT a reference for the nll. The nll check is now: (a) at N = 2^10, float32, the scan's nll and the numba loop's nll
each against the pinned naive (`"general"`) nll, relative error |a-b|/|b| <= 1e-3; (b) at N = 2^12, the numba loop's nll against
the scan's nll, same bound. The Python seq nll at N = 2^12 is written, not judged. If naive does not fit in memory at 2^10,
check (a) is replaced by numba vs scan at 2^12 only and the verdict says so (conservative: no extra reference, but a failure still gives
"inconclusive"). Gradients keep the Python seq as reference (the backward uses row m, so it is consistent), see Amendment 2.

### Amendment 2, 2026-12-15 (answers D1.2; replaces the gradient part of the C2 "Reference check")
For the C2 gradient reference check (numba loop vs Python seq, and scan vs Python seq, N = 2^12, mu/alpha/gamma), the judged
error is per tensor: max_j |a_j - b_j| / max_j |b_j| <= 1e-3 (scale by the largest entry, so near-zero entries do not dominate).
The paper's per-entry formula with no exclusion (and its filtered version) is still written for every tensor but not judged.
Cost: this is looser on small entries than the entry-wise formula; it only gates whether the numba baseline is a valid
implementation, and it is not used for any C1 verdict.


- **Results:** (all newly computed; `results/20261215T102927Z_full/c2/result.json`, `VERDICT.txt`). Pinned code 52b7bbf, CPU 8 cores, float32, M=125, K=3, hub-and-spoke from my generator (data seed 12345, *inferred* parameters), one evaluation = nll + gradients wrt mu, alpha, gamma; median of 5 calls after 1 warm-up, seconds.

  | N | scan (manual, Blelloch) | numba S1 (1 thread) | numba S8 (8 threads) | r_S1 = S1/scan | r_S8 | Python seq | r_pyseq | spread scan/S1/S8 |
  |---|---|---|---|---|---|---|---|---|
  | 2^12 | 0.0381 | 0.0069 | 0.0115 | 0.18 | 0.30 | 0.781 | 20.5 | 0.44/0.01/0.26 |
  | 2^13 | 0.0554 | 0.0136 | 0.0195 | 0.25 | 0.35 | - | - | 0.35/0.13/0.20 |
  | 2^14 | 0.1067 | 0.0275 | 0.0387 | 0.26 | 0.36 | 2.834 | 26.6 | 1.16/0.01/0.11 |
  | 2^15 (not judged) | 0.2363 | 0.0549 | 0.0783 | 0.23 | 0.33 | - | - | 0.19/0.08/0.12 |
  | 2^16 | 0.4863 | 0.1104 | 0.1607 | 0.23 | 0.33 | - | - | 0.17/0.03/0.14 |

  Reported only: scan with Hillis-Steele 0.045 / 0.135 / 0.212 / 0.426 / 0.764 s, scan with autograd 0.199 / 0.366 / 0.775 / 1.55 / 3.45 s, naive at 2^12 0.472 s (r = 12); log-log slope of time vs N: scan 0.94, S1 1.00, S8 0.96. Python seq at 2^16 was not timed (rule asks 2^12 and 2^14 only), so the old ratio at the largest N is from L2 only (23.8x, per epoch, not the same quantity).
  Reference checks (all pass, limit 1e-3): (a) N=2^10 nll vs naive: scan 0, S1 4.3e-6, S8 2.6e-7. (b) N=2^12 nll numba vs scan: S1 1.2e-6, S8 9e-8; Python seq nll differs from the scan by 5.6e-3 (written, not judged, the known `alpha[:, :, m]` forward). Gradients vs Python seq, scaled per tensor (Amendment 2): S1 mu 4.6e-7, alpha 1.4e-7, gamma 2.7e-4; S8 4.6e-7, 1.9e-7, 2.9e-4; scan 2.3e-7, 3.8e-7, 8.2e-5.
- **Verdict:** **does not hold on CPU against a compiled sequential loop (pinned code).** First sentence of the verdict: "'orders of magnitude' is tested as r >= 100 on CPU only; the GPU claim is not tested." Both accountings (S1 and S8) give r_N < 100 at all 4 N, so they agree. **The compiled baseline is faster than the scan (r < 1) at every N** (S1 4x to 5.5x faster, S8 3x faster). Strength: not weak (no r within 50..200; the nearest is 0.36 vs 100 needed). Rule 1 (inconclusive) did not fire: the timing spread exceeded 0.5 in one cell only (scan at 2^14, 1.16; the rule needs more than 1), though the scan timing at 2^12 (0.44) and 2^14 is noisy, so single ratios have maybe +-2x error; it cannot change a result that is off by 300x. Against the Python loop the ratio on this CPU was 20x to 27x (2^12, 2^14), not 100x, so even the paper's own baseline gave under two orders here. Limits: this says nothing about the A100 timing the paper reports (no GPU here); my numba loop is one implementation that I wrote (S8 parallelised over destination nodes, with a lazily decayed alpha-gradient state); the scan runs on 8 CPU cores where its parallel depth cannot pay off.
- **Kind of problem:** `weak_baseline` (the paper's baseline is an uncompiled Python per-event loop; a compiled loop on the same CPU beats the scan) and `hardware_dependence` (the claim is for GPU).
- **Where the claim holds:** the scan is 20x to 27x faster than the authors' Python sequential loop at N=2^12 and 2^14 on this CPU, 12x faster than the naive N x N x K code at 2^12, and 7x faster than the scan with autograd gradients at 2^16 (3.45 s vs 0.486 s; L2: 7.6x); time grows about linearly in N for the scan (slope 0.94). GPU behaviour is untested.
- **Rerun:** `bash papers/2604.01342/work/run_l3.sh quick`  (full: `... full`)

## C3, C4
Not tested: no rule (brief marks them out of scope).

## Notes
- Correction of an earlier statement: none needed; L2's C1 numbers reproduce exactly in this run (same cells, same values). L2 reported "No" at N >= 1e3 for gamma; this level turns that into the rule verdict above. L2's "orders of magnitude not on this CPU" for C2 (23.8x vs the Python loop) is now strengthened: against a compiled loop the scan is slower.
- Background jobs: the full run (`run_l3.sh full`) exited; no process of mine is running.
