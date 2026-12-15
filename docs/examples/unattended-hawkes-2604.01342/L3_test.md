# L3 test: Massively Parallel Exact Inference for Hawkes Processes (2604.01342)

Run: `work/run_l3.sh full` → `results/20261215T042052Z_full/` (VERDICT.txt, meta.json; wall 1359 s on the container clock; log `logs/l3_full_20261215T042052Z.log`). CPU only (8 cores, 7.7 GB), torch 2.15.0, numpy 2.5.5, numba 0.68.1, python 3.14.10. Rule file sha256 a43e2c13dd2d2f907c1319baa222d09066200704fcaf253e2a5edd3744b20708, approved 2026-12-15T03:48:41Z. All numbers below come from files in `results/20261215T042052Z_full/` (named in the Source column); the VERDICT.txt there applies the rule by script.

**Reused results:** none. Everything is newly computed in this run (C2 was recomputed, not taken from the L2 folder `20261215T035317Z_c2_full`).
**Notes (brief):** Brief "can show / cannot show" lines. C2: can show whether the scan is as accurate as the sequential recurrence against float64 truth up to N=1e5 (5 seeds) and at 1e6 (1 seed); cannot show worst-case bounds, behaviour above 1e6 or on GPU. C1: can show how much of the gap to a Python loop disappears against a compiled loop and the CPU scan-versus-loop ratio; cannot show any GPU speedup. C3: can show whether epoch time doubles per doubling over 2^17..2^20 on CPU and whether memory is flat once batching starts; cannot show A100 numbers, N beyond 2^20, M=2000; one seed is weak. C4 not tested (brief).
**Notes (changes, all allowed by the brief or made before the deciding run):** (1) numpy/numba simulator in place of the library `simulate`; its check against the library (30 library seeds, M=125, 1000 events, horizon 200) was first written with a different stopping rule (first quick run, ratio 1.19, not a deciding run); I then matched the library's convention (it reports T=200 even when it stops at 1000 events): rate ratio 0.96, hub-share ratio 1.01, mean-spoke-share ratio 1.00, passes the 20% limit (`c3/simcheck.json`). The rule's "per-node count agreement" is implemented as hub share and mean spoke share (per-spoke max deviation 22%, reported only; individual spokes have ~40 events). (2) The first quick run (`results/20261215T041649Z_quick`) failed on a wrong data path; fixed; the second quick run is `20261215T041912Z_quick` (smoke only). (3) Strength test for C2 "near the 10x line" is implemented as: the deciding ratio of a cell (3rd largest over seeds of err_B / max(err_C, 1.2e-7)) lies in [5, 20]. (4) Event times are stored as float32 (as the library works in float32); at N=2^20, T≈1.9e5, so times have resolution ~0.016 against a mean gap of ~0.18; this applies to all methods equally.
**Caveat on C2 (inferred):** in my harness the integral term of the NLL (`HawkesIntegratedExcitation`) is the repo's code for both the scan and the repaired sequential function (the sequential file's own integral branch is inconsistent, see `work/CHANGES.md`). So for the mu and alpha gradients the two float32 errors are often identical (ratio 1.00), and the comparison there mostly tests the shared part; the sequential method is a repaired copy, not the authors' baseline.

