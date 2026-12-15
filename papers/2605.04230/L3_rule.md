# L3 rule: Layerwise LQR for Geometry-Aware Optimization of Deep Networks (2605.04230)
Drafted 2026-12-15 by the agent. Approve with ./audit.sh 2605.04230 --approve rule. Changes after approval are dated
amendments at the end of this file and need a new approval before the run they affect.
Drafted after L2 (not blind)

Revisions:
- 2026-12-15 (draft round 1, answering `rule_review.md` R1.1-R1.5): R-b now compares pixel-hash/fine-label multisets
  and no longer depends on order (R1.1, R1.4). The per-image file also records a pixel hash, and a hash dump of
  `train[:45000]` is added (R1.1). Part B is now decided on `D = G − 0.99` with the paper's SE 0.24 included, and the
  point-value comparison is reported only (R1.2). R-d lists the allowed hunks (R1.3). R-c requires exact row counts
  (R1.5). The after-loop block now goes after `run.py:965`, not after `run.py:963`: the last `Training complete!` print is at 965.

The drafter has read `L2_reproduce.md`: with the paper config on the full 50k train set, the paired test-set gain was
**+0.58 ± 0.21 pp** (final evaluation, 5 init seeds, 4/5 positive; `results/c1/c1_summary.json`). The held-out test
below has not been run, and no held-out number exists yet. The thresholds below are fixed by the paper's numbers and
standard intervals, not by L2's gain. L2's result was used in one place only: the reachability note under **Counts**.

The brief lists one L3 claim: **C1-holdout**. C1-equal-time and C1-baseline-tuning are `[ ]` (left out), and C2-C5 are
out of scope. They get no rule here.

## C1-holdout: Table 1's CIFAR-100 SGDM gain, measured on data the LLQR search never saw
- **Claim (quote):** "Overall, LLQR adds only a modest training-time overhead while yielding small but consistent
  final-performance gains (Table~\ref{tab:cifar-performance})." (Sec. 6.2, tex 858). Table 1, CIFAR-100 / SGDM /
  Top-1 Acc.: Base "$78.97{\scriptscriptstyle \,\pm\, 0.22}$", E-KFAC NGD
  "$\mathbf{79.96}{\scriptscriptstyle \,\pm\, 0.10}$" (Table 1, tex 812-819). The gain as the paper states it:
  "$+0.99\pm0.24$" over SGDM at the nominal setting (App. E, Tables 6-8, e.g. tex 2478). ± is "the standard error"
  (Table 1 caption).
- **What the claim bounds:**
  - **(A) Sign.** "final-performance gains": at the **final** evaluation, LLQR (E-KFAC, NGD) on top of SGDM has a
    higher top-1 accuracy than SGDM alone. The claim does not say "on the test set specifically". The gain is
    presented as a property of the method, so it should appear on any held-out sample from the same distribution.
  - **(B) Size.** Table 1 puts the gain at +0.99 pp (79.96 − 78.97), with SE 0.24 (App. E).
  - **Not bounded, not tested:**
    - "modest training-time overhead": this is C1-time, which the brief leaves out.
    - "small": a size word. **The size is not judged against "small"; 'small' is not tested.** Part (B) tests
      Table 1's number, not the word.
    - "consistent": in Sec. 6.2 it refers to gains across Table 1's settings (optimizers, datasets, *inferred* from
      "(Table~\ref{tab:cifar-performance})"). This test covers one cell. **'consistent' is not tested.**
    - Absolute accuracies (79.96 / 78.97). With 45k training images both arms are expected to score lower, so
      absolute values are reported only.
- **Hypothesis:** `data_leakage` and, through it, `unequal_tuning`.
  - CIFAR-100 has no validation split in the code: training uses TFDS `train` and every evaluation uses TFDS `test`
    (`code/lqr_optimizer/_src/utils/utils.py:971`; `code/run.py:841`).
  - LLQR's five knobs were swept on this exact setting, and the reported value is the best cell of every sweep
    (App. E, Tables 6-8; L0, L1). So Table 1's LLQR number is the argmax of a test-set search over LLQR settings,
    while SGDM got one config.
  - Part of the +0.99 pp may therefore be selection on the test set's own noise. If so, the gain measured on images
    the search never touched (`train[45000:]`) will be smaller than on `test` for the same trained models, or absent.
