# Data check: Layerwise LQR for Geometry-Aware Optimization of Deep Networks (2605.04230), round 1
Checked 2026-12-15 against `L3_rule.md` (approved draft r2), `L2_reproduce.md`, `brief.md`, `results/c1/`, `work/` and
pinned `code/` (d2c62b344ff067fc0e4f6d10f389d1d7e0f6e246, confirmed with `git log -1`). I looked only at field names,
unit counts, steps, refits and config fields. I did not compute or read any judged quantity.

Scratch files: `work/data_check/reach.py` (branch reachability; log `logs/data_check_reach_20261215T165002Z.log`) and a
step-count recomputation (log `logs/data_check_steps_20261215T165009Z.log`). The TFDS v4.9.9 source used for the cardinality check is
in `work/data_check/tfds_src/` (`reader.py`, `read_config.py`, fetched from the tensorflow/datasets tag v4.9.9).

## C1-holdout
- quantities: present, as quantities the test will write and compute. L2 wrote no held-out data, which is expected
  because the rule is about a new run. What already exists in L2's output, and the code paths the rule relies on:
  - `h`, `t`, and the per-image flags and hashes come from the after-loop block that the changed copy adds (allowed by
    R-d). The pinned code has no per-image output: `compute_accuracy_and_loss` returns only aggregate accuracy and loss
    (`utils.py:1171-1194`). That is why the rule adds its own block. It can do this as written.
  - The printed sizes for R-a come from `info["ds_size"] = int(ds.cardinality())` (`utils.py:1032-1033`). For a
    sliced split, TFDS 4.9.9 asserts cardinality = Σ `take` over the file instructions (`tfds_src/reader.py:183-197`,
    default `assert_cardinality=True` at `read_config.py:123`; L2's env has tensorflow-datasets 4.9.9). So
    `train[:45000]` gives `ds_size` 45,000 and `train[45000:]` gives 5,000, not the full-split fallback
    (`_info.splits[...]`, `utils.py:1032`).
  - The held-out size reaches the evaluation count through `ds_info.setdefault("test_ds_size", ...)` (`run.py:272`) →
    `test_eval_target_count` (`utils.py:717, 734`) → `compute_accuracy_and_loss(..., test_eval_target_count)`
    (`run.py:841`). Total steps come from `utils.py:738`.
  - The pinned code prints neither the sizes nor `total_steps` (no `print` of `train_ds_size`, `test_ds_size` or
    `total_steps` in `run.py`). The rule already says the changed copy prints them.
  - The config fields Part A1 compares exist in every L2 log (`results/c1/c1_parsed.json` `config_check`).
  - Refit counts and `nan` lines are parsed per run (`refits`, `nan_lines`), and the timing line is at `run.py:965`.
- counts:
  - L2 has 10 runs: LLQR seeds 0-4 and SGDM seeds 0-4, which make 5 complete pairs by `init_key`
    (`c1_parsed.json`, `logs/data_check_reach_20261215T165002Z.log`). The test is set up for the same 5 pairs (or 4
    under the step rule).
  - I recomputed the code's step arithmetic at 45k (`logs/data_check_steps_20261215T165009Z.log`), and it matches the rule:
    - total_steps 70,313 and 70,312 updates (`utils.py:738`, `run.py:54, 673`);
    - 35 periodic evaluations at 2,000-70,000 (`run.py:49`, `test_eval_freq: 2000` in
      `configs/experiment/resnet18-cifar100.yaml`);
    - 141 refits at 0-70,000 (`run.py:877`).
    - At 50k the same code gives 78,126 / 78,125 / 39 / 157. Those match L2's `final_step` 78,000, `evals` 39 and
      `refits` 157 for every LLQR run.
  - Eval coverage: 5,000 = 39×128 + 8 and 10,000 = 78×128 + 16. The eval loader batches before `repeat()`
    (`utils.py:1069, 1082`), does not shuffle (`utils.py:1035-1036`, `train=False`), and does not augment
    (`utils.py:1071`). So every pass covers each image once and starts at an image boundary.
  - `add_train_eval: false` and `record_histograms: false` (`configs/default.yaml:13-14`, also printed in L2 logs). So
    the loader at `run.py:259` is not built, and evaluation never draws from the training iterator (`run.py:838-839`
    is not taken).
  - Every branch is reachable: yes. I ran the rule's logic on L2's 10 final accuracies, permuted across arms and seeds
    with seed 0 and turned into 0/1 flags over 5,000 synthetic images, and also on synthetic shifts, at n = 5 and n = 4.
    Every branch was reached: A1 (failed check; < 4 pairs), A2 (ties), A3, A4, A5, "weak" and "moderate", and B2, B3
    and B4. B1 follows A1/A2. I report reachability only.
- meaning: ok, with one wording nuance (D1.1):
  - "Allotted = spent" is right. There is no early stop in the loop. It runs `range(starting_step, total_steps)`
    (`run.py:673`) and updates while `step < total_steps − 1` (`run.py:54`).
  - Periodic evaluation runs before that step's update (`run.py:693-697`, "Run due eval before any same-step …
    update"). So the step-70,000 reading is after 70,000 updates, and the after-loop reading is the only one after
    70,312, as the rule says.
  - The timer starts at `run.py:641`, before the loop, and stops at `run.py:964`. It therefore includes periodic
    evaluations and refits, and an after-loop block placed after `run.py:965` is outside it.
  - Fields mean what the rule assumes, except the claim of one shared data order (D1.1).

## L2 statements checked
- "'Final' is the last evaluation, at step 78,000" (Anchors): correct as the definition L2 uses (it matches the brief).
  The state evaluated is after 78,000 updates. The 125 later updates (to 78,125; `utils.py:738`, `run.py:54`) are never
  evaluated by the pinned code. L2 does not claim otherwise.
- "best over the 39 evaluations" (Anchors, can-show): correct. The evaluations fall at 2,000…78,000 (`run.py:49`,
  `test_eval_freq: 2000`).
- "Every LLQR run did 157 refits (steps 0, 500, …, 78,000)" (Refits): correct (`run.py:877`, with
  `update_preconditioner_until = total_steps + 1`, `run.py:323-324`, and updates only while `step < total_steps − 1`,
  `run.py:54`).
- "the time ratio ×1.18 comes from `run.py`'s own timer, which includes evaluation and Aim logging (L1:
  `run.py:895-901`)" (Deviations, Timing): correct. The timer runs from `run.py:641` to `run.py:964` around the whole
  loop. Lines 895-900 are the Aim `run.track` calls for preconditioner stats.
