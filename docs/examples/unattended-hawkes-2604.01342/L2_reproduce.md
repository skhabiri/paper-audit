# L2 reproduce: Massively Parallel Exact Inference for Hawkes Processes (2604.01342)

Run: L2_reproduce, unattended, fresh, 2026-12-15T03:48:41Z (container clock; no host-clock duration was needed, the wall times below come from `/usr/bin/time` in the logs). Reused results from earlier runs of this level: **none** (`previous_work.md` lists no earlier result folders). Everything below was computed in this run.

## Setup
- Hardware: CPU only, Linux aarch64 container, 8 cores, 7.7 GB RAM, no GPU (`logs/hardware_local_*.txt`). Device `cpu`, 8 torch threads. The paper's runs used an A100 / Xeon 8580 (L0); nothing here is a GPU result.
- Environment: uv project `work/` (lock `work/uv.lock`, sha256 `7f06c82ae9abef26…`): Python 3.14.10, torch 2.15.0+cu132 (CPU use only; the brief said "latest CPU build", uv resolved the default wheel), numpy 2.5.5, numba 0.68.1. The repo is used through `PYTHONPATH=code/src` (not installed, so `code/` is untouched).
- Code: authors' repo at the pinned commit (`code: git 52b7bbf1843d65ff2328bf4c803cc5834c60c8b3`, head `52b7bbf Merge pull request #6`, includes "gamma grad fix" `858dc43`). `code/` not edited.
- Data: none downloaded. Synthetic sequences from my own numba exact-thinning simulator (`work/c2_lib.py`), seeds 0-4. Checksums of the outputs: `results/20261215T035317Z_c2_full/errors.csv` sha256 `688d4457a3da5fa6…`, `scalars.csv` `87d1da8767d53370…`.
- Commands: `work/run.sh quick` (log `logs/c2_quick_20261215T035253Z.log`, 13 s, peak RSS 0.99 GB) then `work/run.sh full` (log `logs/c2_full_20261215T035317Z.log`, wall 14 min 28 s, peak RSS 2.17 GB at N=10^6, `oom_kill` stayed 0). Aggregation: `work/c2_agg.py`, `work/c2_diag.py`. Results: `results/20261215T035317Z_c2_full/` (each result folder has a `meta.json`).
- Scale run (as the brief): M=10, K=3, float32, `gamma_param=True`, Adam lr 0.1 passed explicitly, 10 epochs per fit; N = 10^2, 10^3, 10^4, 10^5 with 5 seeds; N=10^6 with 1 seed and **one** forward+backward comparison at the initial parameters (epoch 0), no fit.

## Anchors
Claim C2 (the only claim in scope): *"across all sequence lengths, the maximum relative error compared to the sequential implementation is less than $10^{-5}$ for the intensity and less than $10^{-4}$ for the gradients"* (Sec. 4.4); numbers from App. D Table `correctness_a`, scan vs sequential recurrence. "Ours" = max over indices, epochs and seeds of |x−x*|/(|x*|+1e-12), scan float32 (repo code) vs the authors' sequential recurrence (repaired copy, `work/seq_ref.py`), from `results/20261215T035317Z_c2_full/summary.md` (`summary.csv`). "Log-Lik." is the per-event log-sum term (column `logsum_pe`); the full per-event NLL (`nll`) is lower and is listed in the summary file. Gradients are of the per-event NLL with respect to the positive parameters mu, alpha, gamma (the paper does not say which parametrisation; *inferred* choice).

| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| Headline: intensity error < 1e-5, all N | scan32 vs seq32, N=1e2..1e6 | < 1e-5 | 3.2e-7 … 4.7e-7 (all N) | summary.md | **Yes** |
| Headline: gradient error < 1e-4, all N | same | < 1e-4 | mu 2.6e-4…3e-7, alpha 5.8e-4…2.1e-3 (N≤1e5), gamma 3.8e-3…1.5e-3; fails at every N≤1e5 for alpha and gamma, and at N≤1e3 for mu | summary.md | **No** (10-100x over) |
| Intensity, N=1e2 | | 2.34e-7 | 3.26e-7 | summary.md | Yes (same order) |
| Intensity, N=1e3 | | 2.45e-7 | 3.21e-7 | summary.md | Yes |
| Intensity, N=1e4 | | 3.21e-7 | 4.38e-7 | summary.md | Yes |
| Intensity, N=1e5 | | 3.86e-7 | 4.65e-7 | summary.md | Yes |
| Intensity, N=1e6 | | 4.39e-7 | 3.65e-7 (1 seed, 1 epoch) | summary.md | Yes (weaker protocol) |
| Log-Lik., N=1e2 | | 3.58e-7 | 4.46e-7 | summary.md | Yes |
| Log-Lik., N=1e3 | | 6.15e-6 | 1.27e-6 | summary.md | No (5x lower) |
| Log-Lik., N=1e4 | | 7.92e-5 | 3.85e-6 | summary.md | No (20x lower) |
| Log-Lik., N=1e5 | | 6.48e-4 | 1.14e-5 | summary.md | No (57x lower) |
| Log-Lik., N=1e6 | | 4.50e-3 | 6.33e-6 (1 seed, 1 epoch) | summary.md | No (700x lower) |
| mu grad, N=1e2 / 1e3 / 1e4 / 1e5 / 1e6 | | 2.45e-7 / 3.28e-7 / 1.01e-6 / 3.38e-6 / 9.91e-6 | 2.62e-4 / 1.16e-4 / 2.87e-5 / 1.81e-5 / 3.03e-7 | summary.md | No at 1e2-1e5 (1e3-1e6x higher at 1e2-1e3, 5x at 1e5); 1e6 is below the paper's, but is one epoch |
| alpha grad, N=1e2 / 1e3 / 1e4 / 1e5 / 1e6 | | 5.10e-6 / 8.95e-7 / 2.59e-6 / 8.75e-6 / 6.68e-5 | 5.77e-4 / 1.43e-3 / 1.65e-3 / 2.09e-3 / 4.14e-7 | summary.md | No at 1e2-1e5 (100-1000x higher); 1e6 one epoch only |
| gamma grad, N=1e2 / 1e3 / 1e4 / 1e5 / 1e6 | | 2.74e-6 / 5.77e-6 / 4.09e-6 / 1.14e-5 / 3.83e-5 | 3.83e-3 / 6.03e-4 / 5.18e-4 / 1.14e-3 / 1.50e-3 | summary.md | No (100-1000x higher), also at the single-epoch 1e6 pass |
| Log-lik. error grows ~10x per decade of N (brief "can show") | N=1e2..1e5 | ~10x (3.6e-7 → 4.5e-3 over 4 decades) | about 3x per decade (4.5e-7 → 1.1e-5 over 3 decades); full NLL 1.3e-7 → 5.7e-6 | summary.md | No |
| Scan vs naive, N=1e2 / 1e3 (Table b) | scan32 vs naive32 (own O(N²) autograd, `c2_lib.naive`), 5 seeds | intensity 2.45e-7 / 2.61e-7; gamma grad 1.58e-5 / 1.21e-4 | intensity 2.84e-7 / 3.18e-7; gamma grad 3.72e-4 / 1.37e-5; alpha grad 3.7e-3 / 5.8e-3 | summary.md | Intensity yes; gradients differ (paper alpha 6.1e-6 / 7.4e-7) |

Reference check for my own code (not a paper claim): float64 independent loop `truth64` vs float64 naive formula at N=1e2, 1e3, 5 seeds, all epochs: max error 6.6e-16 (intensity), 2.5e-13 (mu grad), 1.7e-11 (alpha grad), 6.8e-13 (gamma grad), 1.2e-15 (nll) (`errors.csv`, rows `naive64`/`truth64`). The repo scan in float64 vs `truth64` for N≤1e5: max 8.9e-16 (intensity), 4.8e-10 (worst gradient entry), `summary.md`. No L3 verdict is computed here.

