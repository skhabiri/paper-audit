# Data check: Massively Parallel Exact Inference for Hawkes Processes (2604.01342), round 2
Blind to outcomes: only code, field names, shapes and counts were read. No judged statistic was loaded or computed.
Only the amended text (Amendments 1-5, `logs/rule_diff_data_r1.txt`) was checked anew.

## C1
- quantities: present. Amendment 3's new metric (max|a-b|/max|b| per gradient tensor, and the per-entry intensity formula) needs seq64, scan64, naive64 tensors; `raw.npz` holds them (scan64 for N<=1e5, seq64 up to 1e6, naive64 for N<=3e3, as the rule's "where computed" allows). The metric is not a stored field; the test computes it from the tensors.
- counts: A and P have 19 judged cells each (22 minus the 3 naive-only N=3e3 cells), so Amendment 4's "38 distinct cells" is right. All rule branches stay reachable; rule 3 can fire or not independently of R1/R2.
- meaning: ok. The seq per-event intensity comes from `work/hk.py:125-139`, a copy of the loop. This is as Amendment 5 says. The seq backward has the absolute-time gamma terms (`_hawkes_reference.py:546-556`: `seq.ti[i-1]*exp_dt*alphas` and `(1 - gamma*t)`). A's offsets are right: `hawkes_base.py:528` at A, `:533` at P.

## C2
- quantities: no C2 timing or numba data exists yet; the test computes it. Amendment 1 needs the naive nll at N=2^10. The repo's naive ran at 2^10 in L2 (`results/c2/52b7bbf_naive_N1024`, RSS 867 MB), so check (a) is feasible and the memory fallback is unlikely to be needed. The Python seq gradients at 2^12 are the authors' code (`_hawkes_reference.py:500-575`) and exist.
- counts: 4 N cells x 5 repeats from the test. Every branch is reachable, and the reference-check failure is no longer fixed by construction.
- meaning: ok. The seq forward's `alpha[:, :, m]` (`:483`) is the transposed index. The backward integral term uses row m (`:569`). The log-term gradient uses `alpha_grad[:, :, m]` (`:549`), the correct (source, target) index. So the seq gradients are consistent with the scan, and the seq nll is not a valid nll reference. Amendment 1's reasoning holds.

## L2 statements checked
- "Sequential forward adds `alpha[:, :, m] * exp_term` ... backward and scan use row m" (L2 note): correct (A `:482`, P `:483`; backward `:569`).
- "the naive masks `dt > 0`" (L2 table): correct (`:360-365`).
- "naive memory at 2^12 peaked 2.1 GB" (L2 note): consistent with `results/c2/*naive_N4096` and `c2_summary.txt` RSS 2105 MB.
- "858dc43 and P are identical" (L2): not re-run; no git repo in `code/`. It is irrelevant now that B is dropped.
- Round 1's D1.6 (`HawkesBase.nll` never reads the flag) is still unverified. The rule does not depend on it.

## Findings
- **D2.1** [advisory] Amendment 1 (a): the naive masks `dt > 0`, and L2 found a float32 time tie at N=3e3 seed 1 that made naive differ from the scan (`results/c1_ties_check.txt`). If the C2 data at 2^10 has a tie, the naive nll could differ from the scan's for that reason rather than a baseline error. L2's N=1024 losses agree between naive and scan (`c2_summary.txt`), so this is not expected on that data. If check (a) fails, the verdict should say whether a tie was present. No rule change is needed.

Data check: OK

Data check round: 2
Checked rule sha256: d0156edb404e9b8400559ca811fa0a5546329f168a8bfd51a7883a1119026f35
