# work/code_holdout: what changed and why (L3 C1-holdout)

Source: `git archive d2c62b344ff067fc0e4f6d10f389d1d7e0f6e246` of `papers/2605.04230/code` (pinned = paper-era commit).
Full diff: `work/code_holdout.diff` (`diff -ru -x .git code work/code_holdout`). `code/` itself is not edited.
The changes are exactly the hunks R-d of `L3_rule.md` allows; `work/l3_analyze.py` checks this (R-d) on every run.

1. `lqr_optimizer/_src/utils/utils.py`
   - signature of `prepare_dataloader` (pinned :803-812): one new keyword `split: str = None`. `None` keeps the
     pinned behaviour.
   - pinned :971, only the `split=` expression: `split if split is not None else ('train' if train else 'test')`.
2. `run.py`
   - the `prepare_dataloader` calls at pinned :249 and :259 pass `split='train[:45000]'` (training; the :259 loader is
     not built because `add_train_eval: false`), and the call at :270 passes `split='train[45000:]'` (periodic
     evaluation every 2,000 steps now runs on the 5,000 held-out images; it still prints "Test Accuracy").
   - one print after pinned :322: `L3_HOLDOUT sizes: train_ds_size=… heldout_ds_size=… total_steps=…` (R-a).
   - one block after pinned :965 (after the training timer stops): for `train[45000:]` and `test`,
     (a) the code's own `compute_accuracy_and_loss` on a fresh loader -> printed `accuracy=`;
     (b) a second fresh pass giving per-image 0/1 flags with the same operations as `compute_batch_accuracy`
     (`utils.py:1113-1118`: `apply_inf_fn`, `_flatten_aligned_targets`, `argmax(exp(log_probs))`);
     (c) a pixel-hash pass: sha256 of each raw uint8 HWC image from an unshuffled `tfds.load(split, as_supervised=True)`.
     Files in `$L3_HOLDOUT_OUT`: `perimage_heldout.csv`, `perimage_test.csv` (position, label, correct, hash,
     hash_label) and `hashes_train45k.csv` (position, label, hash for `train[:45000]`).

No training computation changes: same optimizer, schedule, augmentation, data order (shuffle seed 0 over the 45k
cached split), and the same evaluation function for the periodic curve.

Checked on this Mac before any paid run (CPU, `total_epochs=0`, SGDM arm; not a result):
`logs/l3_mac_codepath_check_*.log` shows sizes 45,000 / 5,000, `flag_mean` equal to `accuracy` for both sets,
0 label mismatches, 45,000 hash rows; `work/l3_analyze.py` on that output passed R-b (against the independent reader
of `cifar-100-binary.tar.gz`), R-c and R-d. A deliberate stray edit was caught by R-d and reverted.
