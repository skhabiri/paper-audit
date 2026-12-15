# L3 rule: Massively Parallel Exact Inference for Hawkes Processes (2604.01342)
Drafted 2026-12-15 by the agent. Approve with ./audit.sh 2604.01342 --approve rule. Changes after approval are dated
amendments at the end of this file and need a new approval before the run they affect.
Drafted before L2
Revisions:
- 2026-12-15 round 1: decisive error now uses the paper's formula with no exclusion (R1.1); rule order and coverage wording rebuilt so an R1 failure is tested first and skipped cells cannot leave a gap (R1.2, R1.3); epoch note, near-zero entry report, and C2 same-outputs statement added (R1.4, R1.5, R1.6).

Names below are quantities the test computes, with the code they come from. No result file from L2 is assumed.
Abbreviations: "scan" = `intensity_implementation="parallel"`, manual gradients (`use_autograd_gradients=False`),
Blelloch (`config.py:56-59`); "seq" = `"sequential"` (`_hawkes_reference.py:442-500`, Python loop at `:464-483`);
"naive" = `"general"` (`_hawkes_reference.py:343-376`). Commits: A = 8b34e6a (paper-era), B = 858dc43 (nearest to v3),
P = 52b7bbf (pinned).

## C1: exactness of the scan against the sequential recurrence
- **Claim (quote):** "across all sequence lengths, the maximum relative error compared to the sequential implementation is less than $10^{-5}$ for the intensity and less than $10^{-4}$ for the gradients" (Sec. "Confirming Exactness", `main.tex:527`; Appendix A, Table `correctness_a`, `main.tex:853-875`).
- **What the claim bounds:** the maximum, over index, epoch, seed and every N in {1e2,...,1e6}, of the index-wise relative error between scan and seq, for two things: the per-event intensity (`intensity_at_events`, `hawkes_base.py:533`) < 1e-5, and the gradients of the nll with respect to mu, alpha and gamma < 1e-4 each. It does not bound the log-likelihood (Table column 2 shows 4.50e-3 at N=1e6; that is reported only), the naive comparison, or accuracy against a higher-precision truth.
- **Hypothesis:** float32 with absolute-time differences breaks the gradient bound, most likely for gamma at large N on A (April gamma gradient uses `(1 - gamma*t_i)` with absolute times, `hawkes_nll_function.py:271` at 8b34e6a), and the intensity bound is less likely to break. Because scan and seq share the same float32 recurrence, agreement with each other (reading R1) can hide error that a float64 reference shows (reading R2).
- **Test:** For each cell (N, seed), simulate once in float64 with the wrapper's own hub-and-spoke generator (M=10, K=3; the generator is the agent's, built from the paper's text, and is stated in the verdict). For N <= 1e4: fit 10 epochs with scan in float32 (Adam, lr 0.1, *inferred*) and take the parameters after epoch 10. For N = 1e5, 1e6: the true parameters, no fit. Then at those same parameters (cast to float64 for the float64 runs; only the arithmetic precision differs) compute intensity at events, nll and the gradients for mu, alpha, gamma with: scan-f32, seq-f32, seq-f64, scan-f64, and naive-f64 for N in {1e2, 1e3, 3e3} (3e3 is added only for this check). Index-wise relative error (the decisive one, the paper's formula, `main.tex:848-851`) = max_j |a_j - b_j| / (|b_j| + 1e-12) over all entries, with no exclusion. A second, filtered version (entries with |b| < 1e-6 * max|b| of the same tensor excluded, number excluded written) is reported but never judged. The epoch-10 parameters are a subset of the paper's maximum over epochs 1-10; the verdict says so.
  - **R1 (the claim's words):** a = scan-f32, b = seq-f32, same commit.
  - **R2 (stricter, against truth):** a = scan-f32, b = seq-f64.
  - **Reference check:** seq-f64 against naive-f64 (N in {1e2,1e3,3e3}) and against scan-f64 (all cells N <= 1e4 and the N = 1e5 cells): max relative error (paper's formula, no exclusion) of intensity and of each gradient must be <= 1e-9. If it fails, the tensor, entry index and |b| at the entry that caused it are written. The code checks that the float64 tensors really are float64 (`dtype` written to the result file) and the float32 ones float32.
- **Code:** A, B and P are all run with the same cells. **A (8b34e6a) decides the verdict** on the paper's own numbers; the verdict first line says "(paper-era 8b34e6a)". B and P are reported beside it in the same table. If A and B give different verdicts the first line says so; P never decides. If A cannot be run (adapter failure, logged), B decides and the first line says "(nearest-to-v3 858dc43; paper-era code did not run)".
- **Settings:** CPU, 8 cores, float32 vs float64, M=10, K=3. Cells per commit: N=1e2, 1e3, 1e4: 5 seeds each; N=1e5: 3 seeds; N=1e6: 1 seed; total 19 cells per commit (57 in all). Cells skipped for memory (>5 GB, per the brief) are recorded as "skipped: memory", never as passing. Cells at the same N with different seeds are different datasets; cells at different N from the same seed are not treated as independent (each N is judged on its own, and the claim is a maximum, so no statistic across cells is used). The verdict generalizes only to these generated sequences, not to all Hawkes data.
- **Rule** (checked in this order; the first that applies decides):
  1. **Does not hold (paper-era 8b34e6a):** in at least one cell of the decisive commit where scan-f32 and seq-f32 ran and their float32 dtype check passed, R1 intensity error >= 1e-5 or any R1 gradient error (mu, alpha, gamma) >= 1e-4. One cell suffices because the claim is a maximum "across all". This rule does not use the float64 reference. (Evidence against = a measured error above the threshold, not a failure to meet it.)
  2. **Inconclusive (cells):** the decisive commit's scan-f32 and seq-f32 runs (float32 dtype check passed) did not produce results at N = 1e2, 1e3, 1e4 and 1e5 in at least 5, 5, 5 and 2 cells respectively; or the N=1e6 cell is missing (R1 passed on all that ran, so "holds" cannot cover "all sequence lengths"). The verdict lists every skipped cell and its reason.
  3. **R2 inconclusive:** R1 passed in all cells that ran (rules 1 and 2 did not fire), but the reference check fails (any error > 1e-9 where computed), or a float64 dtype check fails, or seq-f64 did not run in at least the cell counts of rule 2 (and N=1e6). The verdict is "R1 holds against float32 sequential; R2 inconclusive", and "Holds" is not stated.
  4. **Holds as worded, only against float32 sequential:** R1 passes in all cells that ran (at least the rule-2 counts plus N=1e6; every R1 intensity error < 1e-5 and every R1 gradient error < 1e-4), the reference check passes, and R2 fails in at least one cell (any R2 intensity >= 1e-5 or gradient >= 1e-4).
  5. **Holds:** as rule 4, but R2 passes in all cells that ran.
  - **Strength:** the verdict line states the largest R1 and R2 error per quantity, as a multiple of its threshold. If the largest error that decides is within a factor 2 of the threshold (0.5x to 2x), it is called weak. "Negligible" and "exact in practice" in the claim are tested only through these two numeric thresholds; no other size is judged.
- **Reported but not judged:** log-likelihood relative error (all pairs); naive-vs-scan and naive-vs-seq at N in {1e2,1e3,3e3}; float32 naive error where run; R1/R2 per N and per seed; per-commit differences; the filtered (1e-6 exclusion) relative errors and the count of excluded entries; the same R1/R2 on sequences with event times scaled by 100 (for N = 1e2..1e4, 1 seed each; parameters rescaled so the process is unchanged in distribution, scale stated in the result file); wall time per cell.
- **Run:** `bash papers/2604.01342/work/run_l3.sh quick|full` writes `results/<UTC time>_<mode>/VERDICT.txt`. `quick` = N <= 1e3, 2 seeds, A only, and is never a verdict; `full` is the cell list above.

## C2: scan is "orders of magnitude" faster than the alternatives
- **Claim (quote):** "the full implementation using the prefix scan is, by far, the most performance efficient, being orders of magnitude faster than the alternative implementations and scalable to arbitrary $N$ due to the constant memory usage" (Sec. 4.2, `main.tex:434`, Fig. `performance_comparison`).
- **What the claim bounds:** the speed ratio of the full scan (manual gradients, Blelloch) over each alternative. "Orders of magnitude" is read strictly as the plural: a ratio of at least 100 (two orders). The claim's "scalable to arbitrary N" and the constant-memory part are not judged. What is tested is only the alternative the paper did not include: a compiled sequential loop, on CPU. The paper's comparison is on an A100 and a 64-core Xeon; this test says nothing about it.
- **Hypothesis:** `weak_baseline`: the sequential baseline is an uncompiled Python per-event loop (`_hawkes_reference.py:464-483`), so the ratio over it overstates the gain over a compiled loop; on CPU the ratio against a compiled loop may be below 100, even below 1.
- **Test:** time one evaluation (nll plus gradients wrt mu, alpha, gamma; the scan timing includes the backward pass of the manual gradients, and the numba loop computes the same four outputs; float32, M=125, K=3, hub-and-spoke data from the agent's generator, 1 data seed) at N = 2^12, 2^13, 2^14, 2^16 (the brief says "4 values of N" within 2^12 to 2^16; these four are fixed here; 2^15, if added, is reported, not judged). Baselines: (S1) numba sequential loop, one thread, same recurrence, written in `work/`, installed with `uv add numba`; (S8) the same loop parallelized over nodes with 8 threads, if the agent implements it (if not, written as "not run" and only S1 is judged). Scan: pinned P code, `torch.set_num_threads(8)`. Each timing = median of 5 timed calls after 1 warm-up call (excludes numba compilation and torch first-call overhead for both sides, same accounting). Ratio r_N = t_baseline / t_scan.
  - **Reference check:** the numba loop's nll and mu/alpha/gamma gradients are compared with the repo's Python seq (same commit P) at N = 2^12: max relative error (as in C1, the paper's formula with no exclusion; the filtered version is also reported) must be <= 1e-3 for nll and each gradient (float32 vs float32; the loop order differs). The scan's values are compared with the same Python seq at the same N with the same limit. Also written: the Python seq time at N = 2^12 and 2^14 (reported only), so the old ratio is shown next to the new.
- **Code:** pinned P decides (the brief says `code: pinned` for this test). The scan is the pinned code with the default Blelloch; no `cub`. The paper-era code is not run for this test; the verdict therefore says "pinned code", and says nothing about the paper-era timing.
- **Settings:** CPU, 8 cores, 4 N values, 5 timed repeats per cell, one thread count per baseline as above. Timing runs alone (no concurrent jobs, per the brief).
- **Rule** (in order; the first that applies decides):
  1. **Inconclusive:** a reference check fails; or in more than 1 of the 4 N cells (for either baseline judged) the relative spread (max - min over the 5 repeats)/median of the baseline or the scan time is above 0.5; or an N cell is missing.
  2. **Judge each accounting:** for S1 and, if run, S8, define the accounting as "holds" if r_N >= 100 at all 4 N, "does not hold" if r_N < 100 at 3 or more of the 4 N, and "mixed" otherwise. A tie (0.9 <= r_N <= 1.1) is no speedup and counts as r_N < 100 here; it is flagged "tie" in the table.
  3. **Verdict:** the verdict stands only if the judged accountings agree. If S1 and S8 are both judged and differ (including any "mixed"), the verdict is "inconclusive: accountings disagree". If only S1 is judged, "mixed" gives "inconclusive". When they agree: "holds on CPU against a compiled sequential loop" or "does not hold on CPU against a compiled sequential loop (pinned code)".
  - **Strength:** weak if the decisive accounting has r_N within a factor 2 of 100 (50 to 200) at any of the four N. If the baseline is faster than the scan (r_N < 1) at any N, the verdict line says so.
  - The line "'orders of magnitude' is tested as r >= 100 on CPU only; the GPU claim is not tested" is the first sentence of the verdict.
- **Reported but not judged:** r_N for S1, S8 and the Python seq; the scan with autograd gradients and with Hillis-Steele (`config.py:56,59`); naive at N <= 2^12 (if memory allows); slope of time against N (log-log) for each method; ratios in the unjudged case that only S1 was run; the pinned-versus-paper-era difference (not run).
- **Run:** `bash papers/2604.01342/work/run_l3.sh quick|full` writes `results/<UTC time>_<mode>/VERDICT.txt` (the same script and verdict file for C1 and C2, with one section each). `quick` = N = 2^12 only, 2 repeats, and is never a verdict.

## C3: "peaks at 47.31 GiB" / "246.67 seconds"
Cannot be tested within the brief: needs an 80 GB GPU (brief, L3 C3 "left out"). No rule is written.

## C4: Lazy MHP "order of magnitude"
Cannot be tested within the brief: needs the MemeTracker subsets and Lazy MHP code, and the comparison is cross-paper and cross-hardware (brief, L3 C4 "left out"). No rule is written.

## Amendments (stage data, after L2; each needs approval before the run it affects)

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
are P's; at A the reference file is `models/_hawkes_reference.py` (loop 463-482) and `intensity_at_events` is at `hawkes_base.py:528`.