## C2: Exactness of the likelihood
- **Rule:** as in `L3_rule.md` C2 (approved 2026-12-15T03:48:41Z), word for word:
- **Rule (in order; the first that applies decides):**
  1. If the reference check fails or any N<=10^5 unit is missing (fewer than 5 seeds at any N): **inconclusive**.
  2. Algebraic exactness: if (A) has error > 1e-7 on any quantity in at least 3 of 5 seeds at any N<=10^5: **does not hold** (the float64 scan differs from the exact recurrence by far more than float64 rounding, so it is an approximation). If it has error > 1e-7 in 1 or 2 seeds at some N, with no N having 3 or more: **inconclusive** (possible near-zero-gradient artifact). In both branches the VERDICT file lists every offending entry (quantity, N, seed, index, |x*|, error) before the verdict line; if every offending entry in a "does not hold" has |x*| < 1e-6, the verdict is marked weak (it is not changed).
  3. Rounding comparison: a cell is (N, quantity), 4 N x 5 quantities = 20 cells. A cell is "worse" in a seed if err_B > 10 x max(err_C, 1.2e-7) (the 1.2e-7 floor is float32 epsilon; the factor 10 is a stricter-than-"same order" reading chosen for this audit). A cell **fails** if it is worse in at least 3 of 5 seeds; it is **ok** if worse in at most 1 seed; otherwise it is mixed.
  4. If no cell fails and at most 2 cells are mixed: **holds** (2 is out of 20; mixed cells are listed). If at least 1 cell fails: **does not hold** (the scan is clearly less accurate than the sequential recurrence in float32, which contradicts "exact in practice" in that cell; state which quantities). Otherwise (no failure, 3 or more mixed): **inconclusive**.
  Ties: err_B = err_C is not "worse". The N=10^6 single seed never decides; if it contradicts the verdict at N<=10^5 it is reported in the first line as "1-seed N=10^6 disagrees".
  First line of the C2 VERDICT: the fraction of (N, seed, quantity) units, for B and for C, whose error exceeds the paper's thresholds (intensity 1e-5, gradients 1e-4), so "holds" is not read as reproducing those thresholds (reported only; it does not change the verdict).
  Strength: "holds" is weak if more than half of the cells have err_B within a factor 2 of the 10 x threshold; the verdict file computes and prints this.
- **Amendments:** none
- **Results:** (max over 10 epochs, then max over 5 seeds, vs float64 loop; per-seed values in `c2/errors.csv`)
  | Setting | Paper | Ours | Source file |
  |---|---|---|---|
  | Reference check (float64 loop vs naive float64, N=1e2,1e3) | – | ok (<=1e-9) | VERDICT.txt, c2/errors.csv |
  | (A) scan float64 vs truth, worst over all N<=1e5 and quantities | – | 4.8e-10 (galpha, N=1e4); no entry >1e-7 | VERDICT.txt |
  | (B) scan float32, intensity, N=1e2..1e5 | <1e-5 | 2.3e-7, 2.9e-7, 3.4e-7, 4.3e-7 | VERDICT.txt |
  | (C) sequential float32, intensity | – | 2.7e-7, 3.8e-7, 3.7e-7, 4.7e-7 | VERDICT.txt |
  | (B) scan float32, gamma grad, N=1e2..1e5 | <1e-4 | 3.9e-5, 1.4e-6, 3.3e-7, 7.0e-7 | VERDICT.txt |
  | (C) sequential float32, gamma grad | – | 3.8e-3, 6.1e-4, 5.2e-4, 1.1e-3 | VERDICT.txt |
  | (B) / (C) mu grad, alpha grad at N=1e5 | <1e-4 | 1.4e-3 / 1.4e-3 ; 0.105 / 0.105 (near-zero entries) | VERDICT.txt |
  | Units over the paper's thresholds (80 units) | – | B 30/80, C 43/80 | VERDICT.txt |
  | Rule-3 cells failing / mixed (20 cells) | – | 0 / 0 (largest deciding ratio 1.16; ggamma ratios 0.00-0.02) | VERDICT.txt |
  | N=1e6, 1 seed (scan32 / seq32) | 4.5e-3 nll (paper) | nll 3.1e-8 / 1.1e-6 | VERDICT.txt |
- **Verdict:** holds, in the sense the rule fixes (float64 scan equals the float64 recurrence to <=4.8e-10; float32 scan is never more than 1.16x worse than the sequential float32 error in a decisive way). Strength: not weak by the near-threshold test (0 of 20 cells near the line), but 1 simulator, M=10, 5 seeds, and for mu/alpha gradients the comparison is partly shared code (see caveat). It does not reproduce the paper's absolute thresholds: float32 scan gradient errors exceed 1e-4 in 30 of 80 units (mostly near-zero gradient entries with large relative error), reported only. N=1e6 agrees with the verdict.
- **Kind of problem:** numerics (float32 running sum / relative-error metric): the exactness claim holds algebraically; the stated numeric thresholds are metric-sensitive.
- **Where the claim holds:** float64 scan is exact to rounding for all tested N; float32 scan is at least as accurate as the sequential recurrence (much better for the gamma gradient).
- **Rerun:** `bash papers/2604.01342/work/run_l3.sh quick`

