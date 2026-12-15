Data check round: 2
- **D1.1** [blocking] resolved: C2 nll reference now uses the pinned naive at N=2^10 and numba vs scan at 2^12 (Amendment 1); the seq forward index at `_hawkes_reference.py:483` is confirmed and naive at 2^10 fits in memory.
- **D1.2** [blocking] resolved: C2 gradient reference check is judged as max|a-b|/max|b| per tensor (Amendment 2); applicable from the tensors.
- **D1.3** [advisory] noted: B is dropped as the same tree as P; 38 distinct cells confirmed (Amendment 4).
- **D1.4** [advisory] noted: the C1 reference check uses max|a-b|/max|b| for gradients (Amendment 3); tensors are in raw.npz.
- **D1.5** [advisory] noted: Amendment 5 states the seq absolute-time gamma term and the intensity source correctly (`:546-556`, `hk.py:125-139`).
- **D1.6** [advisory] noted: the L2 wording is unverified and no rule depends on it.
- **D2.1** [advisory] noted: a float32 time tie could make the naive differ from the scan at 2^10 (Amendment 1 (a)); the verdict should state whether a tie was present.
Negotiation: data round 1