- **Test:**
  - **Runs.** Train both arms of L2's paper config on `train[:45000]`. Per run:
    - Every 2,000 steps, evaluate on the held-out `train[45000:]` (5,000 images).
    - After the loop, evaluate the final weights once on the held-out set and once on `test` (10,000 images).
    - No knob is re-selected.
  - **Code changes.** They live in a changed copy, `work/code_holdout/`, with `work/code_holdout.diff` and a note:
    - The split strings at `utils.py:971`: training `train[:45000]`; periodic evaluation `train[45000:]`. The
      after-loop test evaluation uses `test`.
    - An after-loop evaluation added after the training loop (after `run.py:965`). It prints the held-out and test
      accuracy of the final state and writes, per run, a per-image file with one row per image, for the 5,000 held-out
      and 10,000 test images in the eval loader's order. Each row holds the position, the fine label, a 0/1 correct
      flag and `hash`. `hash` is the sha256 of the image's raw uint8 pixels in HWC order (32×32×3 = 3,072 bytes).
      It is taken before normalization from a second, unshuffled `tfds.load` of the same split string with
      `as_supervised=True`, iterated in order.
    - The same block writes, once per run, a hash file for TFDS `train[:45000]`: 45,000 rows of fine label and
      `hash`, made the same way.
    - The per-image and hash output is part of the "final evaluation after the loop" the brief allows. It changes no
      training computation.
  - **Budget (checklist items 7-8).** Both arms get the same allotted budget: 200 epochs = 70,312 updates on the same
    45k images. Neither arm can stop early, so the allotted budget is also the budget spent. Cost is not judged:
    LLQR's extra refit minibatches and wall-clock are C1-equal-time, which the brief leaves out.
  - **Final state.** total_steps = int(351.5625 × 200) + 1 = 70,313 (`utils.py:738`). The loop runs steps 0-70,312
    (`run.py:673`), and updates while `step < total_steps − 1` (`run.py:54`). So the final state is after **70,312
    updates**. The periodic held-out evaluations are at steps 2,000, 4,000, …, 70,000 (`run.py:49`): **35 points**.
    The last 312 updates are covered only by the after-loop evaluation.
  - **Evaluation coverage.** The eval loader batches without `drop_remainder` (`utils.py:1069`), and
    `compute_accuracy_and_loss` stops at `seen >= num_samples` (`utils.py:1171-1191`). So each pass covers exactly
    5,000 held-out images (39 × 128 + 8) or 10,000 test images (78 × 128 + 16), each once.
  - **Reference.** The quantity is a difference between two arms run through the same code, so there is no external
    "exact" target. The reference is the held-out evaluation itself, checked four ways:
    - **R-a.** The printed sizes are 45,000 / 5,000 / 10,000, and the printed total steps are 70,313. Sizes come from
      `info["ds_size"]` (`utils.py:1031-1033`) and `run.py:272, 316-322`. If they are not printed, the changed copy
      prints them.
    - **R-b (content, not order).** TFDS shuffles CIFAR records by key hash when it builds the dataset. Its CIFAR
      builder does not set `disable_shuffling`, and `_generate_examples` yields `index, record` (TFDS
      `image_classification/cifar.py`, checked copy in `work/data_check/tfds_cifar.py`, lines 111-134). So TFDS order
      is not `train.bin` order, and R-b does not use order. An independent reader on the Mac that does not use TFDS
      reads `train.bin` and `test.bin` from the sha256-checked `cifar-100-binary.tar.gz` (`58a81ae1…`). Each record
      is `<coarse label byte><fine label byte><3,072 pixel bytes, CHW>`. For each record the reader takes the
      **fine** label (byte 1) and the sha256 of the pixel bytes reshaped (3,32,32) → transposed to (32,32,3) HWC. TFDS's
      `as_supervised` label is the fine `label` (`tfds_cifar.py:152`). R-b passes for a run only if all of these hold:
      1. **Alignment:** at every position of each per-image file, the label from the hash pass equals the label the
         evaluation pass recorded.
      2. **Train side:** the multiset of (hash, fine label) pairs over the held-out per-image file (5,000 rows) plus
         the `train[:45000]` hash file (45,000 rows) equals the multiset over the 50,000 `train.bin` records. This
         makes every held-out image a `train.bin` image with the same fine label. It also makes the two parts use each
         `train.bin` record exactly once, so they are disjoint except for images that occur more than once in
         `train.bin` itself.
      3. **Test side:** the multiset of (hash, fine label) pairs over the test per-image file equals the multiset over
         the 10,000 `test.bin` records.
      Reported, not judged: the number of hashes that occur more than once in `train.bin`, in `test.bin`, and in both
      the held-out and the `train[:45000]` files.
    - **R-c.** Each per-image file has exactly 5,000 (held-out) or 10,000 (test) rows, and the `train[:45000]` hash
      file has exactly 45,000. For each run and each set, the mean of the per-image correct flags equals the printed
      after-loop accuracy to within 0.01 pp.
    - **R-d.** `work/code_holdout.diff` against pinned `code/` may contain only these hunks. Any other changed,
      added or removed line fails R-d:
      - `lqr_optimizer/_src/utils/utils.py:971`: only the `split=` argument expression. It may read a split string
        passed in through one new keyword argument of `prepare_dataloader` (signature at `utils.py:803`). That
        argument must default to the pinned behaviour.
      - `run.py`, the `prepare_dataloader` calls at `run.py:249`, `259` and `270`: only passing that keyword argument.
      - `run.py`: one added block of prints right after `run.py:322` (sizes and total steps, for R-a).
      - `run.py`: one added block after `run.py:965` (after-loop evaluation, per-image and hash files).