## C1: "By far the most performance efficient"
- **Rule:** as in `L3_rule.md` C1 (approved 2026-12-15T03:48:41Z), word for word:
- **Rule (decided separately for X=b and X=c, by accounting; first that applies decides. Only X=b, the paper's CPU sequential alternative, enters the C1 verdict; X=c is not an alternative the paper compares to):**
  1. If the reference check fails, any N has fewer than 3 repeats for any method, or the 3 repeats of any (method, N) cell differ by more than a factor 1.5 (max/min): **inconclusive** for that X.
  2. **Holds for X** if R_X >= 100 in the cell median at all 4 N and R_X >= 100 in every one of the 3 repeat-pairs (repeat i of X over repeat i of the scan) at N=2^16.
  3. **Does not hold for X** if the cell-median R_X < 100 at N=2^16 and all 3 repeat-pairs at N=2^16 are < 100. (If R_X < 1 the verdict line says "the scan is slower than X on this CPU".)
  4. Otherwise: **inconclusive**.
  Asymmetry (stated): "holds" needs R >= 100 at all 4 N including 2^10 (where the paper says small-N scaling is sublinear) while "does not hold" is judged at 2^16 only, so small N can give inconclusive but not a false fail.
  The C1 verdict line is the verdict for X=b only. X=c gets its own line, labelled "baseline-strength check (not the paper's alternative)", with its outcome; it does not enter the C1 verdict. The words "by far the most performance efficient" are judged only as "R_b >= 100"; ties (R exactly 100) count as holds, per the rule's "at least". The result applies to an 8-core CPU only and says nothing about the A100.
- **Amendments:** none
- **Results:** (ratio R = method time / scan time; cell median of 3 repeats; accounting 1 = epochs 2-4, accounting 2 = all 4 epochs)
  | Setting | Paper | Ours | Source file |
  |---|---|---|---|
  | Reference check N=2^10 (a, b, c vs float64 loop, normwise) | – | all <=6.4e-6 (pass) | c1/refcheck.json |
  | R_b (Python loop / scan), acc. 1, N=2^10, 2^12, 2^14, 2^16 | orders of magnitude (GPU) | 6.5, 13.6, 18.2, 21.8 | VERDICT.txt, c1/t_*.json |
  | R_b acc. 2 | – | 5.5, 12.3, 13.8, 16.0 | VERDICT.txt |
  | R_b repeat pairs at 2^16, acc. 1 | – | 21.8, 21.1, 20.7 | VERDICT.txt |
  | R_c (compiled loop / scan), acc. 1 | – | 0.14, 0.16, 0.14, 0.16 (loop is ~6-7x faster than the scan) | VERDICT.txt |
  | R_c acc. 2 (JIT compile counted) | – | 7.9, 5.0, 1.4, 0.52 | VERDICT.txt |
  | Scan time N=2^16, 8 threads (epochs 2-4) | – | ~0.45-0.55 s; Python loop ~10 s; compiled loop 0.08 s | c1/t_*.json |
  | Repeat spread of the scan at N=4096 | – | 2.82 (acc. 1) / 2.68 (acc. 2), one slow repeat (0.10 s vs 0.035 s) | VERDICT.txt |
- **Verdict:** inconclusive for X=b (and for X=c), by rule 1: the three repeats of the scan cell at N=4096 differ by more than a factor 1.5. Applied as written, no claim verdict. Observation, not a verdict: apart from that cell, R_b at N=2^16 is 21.8 / 21.1 / 20.7 (all < 100), which is what rule 3 would test; the spread condition blocks it, and I did not rerun or reinterpret. Strength: none (inconclusive). The numbers say the CPU scan is about 16-22x faster than the Python loop at 2^16 and about 6-7x slower than a compiled single-thread loop; they do not support "orders of magnitude" on this CPU, but only a GPU test could judge the paper's setting.
- **Kind of problem:** weak_baseline: the Python loop is slow mostly from interpreter overhead; a compiled sequential loop beats the CPU scan (R_c < 1 after warm-up). Not tested: naive, autograd scan, GPU.
- **Where the claim holds:** not shown on this CPU; the ratio vs the Python loop grows with N (6.5 → 21.8) but stays far below 100.
- **Rerun:** `bash papers/2604.01342/work/run_l3.sh quick`

## C3: Linear time scaling and constant memory under batching
- **Rule:** as in `L3_rule.md` C3 (approved 2026-12-15T03:48:41Z), word for word:
- **Rule for (T)** (first that applies decides):
  1. If any of the 4 judged points is missing, or at any judged N the two timed epochs differ by more than 20% (max/min > 1.2): **inconclusive**.
  2. Let r1, r2, r3 be the 3 consecutive ratios and s the least-squares slope of log2(t) on log2(N) over the 4 points. **Holds** if all of r1..r3 are in [1.6, 2.4] and s is in [0.85, 1.15].
  3. **Does not hold** if s is outside [0.7, 1.3] or at least 2 of the 3 ratios are outside [1.4, 2.7].
  4. Otherwise: **inconclusive**.
- **Rule for (Mem)** (first that applies decides): let ρ = RSS(2^20)/RSS(2^17) (both the max RSS of the whole process; N grows 8x).
  0. Cap rule: if the 6 GB cap stopped the point at 2^19 or 2^20 and RSS(2^17) < 3 GB, **does not hold (cap reached)**: the stopped point has RSS >= 6 GB, so rho >= 2 there (for 2^19, rho(2^20) >= rho(2^19) is *inferred* from peak RSS not falling with N). If RSS(2^17) >= 3 GB, the cap case is **inconclusive**.
  1. Otherwise, if either of those points is missing: **inconclusive**.
  2. **Holds** if ρ <= 1.25 (a stricter reading of "constant" than "does not grow in proportion"; the 16 B/event residual at 2^20 is about 17 MB, which this should not exceed by much).
  3. **Does not hold** if ρ >= 2.0 (memory at least doubles over an 8x growth in N, clearly not constant).
  4. Otherwise (1.25 < ρ < 2.0): **inconclusive**. In every case the file also prints the RSS minus baseline and rho_net = (RSS(2^20) - baseline) / (RSS(2^17) - baseline) next to rho (rho_net is reported only).
  Ties: ρ exactly at a limit goes to the lower-numbered branch that contains it (1.25 holds, 2.0 does not hold). The verdict is on this CPU, one seed, and N<=2^20; both parts say so in the first line, and a "holds" is weak because of 1 seed.
- **Amendments:** none
- **Results:** (M=125, batch 2^16, mean of 2 timed epochs; one data seed)
  | Setting | Paper | Ours | Source file |
  |---|---|---|---|
  | Simulator check vs library | – | pass (ratios 0.96 / 1.01 / 1.00) | c3/simcheck.json |
  | Epoch time 2^17, 2^18, 2^19, 2^20 (s) | doubling per doubling | 0.951, 1.743, 3.454, 6.784 | c3/M125_N*.json, VERDICT.txt |
  | Ratios r1, r2, r3; slope s | ~2 | 1.832, 1.982, 1.964; s = 0.949 | VERDICT.txt |
  | Epoch spread (max/min of 2 epochs) | – | 1.00-1.03 | VERDICT.txt |
  | Max RSS 2^17 / 2^20 (GB); rho | constant | 1.299 / 1.334; rho = 1.027 (rho_net 1.041) | c3/M125_N*.json, VERDICT.txt |
  | Unbatched region ratios (reported) 2^15, 2^16 | – | 2.20, 2.26 (RSS 0.99, 1.31 GB) | VERDICT.txt |
  | M=500, N=2^14, 2^15, 2^16 (reported) | – | 0.34, 1.00, 4.42 s (ratios 2.9, 4.4; RSS 1.29, 1.80, 2.66 GB, unbatched) | VERDICT.txt |
- **Verdict:** (T) holds, (Mem) holds, both on this CPU, one data seed, N<=2^20, region 2^17..2^20 only; weak because of 1 seed and 4 points (the margin is comfortable: ratios 1.83-1.98 vs limits 1.6-2.4; slope 0.95 vs 0.85-1.15; rho 1.03 vs 1.25). "Arbitrary N" and the A100 figures are not tested.
- **Kind of problem:** hardware_dependence: the log N factor and the O(N) residual (16 B/event) are not visible up to 2^20 (RSS grows 35 MB over 8x N); outside the batched region (N<=2^16, and M=500) time and memory grow faster than linear.
- **Where the claim holds:** batched region 2^17..2^20 at M=125 on CPU.
- **Rerun:** `bash papers/2604.01342/work/run_l3.sh quick`
