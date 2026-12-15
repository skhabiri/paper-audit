# Response to papers/2605.04230/rule_review.md (stage draft, round 1)
- R1.1: accept, with an equivalent change that is slightly stronger. The point is right. TFDS's CIFAR builder does not set `disable_shuffling`, and `_generate_examples` yields `index, record`, so the build shuffles by key hash. I checked this in the TFDS source, saved at `work/data_check/tfds_cifar.py:111-134` (fetched from tensorflow/datasets master). L3_rule.md changes:
  - "Code changes": each per-image row now carries the sha256 of the raw uint8 HWC pixels. The hash is taken from a second, unshuffled `tfds.load` of the same split string. A 45,000-row hash file for `train[:45000]` is written too.
  - R-b is rewritten. It requires (1) the labels at each position to match between the hash pass and the evaluation pass, (2) multiset equality of (hash, fine label) between held-out ∪ `train[:45000]` and the 50,000 `train.bin` records, and (3) the same between the test file and `test.bin`.
  - Where it differs from the proposal: your "hashes are distinct" condition is replaced by exact multiset equality. That condition would fail a correct run if CIFAR-100 holds byte-identical duplicate images. I could not count duplicates here because the tarball is not on this Mac. The multiset condition still forces every held-out image into `train.bin` with the same fine label and uses each record exactly once, so held-out and `train[:45000]` are disjoint except for duplicates that are really in the data. Those duplicate counts are now reported.
  - The independent reader's CHW→HWC transpose is spelled out so that the hashes are comparable.
  - Cost: one more unshuffled pass over 5k + 10k + 45k images per run, and one more output file.
- R1.2: accept. Part B is now decided on `D = G − 0.99`, `SE_B = √(SE² + 0.24²)`, `I_B = D ± t_{0.95,n−1}·SE_B`, as consistent / smaller / larger exactly as proposed. B1 is unchanged. The point-value comparison of I with 0.99 is reported only. Also added: a reachability line (smaller needs G ≲ 0.17, larger needs G ≳ 1.81 at SE ≈ 0.3, *inferred*), and D, SE_B and I_B in VERDICT.txt. The 45k-vs-50k note now says that a "smaller" outcome does not tell selection apart from training size.
- R1.3: accept. R-d now lists the allowed hunks, and any other changed line fails it:
  - the `split=` expression at `utils.py:971`, with an optional new keyword argument at `utils.py:803` that defaults to the pinned behaviour;
  - passing that argument at `run.py:249/259/270`;
  - a print block after `run.py:322`;
  - the after-loop block after `run.py:965`.
  I also corrected the insertion point from "after `run.py:963`" to after `run.py:965`, where the last `Training complete!` print is. The fix is recorded in Revisions.
- R1.4: accept. R-b now names the record layout `<coarse><fine><3,072 CHW pixel bytes>` and has the reader compare the fine label (byte 1). TFDS `as_supervised` returns the fine `label` (`work/data_check/tfds_cifar.py:152`, `label_keys=["coarse_label", "label"]`).
- R1.5: accept. R-c now requires exactly 5,000 / 10,000 rows per per-image file and 45,000 rows in the `train[:45000]` hash file.