- **Code:** pinned d2c62b344ff067fc0e4f6d10f389d1d7e0f6e246, which the brief and L1 give as also the paper-era commit
  ("paper-era: same as pinned"). It is run as the changed copy above (split and evaluation only). One commit decides
  the verdict, so there is no second version to report. The verdict line says "(pinned = paper-era code, held-out
  copy)".
- **Settings:** the brief's C1-holdout line:
  - Arms:
    - LLQR: `experiment=resnet18-cifar100 sam_mode=null use_preconditioner=true block_structure=e-kfac
      divergence=ngd ema_decay=0.95 precond_steps=25 precond_lr=0.005 update_preconditioner_every=500
      warm_start_precond=false weight_decay=1e-3 init_key=<s>`.
    - SGDM: `experiment=resnet18-cifar100 sam_mode=null use_preconditioner=false block_structure=diagonal
      weight_decay=1e-3 init_key=<s>`.
  - 200 epochs, `t_max` 200, `init_key` 0-4, paired by `init_key`.
  - One Lor 8× H100 node, L2's layout: LLQR alone on GPUs 0-4; SGDM s0 alone on GPU 5; s1+s3 on GPU 6; s2+s4 on GPU 7.
  - **Expected units:** 10 runs = **5 pairs**. The brief's step rule may drop seed 4 of both arms: then 8 runs =
    4 pairs.