## Notes
**What the gaps look like (causes are *likely*, not shown).**
- Intensity and N=1e2 log-lik. reproduce. Intensity matches at every N.
- Gradient gap: the metric is per index with a 1e-12 floor, so entries with small |x*| dominate. In `diagnostics_scan32_vs_seq32.md` the worst entries have |x*| of 1e-5 to 3e-3 (for example alpha grad at N=1e5: 2.09e-3 at |x*|=7.1e-6) and appear at epochs ≥1; the normwise errors are 1e-7 to 5e-4 (gamma grad up to 4.6e-4 at N=1e5). The fit drives gradients toward zero, so small entries are formed by cancellation between the log-sum and integral terms. The paper's data, true parameters, init and gradient parametrisation are not given, so my simulator (mu=0.2, gamma=[0.5,1.5,4.5], branching radius 0.5) may differ in how close to zero the gradients get. Epoch-0-only errors (same file) are lower (mu 5.6e-7 to 2e-5, alpha 1e-6 to 4e-4 at N≤1e5) but gamma at epoch 0 is still 3e-5 to 4.7e-4, above the paper's 1e-5-level numbers at N ≥ 1e4.
- Gamma gradient, observation for L3 (no verdict): at N=1e5 scan32 vs `truth64` is at most 7.0e-7, while seq32 vs `truth64` is 1.1e-3 (`summary.md`). In this setup the gap to the sequential reference comes mainly from the reference (its absolute-time gamma recurrence, L1), not from the scan. I did not test that at paper settings.
- Log-lik. gap: the paper's growth (3.6e-7 to 4.5e-3) is not seen. The paper does not state T or the parameters; a per-event versus summed log-lik. does not change a relative error. Cause not determined.
- The scan result at N=1e6 is one epoch from the initial parameters, so it is not comparable to the paper's maximum over 10 epochs and 5 seeds.

**Deviations from the authors' setup (all inside the brief).**
- No experiment scripts exist (L1): all drivers are new (`work/c2_run.py`, `work/c2_lib.py`). Simulator parameters are my choice (unstated in the paper): mu=0.2 per node, gamma=[0.5,1.5,4.5], alpha[k]=A/3 with A uniform(0,1) scaled to spectral radius 0.5; model init = the repo defaults (alpha 0.01-0.1 random, mu random in [0,0.1]) with gamma initialised at the true values, `gamma_param=True`. Simulator is exact thinning in numba rather than the library's `simulate` (which has the 1.01 acceptance slack and O(N²) concatenation). Check against the library's `simulate` (`work/sim_check.py`, log `logs/sim_check_*.log`, same true parameters, T=250, 3 seeds, about 1000 events each): event rate library 4.03 per unit time vs mine 4.04 (ratio 1.003); per-node shares differ by at most 9.5% (within the brief's 20%). Done, passes.
- Sequential reference = repaired copy `work/seq_ref.py` (changes in `work/CHANGES.md`: missing imports, intensities recorded, 6 returned grads). The math is unchanged. It is not the authors' runnable baseline (theirs does not import). The integral term is shared by scan and sequential (repo `HawkesIntegratedExcitation` plus mu·T), as the sequential class's own `integrated_excitation=True` branch has the opposite alpha orientation. So NLL and gradient errors are only the log-sum difference.
- The per-epoch loop is my own (`fit()` calls `nll()` internally and gives no hook for per-epoch comparisons). It copies `fit()`'s steps: `zero_grad`, `model.nll`, `backward`, Adam step. At epoch 0 my leaf-based scan NLL equals `model.nll` exactly (printed `sanity:` lines in the log).
- Naive comparison run only for N ≤ 1e3 (the grid has 1e2, 1e3, 1e4; the brief allows up to 5000, so N=1e4 is omitted). N=1e6: one forward+backward (brief's reduced scale), scan64 not run there.
- Extra quantities saved for L3 (per unit): float64 scan (A) and `truth64` errors, per-seed, per-epoch, with argmax index and |x*| (`errors.csv`), raw NLL scalars (`scalars.csv`), gradient arrays (`grads/*.npz`).
- Not run (brief): C1, C3, C4 absolute numbers; no allowed reductions were needed (quick took 13 s, full 14.5 min of the 4 h cap).

**Brief limits on these results (copied).**
- can show: whether the App. D error tables (intensity, gradient and log-likelihood columns) are reproduced up to N=10^5 with 5 seeds, and whether the log-likelihood error grows about 10x per decade of N. Also whether the pinned commit (which has a "gamma grad fix" near the head, L1) gives gradient errors in the paper's range.
- cannot show: the maximum over 5 seeds at N=10^6 (only 1 seed), the naive comparison at N=10^4, or bitwise agreement with the paper's runs (the seeds are unknown, and GPU atomics versus the CPU change the rounding).

**Strength.** Intensity: reproduced at all N, 5 seeds, strong (margin about 25x under 1e-5). Gradient and log-lik. tables: not reproduced. Pinned commit gives gradient errors outside the paper's range in this setup, with the reservation that simulator, init and the gradient parametrisation are my choices and the maximum is set by near-zero entries.

**Failures.** None. No run died; no log with errors.
