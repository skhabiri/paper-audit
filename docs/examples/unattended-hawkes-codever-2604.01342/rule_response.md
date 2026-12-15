# Response to papers/2604.01342/data_check.md (stage data, round 0)
- D1.1: accept. Amendment 1: the C2 nll reference is the pinned naive at N=2^10 (and numba vs scan at 2^12), not the Python seq, whose forward uses `alpha[:, :, m]` (`_hawkes_reference.py:483`); the Python seq stays the reference for gradients only.
- D1.2: accept. Amendment 2: C2 gradient reference check is judged as max|a-b|/max|b| per tensor <= 1e-3; the per-entry formula is written, not judged. Cost: looser on small entries, but it only gates baseline validity.
- D1.3: accept. Amendment 4: B is the same tree as P and is not run separately; 38 distinct cells; "A vs B" reads "A vs P".
- D1.4: accept. Amendment 3: the C1 reference check uses the per-entry formula for intensity and max|a-b|/max|b| <= 1e-9 for gradients; R1/R2 decisive metric unchanged.
- D1.5: accept. Amendment 5: the seq gradient also has the absolute-time gamma term, so gamma disagreement is not attributed to the scan; the seq intensity comes from `hk.py:125-139`; line cites are P's, with A's offsets stated.
- D1.6: accept. No rule depends on the L2 `HawkesBase.nll` statement; nothing in the rule changes. It is an L2 wording matter for the L2 file, and the rule makes no use of it.