- **Definitions** (all from files the test writes):
  - `h_{a,s}` is the after-loop held-out accuracy (%) of arm a, seed s. `t_{a,s}` is the after-loop test accuracy.
    Both come from the after-loop lines and the per-image files.
  - Per-pair held-out gap: `g_s = h_{LLQR,s} − h_{SGDM,s}`. Test gap: `g'_s = t_{LLQR,s} − t_{SGDM,s}`.
  - n is the number of complete pairs. `G = mean_s g_s`.
  - Seed SE: `SE_seed = sd(g_s)/√n`.
  - Image SE: per held-out image i, `d_i = mean_s (c_{LLQR,s,i} − c_{SGDM,s,i}) × 100`, with c the 0/1 flag.
    `SE_img = sd(d_i)/√5000`.
  - `SE = √(SE_seed² + SE_img²)`.
  - **Interval:** `I = G ± t_{0.95, n−1} · SE`: a two-sided 90% interval, equivalently one-sided 95% each way, since
    the claim is directional. t = 2.132 for n = 5 and 2.353 for n = 4.
  - **Why both SE terms.** All pairs share one held-out set, one data order (shuffle seed 0, `utils.py:1036`) and one
    split, so seeds are not independent with respect to the held-out sample (checklist item 5). The image term
    covers the shared 5,000-image sample. Adding the two terms counts some noise twice (seed noise is also inside
    `d_i`), which makes the interval wider. It is conservative: it makes "holds" and "does not hold" both harder.
  - **Ties:** accuracies are counts out of 5,000, so `g_s` moves in steps of 0.02 pp. A pair with `g_s = 0` exactly
    is a tie and counts for neither side. Wins = pairs with `g_s > 0`, losses = pairs with `g_s < 0`.
