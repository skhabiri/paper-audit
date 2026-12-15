# Rule review: Layerwise LQR for Geometry-Aware Optimization of Deep Networks (2605.04230)
Reviewed 2026-12-15 by a separate agent, round 2 (draft). Rule file reviewed: L3_rule.md as it stands now.

## Earlier points
- R1.1: resolved: R-b no longer uses order. It compares (pixel-hash, fine-label) multisets: held-out ∪ `train[:45000]` against `train.bin`, and test against `test.bin` (L3_rule.md:82-100). I checked the two facts it rests on. First, the TFDS copy transposes CHW to HWC with `.transpose((1, 2, 0))` (`work/data_check/tfds_cifar.py:219-223`), so the reader's transpose gives the same hashes. Second, the build is keyed by `index` (`tfds_cifar.py:124-134`). The author's counter (multiset equality instead of "distinct") is stronger and does not fail a correct run if CIFAR-100 has duplicate images, so I accept it.
- R1.2: resolved: Part B is now decided on `D = G − 0.99` with `SE_B = √(SE² + 0.24²)` (L3_rule.md:166-173). The point-value comparison is reported only. I checked the reachability numbers: SE_B = √(0.09 + 0.0576) ≈ 0.384, and 2.132 × 0.384 ≈ 0.82, which gives G ≲ 0.17 and G ≳ 1.81 as stated.
- R1.3: resolved: R-d now lists the allowed hunks (L3_rule.md:104-111). I checked each anchor at the pinned commit: `prepare_dataloader` signature at `utils.py:803`; `split=` at `utils.py:971`; loader calls at `run.py:249`, `259` and `270`; `total_steps` at `run.py:322`, just before the `update_preconditioner_until` default at 323-324; the last `Training complete! Total Time Elapsed` print at `run.py:965` (the file has 969 lines). The corrected insertion point is right.
- R1.4: resolved: R-b names the record layout and the fine label (byte 1). TFDS `label_keys=["coarse_label", "label"]` (`tfds_cifar.py:152`) confirms that `as_supervised` gives the fine label.
- R1.5: resolved: R-c now requires exactly 5,000, 10,000 and 45,000 rows (L3_rule.md:101-103).

## C1-holdout: Table 1's CIFAR-100 SGDM gain, measured on data the LLQR search never saw
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | Unchanged since round 1. It was checked there: tex 858, Table 1 cells at tex 812-819, "+0.99 ± 0.24" in App. E, and "standard error" in the Table 1 caption. It is the claim the brief selected. |
| Scope | yes | Part A judges only the sign of the final-state gain. Part B judges only against Table 1's number and its SE. "small", "consistent" and the overhead are named as not tested. The new note (L3_rule.md:176-179) says correctly that "smaller" does not tell selection apart from training size. |
| Computable | yes | R-b is now order-free, so a correct run can pass it. Every R-b, R-c and R-d condition is a count, a multiset equality or a listed hunk. Parts A and B are ordered and settle every case. Two checks against the code: the eval path (`train=False`) neither shuffles nor augments (`utils.py:1036`, `1068`), and it batches before `repeat()` (`utils.py:1069`, `1082`). Each eval pass therefore starts on an image boundary, and the position alignment in R-b.1 is reachable. |
| Reference | yes | The held-out evaluation is checked against an independent non-TFDS reader of the sha256-checked tarball, by content (R-b), with exact counts (R-c) and a mechanical diff check (R-d). Part B now carries the reference's own SE. |
| Scale and noise | yes | The 90% interval adds SE_seed and SE_img, which is conservative for the shared held-out sample, data order and split. Small margins are labelled "weak". Part B includes the paper's SE 0.24. Both Part B outcomes, and Part A's bands, are reachable at 4-5 pairs. This matches the brief's "cannot show". |
| Fairness | yes | Both arms get the same allotted and spent budget (70,312 updates on the same 45k images) and the same data order. No knob is re-selected. Cost and baseline tuning are out of scope, as the brief's `[ ]` lines say. |
| Code tested | yes | Pinned d2c62b3 is the paper-era code (brief `code:` line; L1 "Code version"). The changed copy touches only the split and evaluation, and R-d enforces that hunk by hunk. The verdict line names the version. |
- No findings.

## Decision
Verdict: ACCEPT

Review round: draft 2
Reviewed rule sha256: c07f01d2f4956fda3b72dde9994ad21d1dcd71451afb3d4d96d8408086a0fcfe
