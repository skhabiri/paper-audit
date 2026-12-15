# Data check: Massively Parallel Exact Inference for Hawkes Processes (2604.01342), round 1

Scope: L2 wrote data only for C2 (`results/20261215T035317Z_c2_full/errors.csv`, `scalars.csv`, `grads/`). C1 and C3 have no L2 data
(their runs are `work/run_l3.sh`, which does not exist yet), so for them I checked only the code citations and the rule's logic.
No judged statistic was computed. Scratch scripts: `work/data_check/{s,g,perm}.py`.

## C2
- quantities: present. `errors.csv` columns `N,seed,epoch,method,reference,quantity,max_rel_err,argmax_idx,abs_ref_at_argmax,norm_rel_err`.
  Quantities `lam` (intensity), `nll` (per-event NLL), `gmu`, `galpha`, `ggamma`, plus `logsum_pe`. Methods `scan64` (A), `scan32` (B), `seq32` (C),
  `naive32`, `naive64`. The B, C and A rows with reference `truth64` have the argmax index and |x*| the VERDICT listing needs (R1.1). Per-epoch rows, so "max over 10 epochs" is a
  group-by on (N, seed, quantity, method). The reference check (`naive64` vs `truth64`) exists for N=10^2, 10^3, 5 seeds, all 10 epochs
  (so epoch 0 and the final epoch).
- counts: for N=10^2..10^5, each of A, B, C has 5 seeds x 10 epochs x 5 quantities per N (100 units per method after the max over epochs; I counted 100/100/100). N=10^6: B and C only, 1 seed, 1 epoch;
  A was not run at 10^6 (the rule does not need it). Rule step 3 is well defined: 20 cells x 5 seeds, "mixed" means exactly 2 worse seeds, the three outcomes are exhaustive.
  Reachability, shown by running the rule's logic on the real error values: with random permutations of the values (seed 0) the A-"does not hold", A-"inconclusive", step-3 "does not hold" and "inconclusive" branches all occur. "holds" did not occur under random permutations of the heavy-tailed values (permutation scrambles quantity scales).
  It is reachable: setting B equal to C (a tie) gives "holds". All four branches are reachable, none impossible by construction.
- meaning: ok. `max_rel_err` = max over indices of |x-x*|/(|x*|+1e-12) (`c2_run.py` `err`), truth is evaluated at the same float32 parameters, upcast (`c2_run.py:88-108`), before the Adam step (`:129`).
  `nll` is `-(logsum - integral)/N` (`hawkes_base.py:383`); the integral term is shared by scan and sequential (L2 note), so B and C differ in the `nll` cell only through the log-sum (see D1.2).

## C1 (no L2 data; code and logic only)
- quantities: not yet produced. The cites hold: eager Python loop `_hawkes_reference.py:464-483` (inside `forward`, loop `for i in range(seq.N)` at about :464) and backward :521-570; `FitConfig(learning_rate, num_steps, batch_size)` exist (`config.py:23-26`); `Hawkes(..., gamma_param=True)` exists (`hawkes.py:18`).
- counts: 4 N x 3 repeats x 3 methods; every branch of rules 1-4 is reachable (hold needs R>=100 at all 4 N; fail needs <100 at 2^16 in all 3 pairs; the rest inconclusive).
- meaning: `fit()` times `zero_grad`, `nll`, `backward`, `step` per epoch (`hawkes_base.py:257-280`), nothing else; the monitor pass (`:283-290`, every `monitor_interval=100` steps, `config.py:25`) falls outside the timer. With `num_steps` of 4 it never triggers.
- note: the reference gate (b vs float64 loop, normwise <= 1e-3 at N=2^10) uses the sequential gamma gradient, which has the absolute-time recurrence (L1; `_hawkes_reference.py:541-556`). On the L2 simulator the normwise error of `seq32` vs `truth64` stays <= 1e-3 at N=10^2..10^4 for mu, alpha and gamma gradients. On the C1 hub-and-spoke data (much larger T) it could be worse; see D1.3.

## C3 (no L2 data; code and logic only)
- quantities: `stats["epoch_times"]` exists (`hawkes_base.py:337`), `peak_memory_usage` is None on CPU (`:339-340`), batching begins when N > batch_size (`:353`; the batch loop in `_hawkes_nll.py:268` and the log-sum loop). Saved tensors `_hawkes_nll.py:86-93`. Padding `_torch_scan.py:109-115`.
- counts: 4 judged points, 3 ratios, one slope; all branches of (T) reachable. (Mem): rho can fall in each of the four ranges; branch 0 needs the cap to stop 2^19 or 2^20 (see D1.4).
- meaning: `epoch_times` contains the full epoch (forward+backward+step) and has 3 entries with `num_steps=3`; dropping the first leaves 2 as the rule says. ru_maxrss on Linux is the process high-water mark (KB).
- the quotes: `main.tex:434` contains "by far, the most performance efficient, being orders of magnitude faster ... and scalable to arbitrary $N$ due to the constant memory usage"; `main.tex:421` contains "each doubling of $N$ causes a consistent doubling in the average epoch time" (same paragraph also says "memory grow linearly" before batching, which the rule treats as the unbatched region).

