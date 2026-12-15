# L3 test: Layerwise LQR for Geometry-Aware Optimization of Deep Networks (2605.04230)

Run: `L3_test, unattended, fresh, 2026-12-15T16:51:13Z` (`logs/env_20261215T163649Z_L3_test.txt`). Scope: the brief's
only `[x]` L3 claim, **C1-holdout**. Every number below was computed in this run. No earlier result was reused (see
Notes).

## C1-holdout: Table 1's CIFAR-100 SGDM gain, measured on data the LLQR search never saw
- **Rule:** as in `L3_rule.md` C1-holdout (approved 2026-12-15T16:47:10Z, sha256
  `c07f01d2f4956fda3b72dde9994ad21d1dcd71451afb3d4d96d8408086a0fcfe`, "auto-reviewed" in `approvals/2605.04230.txt`;
  the sha256 of `L3_rule.md` is unchanged after this run). Rule line, quoted: "Part A decides the verdict. Part B is
  judged and reported beside it." The full rule, word for word (`L3_rule.md` lines 144-196):

> - **Rule:** Part A decides the verdict. Part B is judged and reported beside it. In each part, conditions are checked
>   in the order written, and the first that applies decides.
>   - **Part A (sign: does LLQR beat SGDM on held-out data at the final evaluation?)**
>     1. **Inconclusive (invalid test)** if any of the following holds:
>        - fewer than 4 complete pairs (a run is complete when its log has `Training complete!` and both after-loop
>          accuracies);
>        - any of R-a, R-b, R-c, R-d fails;
>        - any run's printed config differs from the Settings values above.
>        A run that diverges or collapses (`nan` loss, or after-loop held-out accuracy below 50%) is **not** grounds
>        for inconclusive. It stays in, counted as it scored, and is named in the verdict (the brief forbids dropping
>        a finished seed).
>     2. **Inconclusive (ties)** if ties ≥ 3 of 5 pairs (≥ 2 of 4).
>     3. **Holds** if the lower end of I is > 0 **and** wins ≥ losses. Example: with n = 5, ≥ 3 wins out of the
>        non-tied pairs, or 2-2 with one tie.
>     4. **Does not hold** if the upper end of I is < 0 **and** losses ≥ wins (SGDM ahead on held-out data: evidence
>        against the claim).
>     5. **Inconclusive** otherwise. The verdict says which way G points and that the interval includes 0. This
>        includes the case where I excludes 0 but the win/loss count points the other way.
>   - **Strength of Part A** (stated in the verdict): a "holds" or "does not hold" is **weak** if the end of I nearest
>     0 is within 0.2 pp of 0. It is also weak if the seed-only interval (`G ± t · SE_seed`) gives a different Part A
>     outcome from the full one. Otherwise it is **moderate**. With n ≤ 5 init-only seeds and one held-out sample,
>     nothing here is called strong.
>   - **Part B (size: is the held-out gain compatible with Table 1's +0.99 ± 0.24 pp?)** The reference is itself an
>     estimate with SE 0.24 (App. E, e.g. tex 2478), so Part B is decided on the difference:
>     `D = G − 0.99`, `SE_B = √(SE² + 0.24²)`, `I_B = D ± t_{0.95,n−1} · SE_B`, with the same t as I. Checked in order:
>     1. **Not judged** if Part A is inconclusive under conditions A1 or A2.
>     2. **Consistent with +0.99** if I_B contains 0 (an end exactly at 0 counts as containing it).
>     3. **Smaller than Table 1** if the upper end of I_B is < 0.
>     4. **Larger than Table 1** if the lower end of I_B is > 0.
> 
>     Reachability (*inferred*, at SE ≈ 0.3 pp, n = 5): SE_B ≈ 0.38, so "smaller" needs G ≲ 0.17 pp and "larger" needs
>     G ≳ 1.81 pp. Both can be reached.
>     Reported, not judged: the point-value comparison of I against 0.99 (whether I contains 0.99, or lies below or above
>     it). Part B does not adjust for the 45k-vs-50k training-size difference. That difference is expected to lower
>     both arms, and its effect on the gap is unknown. A "smaller" outcome says the held-out gain at 45k is below Table
>     1's gain beyond both sources of error. It does not say on its own whether the cause is selection or training size.
>   - **Counts and reachability (checklist item 4):**
>     - With 5 pairs, every branch can be reached. A1 needs one bad run or check; A2 needs 3 exact-zero pairs; A3/A4 need
>       |G| > 2.132·SE together with the win/loss condition, which 5-0, 4-1 or 3-2 splits can all meet.
>     - At L2-like noise (SE_seed ≈ 0.21 pp, plus SE_img ≈ 0.1-0.2 pp, *inferred*, not measured), SE ≈ 0.25-0.3 pp.
>       Then "holds" needs G ≳ 0.55-0.65 pp, and "does not hold" needs G ≲ −0.55 to −0.65 pp. A held-out gain between
>       about −0.6 and +0.6 pp gives "inconclusive". This matches the brief's "cannot show": it separates ~1 pp from ~0,
>       not 1.0 from 0.6.
>     - With 4 pairs, t = 2.353 and the bands widen by about 10%.
>   - **Verdict file:** `VERDICT.txt` has exactly this first line:
>     `C1-holdout: <holds | does not hold | inconclusive> (<weak|moderate>) on held-out train[45000:], final eval
>     (pinned = paper-era code, held-out copy); size vs +0.99: <consistent | smaller | larger | not judged>; 'small'
>     and 'consistent' are not tested; the overhead part is not tested.`
>     The file then gives G, I, SE_seed, SE_img, n, wins/losses/ties, every `g_s`, D, SE_B, I_B, and the point-value
>     comparison of I with 0.99 (reported only).
>   - **Scope of the verdict (checklist item 5):** it generalizes to this 45k/5k split of CIFAR-100 under the authors'
>     config, over init seeds and over images drawn like the held-out 5,000. It does **not** generalize over other
>     splits, data orders (fixed, seed 0), training at 50k, or other Table 1 cells.

- **Amendments:** none. `L3_rule.md` has no amendments. Its "Revisions" entry (draft round 1) was made before approval.
- **Results** (all newly computed; final = the after-loop evaluation of the state after 70,312 updates; ± is SE over
  the 5 init seeds):

  | Setting | Paper | Ours | Source file |
  |---|---|---|---|
  | **Held-out gap G** (LLQR − SGDM, `train[45000:]`, 5,000 images, final, 5 pairs) | +0.99 ± 0.24 (Table 1, on `test`; App. E) | **+0.792 pp**; I = [+0.202, +1.382] (90%, t = 2.132); SE 0.277 (SE_seed 0.155, SE_img 0.229) | `results/20261215T173159Z_full/VERDICT.txt`, `analysis.json` |
  | Wins / losses / ties (held-out) | – | 5 / 0 / 0 | same |
  | g_s per pair, s0…s4 (held-out) | – | +0.74, +1.32, +0.88, +0.64, +0.38 | same; logs `results/20261215T173159Z_full/logs/full_*_s*_20261215T173304Z.log` |
  | Part B: D = G − 0.99, SE_B, I_B | – | D −0.198, SE_B 0.366, I_B = [−0.979, +0.583] → contains 0 | `VERDICT.txt` |
  | Point-value comparison (reported only) | 0.99 | I contains 0.99 | `VERDICT.txt` |
  | Test-set gap at 45k, same models (reported) | +0.99 | +0.712, interval [+0.170, +1.254]; per pair +0.76, +0.85, +0.78, +1.19, −0.02 | `VERDICT.txt` |
  | L2 test-set gap at 50k (for reference, L2) | +0.99 | +0.58 ± 0.21 | `results/c1/c1_summary.json` (L2) |
  | Selection effect Δ = g − g' (reported) | – | mean +0.080, interval [−0.629, +0.789] → **not resolved**; per pair −0.02, +0.47, +0.10, −0.55, +0.40 | `VERDICT.txt` |
  | LLQR held-out / test accuracy | 79.96 (test, 50k) | 79.16 ± 0.15 / 78.82 ± 0.13 | `VERDICT.txt` |
  | SGDM held-out / test accuracy | 78.97 (test, 50k) | 78.37 ± 0.17 / 78.11 ± 0.10 | `VERDICT.txt` |
  | Held-out gap at last periodic eval (step 70,000) | – | mean +0.824 (+0.98, +1.40, +0.64, +0.62, +0.48) | `VERDICT.txt` |
  | Held-out gap, best of 35 periodic evals (reported only) | – | mean +0.868 | `VERDICT.txt` |
  | Checks R-a, R-b, R-c, R-d, printed config | – | all pass (full and quick) | `VERDICT.txt` of `results/20261215T173159Z_full/` and `results/20261215T172739Z_quick/` |

  Per-run after-loop accuracies (%) (`analysis.json`, `runs.*.final`):

  | init_key | LLQR held-out | SGDM held-out | g_s | LLQR test | SGDM test | g'_s |
  |---|---|---|---|---|---|---|
  | 0 | 79.28 | 78.54 | +0.74 | 78.83 | 78.07 | +0.76 |
  | 1 | 79.08 | 77.76 | +1.32 | 78.74 | 77.89 | +0.85 |
  | 2 | 79.66 | 78.78 | +0.88 | 79.02 | 78.24 | +0.78 |
  | 3 | 79.04 | 78.40 | +0.64 | 79.12 | 77.93 | +1.19 |
  | 4 | 78.74 | 78.36 | +0.38 | 78.40 | 78.42 | −0.02 |

- **Verdict:** **holds (moderate)**, as `VERDICT.txt` line 1 states: "C1-holdout: holds (moderate) on held-out
  train[45000:], final eval (pinned = paper-era code, held-out copy); size vs +0.99: consistent; 'small' and
  'consistent' are not tested; the overhead part is not tested."
  - Part A, branch A3: the lower end of I is +0.202 > 0 and the wins are 5 ≥ 0 losses. LLQR beat SGDM on held-out
    images in all 5 pairs.
  - **How strong:** "moderate" only just. The rule calls a result weak if the end of I nearest 0 is within 0.2 pp of 0,
    and that end is +0.2018 pp: it misses "weak" by **0.002 pp**. One held-out image scored differently in one run moves
    G by 0.004 pp, so this sits on the weak/moderate boundary. The seed-only interval [+0.461, +1.123] also gives
    "holds", so the second "weak" condition does not apply. In plain terms: clear evidence that the sign holds on
    unseen data, but the lower bound is only about 0.2 pp. I recomputed G, SE and I from the per-image CSVs with a
    separate script and got the same values (G 0.792, I [0.2018, 1.3822]).
  - Part B: **consistent with +0.99**. I_B = [−0.979, +0.583] contains 0. This is a weak statement: the interval is
    wide, about ±0.8 pp, so it would also be consistent with a gain of about 0.3 pp. The brief's "cannot show" says the
    test cannot separate 1.0 from 0.6.
- **Kind of problem:** `data_leakage` / `unequal_tuning` (the hypothesis) is **not supported**. On 5,000 images the
  authors' search never saw, the gain is +0.79 pp, still positive in every pair. On the same models the test-set gain is
  +0.71, so the held-out gain is not smaller than the test gain (Δ = +0.08, not resolved). This test found no sign that
  Table 1's gain is an artifact of selection on the test set. It cannot rule out a selection effect smaller than about
  0.6 pp: the Δ interval is [−0.63, +0.79].
- **Where the claim holds:** ResNet-18 / CIFAR-100, the authors' config (E-KFAC, NGD, the swept knobs as reported),
  trained on `train[:45000]`, final evaluation, init seeds 0-4, one fixed shuffle stream (seed 0). It holds on the
  5,000-image held-out split (5/5 pairs). It holds as a direction on `test` too (4/5 pairs positive, s4 −0.02). Not
  covered: other splits, training on all 50k, other Table 1 cells, other optimizers. "Small", "consistent" and the
  overhead are not tested.
- **Rerun:** `INSTANCE=<id> bash papers/2605.04230/work/run_l3.sh quick` (then `full`), with an 8x H100 Lor
  instance started by `compute/lor-guard.sh`. To re-apply the rule to the copied-back files only:
  `bash papers/2605.04230/work/run_l3.sh analyze full papers/2605.04230/results/20261215T173159Z_full`. A laptop cannot
  run the test (200 epochs of ResNet-18 ×10, JAX CUDA).

## Notes
**Brief's can/cannot show lines for C1-holdout** (copied):
- *can show:* "whether LLQR still beats SGDM, at the final epoch, on data the hyperparameter search never touched, and
  whether the gap shrinks relative to the test-set gap on the same models (a direct size of any selection effect)."
- *cannot show:* "a held-out gap precisely: on 5,000 images the paired gap carries roughly ±0.3-0.6 pp of evaluation
  noise on top of seed noise (*inferred*), so it can separate "about 1 pp" from "about 0", not 1.0 from 0.6; results
  at 50k train size (45k gives somewhat lower accuracy for both arms)."
  Measured: SE_img 0.229 pp and SE 0.277 pp, inside the brief's range.

**Setup**
- **Hardware:** Lor GPU instance `1790d78e-a206-4e4d-ae13-9bdeaed9dcab` (`pa-2605-l3`), asia-south-1, preemptible,
  **8x NVIDIA H100 80GB HBM3**, driver 580.196.07 (nvidia-smi CUDA 13.0), 1.8 TB RAM
  (`logs/l3_setup_20261215T175709Z/hardware_lor_20261215T172716Z.txt`). Image `ghcr.io/skhabiri/paper-audit@sha256:61f453ca…`
  (v0.8, as L2). It was started with `compute/lor-guard.sh … --hours 1.25` (worst case $20, then committed $22.27, cap
  $45; `logs/lor_create_20261215T170750Z.log`). Approved 17:08Z, running 17:12Z, stopped 17:57:32Z after the copy-back
  (Mac clock). Preemptions: 0. **Cost: $12.19** (6.09 GPU-h; `logs/lor_usage_20261215T175748Z.txt`). Paper total
  (guard `spend`): **$34.47** of the $45 cap.
- **Environment:** the same `work/pyproject.toml` / `work/uv.lock` as L2 (uv.lock sha256 `224b988d…`), synced with
  `uv sync --frozen` on the node: Python 3.11.18, jax/jaxlib 0.5.3 + jax-cuda12-plugin 0.5.3, flax 0.10.6, optax 0.2.6,
  numpy 2.3.4, tensorflow 2.20.0, tensorflow-datasets 4.9.9 (`results/20261215T173159Z_full/meta.json`).
- **Code:** pinned d2c62b3 (= paper-era) as the changed copy `work/code_holdout/`. Diff: `work/code_holdout.diff`. Note:
  `work/code_holdout_NOTE.md`. `code/` was not edited. R-d checks the diff hunk by hunk against the rule's allowed list
  and passed. A deliberate stray edit was caught by the same check and then reverted.
- **Data:** `cifar-100-binary.tar.gz` downloaded on this Mac (`logs/l3_mac_download_*.log`), sha256 `58a81ae1…`
  (= L2's). It was shipped to the node and checked there (sha256 equal, `logs/l3_node_data_*.log`). It was staged in
  TFDS's `downloads/` with its `.INFO` file (`work/tfds_stage.py`), and TFDS prepared `cifar100/3.0.2` with **no
  download**. Splits: train 50,000, test 10,000, `train[:45000]` 45,000, `train[45000:]` 5,000
  (`logs/l3_setup_20261215T175709Z/setup_20261215T172639Z.log`).
  - The prepared tfrecords' sha256 (`730ae776…` train, `fd83c4b1…` test) differ from L2's (`a5f65de7…`, `b9b81aa2…`)
    and from a Mac preparation. The bytes differ, but the content and order checked here do not: the held-out and
    test files list the same images in the same order on the Mac and on the node. Every run's files also pass R-b
    against the independent reader of the binary tarball.
- **Wrappers:** `work/run_l3.sh` (entry), `work/l3_analyze.py` (checks and rule), `work/l3_meta.py`,
  `work/tfds_stage.py`. `work/mac_env/` is a CPU-only uv env on the Mac for code-path checks only. It produced no
  result.

**Runs (in order, with logs):**
1. Mac CPU code-path check of the held-out copy (SGDM, `total_epochs=0`; not a result): after-loop block, files, 0
   label mismatches. R-b/R-c/R-d passed on its output (`logs/l3_mac_codepath_check_*.log`).
2. First `run_l3.sh quick` **failed before anything ran**. The single 165 MB bundle (code + data) upload stopped after
   about 10 min with "The SSH channel closed unexpectedly." (`logs/l3_runsh_quick_20261215T171220Z.log`; empty
   `results/20261215T171220Z_quick/`, with a `meta.json` saying so). I then shipped code (0.6 MB, 17 s) and data
   separately, the data as 14 parallel 12 MB chunks (168 s), reassembled and sha256-checked on the node. `run_l3.sh`
   now does this.
3. `run_l3.sh quick` (smoke): LLQR s0 (GPU 0) and SGDM s0 (GPU 5) together, `total_epochs=3 lr_scheduler.t_max=3
   test_eval_freq=500`, on `train[:45000]`. All checks passed. Sizes 45,000 / 5,000 / 10,000 and total_steps 1,055;
   3 refits; per-image files and 45,000 hash rows (`results/20261215T172739Z_quick/VERDICT.txt`). Nothing judged.
4. `run_l3.sh full`: the 10-run wave, 17:33:06Z → all 10 finished by about 17:55Z (node clock), all exit 0 on the
   first try, none retried (`results/20261215T173159Z_full/`).

**Changes the brief allows without asking, used here:**
- `jax[cuda12]` pip wheels (same lock as L2).
- Data shipped from the Mac (above).
- Smoke, then the step rule. From the smoke, LLQR ran at 0.0151 s/step: 70,312 steps + 140 refits × 0.5 s + 35
  evals × ~4 s + compile ≈ 0.37 h. For shared SGDM I used L2's measured 1,506 s × 45/50 ≈ 0.38 h, because a smoke with
  one SGDM process cannot measure GPU sharing. max(T, S) + 0.25 h ≈ 0.63 h, against about 0.85 h left on the instance
  at 17:32Z, so the full 10-run wave ran.
- L2's layout (LLQR s0-s4 alone on GPUs 0-4; SGDM s0 alone on GPU 5; s1+s3 on GPU 6, s2+s4 on GPU 7 at
  `XLA_PYTHON_CLIENT_MEM_FRACTION=0.45`); `aim init` per run.
- Memory before parallelism: the smoke's peak RSS was 9.0 GB (LLQR) and 6.7 GB (SGDM). In the wave, LLQR peaked at
  9.5-9.6 GB and SGDM at 6.3-7.1 GB. Node memory used was about 88 GB of 1.8 TB. No OOM.

**Divergence and stability:** every LLQR run did 141 refits (the expected count, steps 0-70,000). There were no `nan`
loss lines and no collapsed run (`VERDICT.txt`).

**Timing (observation; C1-time is out of scope):** train time from `run.py`'s timer, runs alone on a GPU: LLQR
1,194-1,250 s (mean 1,218) vs SGDM s0 1,005 s, ratio **×1.21**. L2 measured ×1.18; the paper reports ×1.32 on an L40S.
Shared SGDM runs took 1,194-1,204 s. During the run, GPU 7 (s2+s4) lagged GPU 6 at first but finished at about the
same time.

**Advisory points from `data_check.md`, handled without changing the rule:**
- D1.1: the two arms share one shuffle stream, but LLQR's refits use batches from it, so the update batches differ.
  This changes no count.
- D1.2: image i = row i. The hash column is identical row by row across all 10 runs for both sets (`VERDICT.txt`,
  "row order identical across runs").
- D1.3: the 10,000 test size is printed by the after-loop block (R-a used it).
- D1.4: no effect (5/0/0).

**Reported, not judged (R-b):** 14 pixel hashes occur more than once in `train.bin` and 2 in `test.bin`. 2 hashes occur
in both the held-out and the `train[:45000]` files (duplicates inside `train.bin`). 10 test images have pixel twins in
`train.bin`.

**Clocks:** no `logs/host_clock.txt` exists. Status lines, instance and copy-back times come from the Mac clock. Run
times come from the node's container clock.

**Reuse:** none. No result folder from before this fresh start was used as a result: `results/c1/` (L2) appears only
as the cited L2 reference number +0.58 ± 0.21. L2's `work/` scripts were reused as code templates (`parse_logs.py` to
read smoke timings). New result folders, each with `meta.json`: `results/20261215T171220Z_quick/` (failed, empty),
`results/20261215T172739Z_quick/` and `results/20261215T173159Z_full/`.

**Earlier levels:** this result does not change L2's conclusion. L2 found a positive but smaller test-set gain at 50k
(+0.58 ± 0.21). Here the test-set gain at 45k is +0.71 and the held-out gain is +0.79, both positive and both
consistent with Table 1's +0.99 within their wide intervals.