- **Rule:** Part A decides the verdict. Part B is judged and reported beside it. In each part, conditions are checked
  in the order written, and the first that applies decides.
  - **Part A (sign: does LLQR beat SGDM on held-out data at the final evaluation?)**
    1. **Inconclusive (invalid test)** if any of the following holds:
       - fewer than 4 complete pairs (a run is complete when its log has `Training complete!` and both after-loop
         accuracies);
       - any of R-a, R-b, R-c, R-d fails;
       - any run's printed config differs from the Settings values above.
       A run that diverges or collapses (`nan` loss, or after-loop held-out accuracy below 50%) is **not** grounds
       for inconclusive. It stays in, counted as it scored, and is named in the verdict (the brief forbids dropping
       a finished seed).
    2. **Inconclusive (ties)** if ties ≥ 3 of 5 pairs (≥ 2 of 4).
    3. **Holds** if the lower end of I is > 0 **and** wins ≥ losses. Example: with n = 5, ≥ 3 wins out of the
       non-tied pairs, or 2-2 with one tie.
    4. **Does not hold** if the upper end of I is < 0 **and** losses ≥ wins (SGDM ahead on held-out data: evidence
       against the claim).
    5. **Inconclusive** otherwise. The verdict says which way G points and that the interval includes 0. This
       includes the case where I excludes 0 but the win/loss count points the other way.
  - **Strength of Part A** (stated in the verdict): a "holds" or "does not hold" is **weak** if the end of I nearest
    0 is within 0.2 pp of 0. It is also weak if the seed-only interval (`G ± t · SE_seed`) gives a different Part A
    outcome from the full one. Otherwise it is **moderate**. With n ≤ 5 init-only seeds and one held-out sample,
    nothing here is called strong.
  - **Part B (size: is the held-out gain compatible with Table 1's +0.99 ± 0.24 pp?)** The reference is itself an
    estimate with SE 0.24 (App. E, e.g. tex 2478), so Part B is decided on the difference:
    `D = G − 0.99`, `SE_B = √(SE² + 0.24²)`, `I_B = D ± t_{0.95,n−1} · SE_B`, with the same t as I. Checked in order:
    1. **Not judged** if Part A is inconclusive under conditions A1 or A2.
    2. **Consistent with +0.99** if I_B contains 0 (an end exactly at 0 counts as containing it).
    3. **Smaller than Table 1** if the upper end of I_B is < 0.
    4. **Larger than Table 1** if the lower end of I_B is > 0.

    Reachability (*inferred*, at SE ≈ 0.3 pp, n = 5): SE_B ≈ 0.38, so "smaller" needs G ≲ 0.17 pp and "larger" needs
    G ≳ 1.81 pp. Both can be reached.
    Reported, not judged: the point-value comparison of I against 0.99 (whether I contains 0.99, or lies below or above
    it). Part B does not adjust for the 45k-vs-50k training-size difference. That difference is expected to lower
    both arms, and its effect on the gap is unknown. A "smaller" outcome says the held-out gain at 45k is below Table
    1's gain beyond both sources of error. It does not say on its own whether the cause is selection or training size.
  - **Counts and reachability (checklist item 4):**
    - With 5 pairs, every branch can be reached. A1 needs one bad run or check; A2 needs 3 exact-zero pairs; A3/A4 need
      |G| > 2.132·SE together with the win/loss condition, which 5-0, 4-1 or 3-2 splits can all meet.
    - At L2-like noise (SE_seed ≈ 0.21 pp, plus SE_img ≈ 0.1-0.2 pp, *inferred*, not measured), SE ≈ 0.25-0.3 pp.
      Then "holds" needs G ≳ 0.55-0.65 pp, and "does not hold" needs G ≲ −0.55 to −0.65 pp. A held-out gain between
      about −0.6 and +0.6 pp gives "inconclusive". This matches the brief's "cannot show": it separates ~1 pp from ~0,
      not 1.0 from 0.6.
    - With 4 pairs, t = 2.353 and the bands widen by about 10%.
  - **Verdict file:** `VERDICT.txt` has exactly this first line:
    `C1-holdout: <holds | does not hold | inconclusive> (<weak|moderate>) on held-out train[45000:], final eval
    (pinned = paper-era code, held-out copy); size vs +0.99: <consistent | smaller | larger | not judged>; 'small'
    and 'consistent' are not tested; the overhead part is not tested.`
    The file then gives G, I, SE_seed, SE_img, n, wins/losses/ties, every `g_s`, D, SE_B, I_B, and the point-value
    comparison of I with 0.99 (reported only).
  - **Scope of the verdict (checklist item 5):** it generalizes to this 45k/5k split of CIFAR-100 under the authors'
    config, over init seeds and over images drawn like the held-out 5,000. It does **not** generalize over other
    splits, data orders (fixed, seed 0), training at 50k, or other Table 1 cells.
- **Reported but not judged:**
  - **Selection effect (the brief's "whether the gap shrinks").**
    - `Δ_s = g_s − g'_s` per pair, `mean Δ`, and the interval `mean Δ ± t · √(sd(Δ_s)²/n + SE_img,h² + SE_img,t²)`.
      SE_img,t is computed like SE_img, on the 10,000 test images.
    - A negative Δ means the gain is smaller on images the authors' search never saw than on the images it was tuned
      on, for the same trained models.
    - The report will call a selection effect "detected" only if this interval excludes 0. Otherwise it will say "not
      resolved". This is a description, not a verdict on the claim: the claim makes no statement about it.
  - **Test-set gain at 45k:** `mean g'_s` with its interval, beside L2's 50k test gain (+0.58 ± 0.21,
    `results/c1/c1_summary.json`).
  - **Absolute accuracies:** `h` and `t`, per arm, mean ± SE, beside Table 1's 79.96 / 78.97 and L2's 79.79 / 79.21.
  - **Curve readings:** the held-out gap at the last periodic evaluation (step 70,000) and at the per-run best of the
    35 periodic held-out evaluations. The best-of reading is reported only, because the claim says "final".
  - **Divergence checks:** per-run `nan` loss lines and refit count. Expected: 141 refits, at steps 0, 500, …, 70,000
    (`run.py:877`).
  - **Timing:** `Training complete! Total Time Elapsed` (`run.py:965`). The LLQR/SGDM ratio is taken only from runs
    alone on a GPU, as an observation (C1-time is out of scope).
- **Run:** `bash papers/2605.04230/work/run_l3.sh quick|full` writes `results/<UTC time>_<mode>/VERDICT.txt`.
  - `quick` is the brief's smoke: one LLQR and one SGDM held-out run, including one `total_epochs=3
    lr_scheduler.t_max=3` run so the after-loop evaluation and per-image files are produced. It checks R-a, R-b, R-c
    and R-d on the smoke output. Its VERDICT.txt reports only those checks and judges nothing.
  - `full` is the 10-run wave, and applies Parts A and B.