## L2 statements checked
- "Sequential reference cannot be imported (`:8` imports missing `hawkes_nll_function`; `Any` not imported, `:455`)" (L2 CHANGES/note): correct (`_hawkes_reference.py:8`; `Any` is used at :448; the import block :1-9 has no `typing`; the exact line for `Any` is :448, not :455, trivial).
- "original returned 1+3+8 for a 6-input forward" (CHANGES.md): correct (`_hawkes_reference.py:577` returns `(None,)+(mu,alpha,gamma)+(None,)*8` = 12; forward takes 6 inputs, :446-456).
- "`integrated_excitation=True` branch indexes `alpha[:, :, m]`, opposite to the backward `alpha[:, m, :]`" : correct (`:482` vs `:563-564`).
- "Library `simulate` has the 1.01 acceptance slack and O(N^2) concatenation": correct (`hawkes_base.py:189`, `:201-202`).
- "Adam lr 0.1 passed explicitly; the per-epoch loop copies `fit()`'s steps: zero_grad, model.nll, backward, Adam step": correct in effect. `fit()` also adds `self.penalty() + self.base_process.penalty()` (`hawkes_base.py:262-264`); both are zero here (`HawkesPenalty` defaults `alpha=None, gamma=None`, `:27-28`; the Poisson penalty has `penalization.mu` default as set in `poisson_base.py:30`, not verified to be None; it only changes the trajectory, not any error). The L2 comment "(hawkes_base.py:318-330)" in `c2_run.py:128` points at the wrong lines (the loop is `:257-283`): advisory.
- "Naive comparison only for N<=10^3; scan64 not run at 10^6; 10^6 is one epoch": correct (`errors.csv`: naive rows for N=100, 1000 only, 5 seeds x 10 epochs; scan64 rows N<=10^5; N=10^6 has 1 seed, 1 epoch).
- "The integral term is shared by scan and sequential": consistent with `work/CHANGES.md`; not re-derived from `seq_ref.py` (I did not open it).
- "model init = repo defaults (alpha 0.01-0.1, mu in [0,0.1])": not checked (not used by any rule).
- "scan float64 vs `truth64` max 8.9e-16 / 4.8e-10", other numbers in the anchors table: not checked (judged quantities, blind).

## Findings
- **D1.1** [advisory] C2 "Strength": "within a factor 2 of the 10 x threshold" does not say what "threshold" is. The rule's per-seed threshold is `max(err_C, 1.2e-7)`. Suggested wording: "a cell is near the line if, in at least 3 of 5 seeds, err_B is within a factor 2 of 10 x max(err_C, 1.2e-7)" (a cell counts if so). Changes no verdict.
- **D1.2** [advisory] C2 `nll` cell: B and C share the same float32 integral term (L2 deviations), so the `nll` cell and the three gradients' integral parts compare only the log-sum recurrences (the rule says "(C) sequential float32 recurrence"). The VERDICT should say this next to the `nll` cell. Changes no verdict.
- **D1.3** [advisory] C1 reference gate: the 1e-3 gate on (b) at N=2^10 relies on the sequential gamma gradient, which in L2's simulator is the less accurate one (absolute-time recurrence). On hub-and-spoke data with long T the gate could fail for (b) and make C1 inconclusive for a reason that is the reference's, not the timing's. The rule already makes that outcome "inconclusive"; suggest the run prints the three normwise errors at 2^10 in `quick` so this shows early. No change needed.
- **D1.4** [advisory] C3 (Mem) branch 0 covers a cap stop at 2^19 or 2^20 only; a stop at 2^17 or 2^18 falls to branch 1 ("missing": inconclusive), and (T) then is also inconclusive. Consistent, just worth saying that this is intended.
- **D1.5** [advisory] L2 comment `c2_run.py:128` cites `hawkes_base.py:318-330` for the fit step; the lines are `:257-283`. L2 note line cites for `Any` is :448, not :455. No rule uses them.

Data check: OK

Data check round: 1
Checked rule sha256: a43e2c13dd2d2f907c1319baa222d09066200704fcaf253e2a5edd3744b20708
