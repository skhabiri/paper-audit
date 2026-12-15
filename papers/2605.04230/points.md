# Points ledger: 2605.04230, L3 rule (draft)

- **R1.1** [blocking] resolved: R-b depended on train.bin order, which TFDS does not keep. It now compares (pixel-hash, fine-label) multisets: held-out ∪ train[:45000] against train.bin, and test against test.bin. The author's multiset counter to "distinct" is accepted.
- **R1.2** [blocking] resolved: Part B is now decided on D = G − 0.99 with SE_B = √(SE² + 0.24²). The point-value comparison is reported only. The reachability numbers are checked.
- **R1.3** [advisory] resolved: R-d lists the allowed hunks (utils.py:803/971, run.py:249/259/270, after 322, after 965). The anchors are checked at the pinned commit.
- **R1.4** [advisory] resolved: R-b names the record layout and has the reader compare the fine label (byte 1).
- **R1.5** [advisory] resolved: R-c requires exactly 5,000, 10,000 and 45,000 rows.
Negotiation: draft round 2