- "data order is fixed (seed 0) while augmentation is unseeded (L1), so seeds vary init only" (Deviations, Seeds):
  correct within an arm. The shuffle uses `seed=0` (`utils.py:1036`). Crop, flip and cutout use unseeded TF random ops
  (`utils.py:749-750, 1076-1078`). Nuance: between arms, the batch sequence differs (see D1.1).
- "The only change from the authors' `code/pyproject.toml` … is `jax[cuda12-local]==0.5.3` → `jax[cuda12]==0.5.3`"
  (Setup): the pinned file does list `jax[cuda12-local]==0.5.3` (`code/pyproject.toml:13`). I did not diff the lock
  files.
- "Every log's printed config confirms `total_epochs: 200` and `t_max: 200` …" (Settings run): consistent with
  `c1_parsed.json` `config_check` for all 10 runs, and with `t_max: 200` in `configs/lr_scheduler/cosine_annealing.yaml:3`.
- "No `Train Loss: nan` lines in any run" (Refits): the field exists (`nan_lines`), and the format is printed every
  `report_freq: 200` steps (`run.py:958`, `configs/default.yaml:17`). I did not open the loss values.
- No wrong statements found.

## Findings
- **D1.1** [advisory] C1-holdout: "All pairs share … one data order (shuffle seed 0, `utils.py:1036`)" (Why both SE
  terms) and "data orders (fixed, seed 0)" (Scope) hold for the shuffled stream, not for the batches each arm trains
  on. LLQR's refits draw their minibatches from the same training iterator as the updates (`run.py:883` passes
  `dataloader`; `next(dataloader)` at `preconditioner.py:254, 260, 280, 305, 1796`). The first refit, at step 0,
  happens before the first update, so from the first update on, an LLQR run and its SGDM pair see different batches.
  The rule already counts these extra minibatches as cost (Budget). This changes no count, threshold or verdict.
  Suggested wording: "one shuffle stream (seed 0); LLQR's refits consume batches from it, so the two arms' update
  batches differ".
- **D1.2** [advisory] C1-holdout: the rule does not say how image i is matched across the 10 runs for
  `d_i`/`SE_img` (and `SE_img,t`). R-b checks each run's file only as a multiset, not that all runs list the images in
  the same order. The order should be identical: the eval loader is cached and unshuffled (`utils.py:1034-1036, 1069`)
  and each pass starts at an epoch boundary. But nothing in the rule checks this. Smallest change: "image i is row i of
  every run's per-image file; the `hash` column must be identical row by row across runs (else R-b fails)". Joining on
  (hash, label) would also work.
- **D1.3** [advisory] C1-holdout: R-a's test size of 10,000 cannot come from the print block after `run.py:322`. In
  the changed copy, the loader at `run.py:270` loads the held-out split, and the `test` loader exists only in the
  after-loop block. That block therefore has to print the 10,000. R-d allows this, because the after-loop block is
  unrestricted. Suggested wording for R-a: "45,000 / 5,000 and total steps printed after `run.py:322`; 10,000 printed
  by the after-loop block".
- **D1.4** [advisory] C1-holdout: in A3, the example "≥ 3 wins out of the non-tied pairs, or 2-2 with one tie"
  leaves out 2-1 with two ties, which `wins ≥ losses` allows. The rule text decides, so this changes no verdict.

Data check: OK

Data check round: 1
Checked rule sha256: c07f01d2f4956fda3b72dde9994ad21d1dcd71451afb3d4d96d8408086a0fcfe
