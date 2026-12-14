# L3 test: Massively Parallel Exact Inference for Hawkes Processes (2604.01342)

Scope (user, 2026-12-14 UTC): **C3 only**, one test, on this Mac's CPU (Apple M1 Pro, 16 GB, CPU only, no MPS),
at most about 2 hours of runtime. C1, C2 and C4 are not tested at L3.

## C3: Exactness: the scan matches the sequential recurrence to float32 precision
- **Claim under test (quoted):** "across all sequence lengths, the maximum relative error compared to the sequential
  implementation is less than $10^{-5}$ for the intensity and less than $10^{-4}$ for the gradients. This indicates
  that our implementation is also exact in practice" (§4.4); "it computes the exact likelihood without any additional
  assumptions or approximations" (Abstract); Table 4a (App. D).

### Hypotheses (from L1/L2)
- **H1, `numerics` (reference bug, not a scan error).** L2 found that the Table 4a log-likelihood gap comes from the
  authors' sequential reference, which indexes α transposed in its integral (`ae72972:src/hawkes/models/hawkes_nll_function.py:461`).
  Expectation: against a **correct** sequential reference, the scan log-likelihood and the μ and α gradients agree
  to float32 precision.
- **H2, `numerics` (absolute-time γ-gradient).** The paper-era scan computes the γ-gradient as
  $\gamma L_i + (1-\gamma t_i)R_i$ from absolute times (`ae72972:src/hawkes/models/hawkes_nll_function.py:285-316`).
  In float32 this cancels catastrophically as $t_i$ grows. L2 saw a γ-gradient gap of 2.59e-2 already at epoch 0 at N = 10⁶.
  Expectation: this gap is a **real error of the scan's γ-gradient** (not of the reference, and not only an
  artefact of the per-index metric). It grows with N (i.e. with T). The authors' later Δt form (Eq. 13, HEAD
  `52b7bbf`, `src/hawkes/models/hawkes/_hawkes_nll.py:208-248`) removes it, and so does running the same code in float64.

### Exact test
- **Data.** Same as L2: `work/gen.py`, `appd_params(seed)`, exact cluster simulation in float64, cast to float32, M = 10, K = 3.
  - Seeds 0–4 at N = 10², 10³, 10⁴, 10⁵.
  - **N = 10⁶: seed 0 only, and only if the 2-hour budget allows** (it runs last).
  - Ties from the float32 cast are kept. All methods, including the reference, use the recurrence's convention: an event
    with a smaller index counts as "before", even at an equal time (weight $e^0 = 1$). This is the likelihood the scan
    and the sequential recurrence define. The naive reference's tie convention (`dt > 0`) is out of scope (L2 settled it).
- **Parameter path.** As in L2 (`work/c3_correctness.py`): HawkesFullRank defaults (μ, α = 0.1) and γ init
  (0.5, 1.0, 5.0). 10 epochs of Adam (lr 0.1) on the paper-era scan loss plus the off-diagonal L1 hinge (λ₁ = 0.01, h = 0.05).
  Before each optimizer step, every method below is evaluated on the **same** parameter values (copied as raw
  softplus-inverse values).
- **Methods compared.**
  1. **S-old:** the authors' scan at `ae72972`, float32, unchanged (`intensity_implementation="parallel"`). This is the code the paper ran.
  2. **S-new:** the authors' scan at HEAD `52b7bbf`, float32, unchanged (`Hawkes.nll`, Eq. 13 γ-gradient).
  3. **Q-old:** the authors' sequential recurrence at `ae72972`, float32, with **one change**: the integral term indexes
     α as `alpha[:, m, :]` instead of `alpha[:, :, m]` (line 461). The copy goes in `work/`, with the change noted.
     Run at N ≤ 10⁵ only (about 210 s/epoch at 10⁶, L2).
  4. **S-old-64 (control):** the same `ae72972` scan with the model and times cast to float64. If the authors' code cannot
     run in float64 unchanged, this control is dropped by a dated amendment before the run.
  5. **R64 (reference):** our own **float64 sequential recurrence**, independent of the authors' code.
     - It is written in `work/` (numba, or numpy if numba is unavailable).
     - It indexes α as [k, source, destination].
     - Gradients of the per-event objective $-\mathcal{L}/N$ with respect to μ, α and γ are derived by hand in the
       Δt form, then mapped to the raw-parameter gradients through softplus′ = sigmoid in float64.
- **Reference gate (must pass before any comparison counts).** R64 is checked against float64 **autograd of the direct
  O(N²) sum** (our own code, same tie convention) at N = 100 and 1000, seeds 0–1, epochs 0 and 9. The check covers log-likelihood,
  intensity and all gradients. If max per-index relative error > 1e-10, R64 is fixed before going on. Results are logged.
- **Metrics.** Each is computed per seed, epoch and N, and maximised over epochs and seeds, as in App. D:
  - **Per-index (paper's metric):** $\max_j |x_j - x^*_j| / (|x^*_j| + 10^{-12})$, with $x^*$ = R64.
  - **Normwise:** $\max_j |x_j - x^*_j| / \max_j |x^*_j|$.
  - Quantities: intensity at every event; log-likelihood (the scalar `nll`); gradients of μ, α and γ (raw parameters, as `.grad`).

### Rule (written 2026-12-14 UTC, before any run)
Thresholds: intensity **1e-5** and gradients **1e-4**, the paper's (§4.4). All rules use S-old vs R64, the code the paper ran,
over N = 10²…10⁵, 5 seeds × 10 epochs (plus N = 10⁶ seed 0 where Part B says so).

**Log-likelihood: reported, not judged.** The quoted claim bounds only intensity and gradients, and Table 4a itself reports
6.48e-4 and 4.50e-3 at N = 10⁵ and 10⁶. The log-likelihood error of every method vs R64 (per-index = scalar relative
error) is reported at every N. It does not enter any pass/fail below.

**Part A: scan intensity and μ/α gradients (H1).** Exactly one outcome applies:
- **A-holds:** S-old vs R64 per-index error is below the threshold at every N for the intensity and the μ and α gradients.
- **A-normwise:** not A-holds. Every per-index value over the threshold has a normwise value below the threshold, and
  every entry over the threshold has $|x^*_j| < 10^{-3}\max|x^*|$ (a near-zero reference entry inflates the paper's metric).
- **A-fails:** neither of the above.

**Part B: the γ-gradient gap at large N (H2).** Uses the S-old vs R64 **normwise** γ-gradient error, max over epochs, per seed. Exactly one outcome applies:
- **B-real** (C3's "<1e-4 for the gradients" does not hold for γ): > 1e-4 in at least 3 of 5 seeds at N = 10⁵, or > 1e-4 at N = 10⁶ seed 0 (if run).
- **B-not-real** (an artefact of the reference or the metric; then the L2 gap belongs to the sequential reference, checked
  through Q-old vs R64): ≤ 1e-4 at every N and seed that was run, N = 10⁶ included if run.
- **B-inconclusive:** every other case. Examples: 1–2 seeds above 1e-4 at N = 10⁵ while N = 10⁶ was not run or was ≤ 1e-4;
  or above 1e-4 at some N < 10⁵ but not B-real.
- **Attribution** (reported, not part of pass/fail). The cause is the absolute-time float32 formula if both of these hold:
  (i) S-new vs R64 and S-old-64 vs R64 are both ≤ 1e-4 normwise where S-old is > 1e-4;
  (ii) Q-old shows a γ error of the same order (it shares the formula).
- The per-index γ number is reported next to the normwise one.

**C3 verdict** (covers every combination of A and B):

| | B-not-real | B-inconclusive | B-real |
|---|---|---|---|
| **A-holds** | holds | inconclusive | does not hold (paper-era code) |
| **A-normwise** | holds, with a caveat about the paper's metric | inconclusive | does not hold (paper-era code) |
| **A-fails** | does not hold | does not hold | does not hold (paper-era code) |

When the verdict is "does not hold (paper-era code)", it also says whether HEAD's Eq. 13 code (S-new) meets the same bound.

**Strength.**
- **Strong:** the deciding value is at least 3× away from its threshold in every seed.
- **Weak:** it lies within 3× of the threshold, or seeds disagree.
- With 1 seed at 10⁶, any 10⁶-only conclusion is at most moderate.

### Run plan and budget
- New stages are added to `work/run.sh`. The L2 stages (`quick`, `c2`, `c1`, `c3`) stay unchanged, because `L2_reproduce.md` and the Colab notebook use them.
- `work/run.sh l3-quick`: gate + seed 0 at N = 10²…10⁵ (*estimated* ≈ 10 min). This is a smoke run; the verdict comes from `l3-full`.
- `work/run.sh l3-full`: gate + seeds 0–4 at N = 10²…10⁵, then N = 10⁶ seed 0 if the elapsed time is under 90 min.
  - *Estimate:* ≈ 30 min. Q-old dominates at about 17 s/epoch at 10⁵ (L2 log).
  - At 10⁶: S-old, S-new and S-old-64 at about 3–10 s/epoch each, and R64 under 5 s. About 5–10 min.
- `torch.set_num_threads(1)`, as in L2.
- Output: `results/<UTC time>_<mode>/` (per-run JSON, `summary.csv`, `VERDICT.txt`). Logs: `logs/l3_<mode>_<UTC time>.log`.
- New dependency: `numba` in the `work/` uv project (lock updated).

- **Amendments:**
  - **2026-12-14 03:40 UTC, after the `l3-quick` smoke run (`logs/l3_l3-quick_20261214T033302Z.log`) and before `l3-full`. Reporting only; no threshold, metric or outcome rule changed.**
    - The smoke run showed the α-gradient per-index error above 1e-4 at N ≥ 10⁴ for both float32 scans.
    - The full run therefore also records **S-old vs Q-old**: the paper's own comparison, scan against the authors' sequential recurrence with the α index fixed.
    - It is reported next to Q-old vs R64. This shows whether the paper's Table 4a gradient numbers reproduce against a correct float32 reference, and whether a float32 sequential recurrence meets the per-index bound against float64 at all.
    - Not part of pass/fail.
- **Runs.**
  - **Verdict run:** `l3-full`, 1144 s on the Apple M1 Pro CPU, 1 thread (`logs/l3_l3-full_20261214T033703Z.log`, `logs/hardware_local_20261214T033705Z.txt`). Results are in `results/20261214T033705Z_l3-full/`: `VERDICT.txt`, `summary.csv`, `per_seed.csv`, `raw/*.json` and `gate.json`. N = 10⁶ ran because the elapsed time was 1013 s < 5400 s.
  - **Smoke run:** `l3-quick`, 208 s (`logs/l3_l3-quick_20261214T033302Z.log`, `results/20261214T033304Z_l3-quick/`). It is not used for the verdict.
  - **Reference gate:** passed. R64 vs float64 autograd of the direct O(N²) sum has a worst per-index error of **6.0e-13** (`gate.json`).
- **Results.** Ours = S-old (paper-era scan, float32) vs R64, the max over 5 seeds × 10 epochs (1 seed at 10⁶). "Paper" is Table 4a, scan vs the authors' sequential recurrence. Source: `results/20261214T033705Z_l3-full/VERDICT.txt` and `summary.csv`, unless another file is named.

  | Setting | Paper (Table 4a) | Ours: S-old vs R64 | Source file |
  |---|---|---|---|
  | Intensity, per-index, N = 10²/10³/10⁴/10⁵/10⁶ | 2.34e-7, 2.45e-7, 3.21e-7, 3.86e-7, 4.39e-7 | 2.31e-7, 2.48e-7, 2.80e-7, 3.23e-7, 4.1e-7 (10⁶, `summary.csv`) | `VERDICT.txt`, `summary.csv` |
  | μ gradient, per-index | 2.45e-7 … 9.91e-6 | 6.69e-5, 2.51e-6, 6.23e-6, 1.33e-5 (10²…10⁵) | `VERDICT.txt` |
  | **α gradient, per-index** (Part A) | 5.10e-6, 8.95e-7, 2.59e-6, 8.75e-6, 6.68e-5 | **3.68e-4, 1.11e-4, 1.44e-2, 2.01e-2** (10²…10⁵); 42 epoch values over 1e-4 | `VERDICT.txt` |
  | α gradient, normwise | — | 1.13e-6, 8.0e-7, 2.17e-6, 1.65e-5 | `VERDICT.txt` |
  | **γ gradient, normwise, per seed** (Part B) | per-index 2.74e-6 … 3.83e-5 | N = 10⁴: 1.43e-4–2.61e-4 (5/5 seeds > 1e-4); **N = 10⁵: 1.08e-3, 3.20e-3, 2.01e-3, 1.22e-3, 2.07e-3 (5/5)**; **N = 10⁶: 8.05e-2** (already at epoch 0) | `VERDICT.txt`, `per_seed.csv`, log line `seed=0 N=1000000 ep=0` |
  | Log-likelihood (reported, not judged) | 3.58e-7 … 4.50e-3 | 1.62e-7, 1.62e-7, 1.66e-7, 3.29e-7, 6.83e-7 | `VERDICT.txt` |

  Attribution and controls (reported, not judged), max over seeds × epochs, same source:

  | Quantity, N = 10² / 10³ / 10⁴ / 10⁵ / 10⁶ | S-old | S-new (HEAD, Eq. 13) | S-old-64 (float64) | Q-old (float32 sequential, α fixed) |
  |---|---|---|---|---|
  | γ grad, normwise vs R64 | 6.6e-5 / 1.2e-4 / 2.6e-4 / 3.2e-3 / 8.1e-2 | 3.1e-7 / 3.5e-7 / 2.1e-7 / 2.6e-7 / 5.2e-7 | 1.2e-7 / 1.4e-7 / 7.1e-8 / 8.9e-8 / 6.9e-8 | 5.3e-5 / 9.7e-5 / 3.0e-4 / 3.0e-3 / not run |
  | α grad, per-index vs R64 | 3.7e-4 / 1.1e-4 / 1.4e-2 / 2.0e-2 / 5.2e-2 | 1.9e-4 / 1.2e-4 / 1.4e-2 / 2.0e-2 / 5.2e-2 | 8.5e-5 / 3.7e-5 / 1.0e-3 / 8.0e-5 / 3.7e-5 | 3.1e-4 / 6.2e-5 / 1.2e-3 / 2.8e-4 / not run |
  | α grad, per-index on entries with \|x*\| ≥ 1e-3·max (`perindex_big`) | 5.4e-5 / 1.1e-4 / 4.0e-4 / 1.3e-3 / 5.6e-3 | 4.5e-5 / 8.3e-5 / 4.9e-4 / 1.3e-3 / 5.6e-3 | 2.4e-5 / 6.5e-6 / 9.6e-6 / 8.2e-6 / 4.7e-6 | 2.5e-5 / 8.9e-6 / 2.9e-5 / 1.5e-5 / not run |
  | α grad, normwise vs R64 | 1.1e-6 / 8.0e-7 / 2.2e-6 / 1.7e-5 / 8.3e-5 | 1.1e-6 / 6.7e-7 / 2.2e-6 / 1.7e-5 / 8.3e-5 | ≤ 2.1e-7 | 3.4e-7 / 4.6e-7 / 1.3e-6 / 7.5e-6 / not run |
  | Log-likelihood vs R64 | 1.6e-7 / 1.6e-7 / 1.7e-7 / 3.3e-7 / 6.8e-7 | 1.6e-7 / 2.4e-7 / 3.3e-7 / 4.0e-7 / 1.7e-7 | ≈ 1.7e-8 | 2.7e-7 / 4.0e-6 / 5.4e-5 / 7.4e-4 / not run |

  S-old vs Q-old, the paper's own comparison with the α index fixed (amendment, reported only), per-index at N = 10²…10⁵:
  - intensity 2.2e-7 … 4.0e-7;
  - log-likelihood 3.3e-7, 4.1e-6, 5.4e-5, 7.4e-4 (Table 4a: 3.58e-7, 6.15e-6, 7.92e-5, 6.48e-4);
  - α grad up to 1.98e-2;
  - γ grad up to 1.98e-2 (`VERDICT.txt`).
- **Verdict: does not hold (paper-era code)** [A-fails, B-real], by the rule as written.
  - **Part B (γ gradient) is strong and decides the verdict.**
    - At N = 10⁵, all 5 seeds are 11–32× above the 1e-4 bound (normwise, which is the lenient metric).
    - At N = 10⁶ (1 seed) the error is 8.05e-2 at epoch 0. It grows about 10× per decade of N from 10⁴.
    - The attribution conditions hold:
      - The same paper-era code in float64 (S-old-64) and the HEAD Eq. 13 scan (S-new) are both ≤ 5.2e-7 at every N.
      - The authors' float32 sequential recurrence (Q-old) has the same error as the scan (3.0e-3 at 10⁵).
    - So the cause is the absolute-time γ-gradient formula in float32 ($\gamma L_i + (1-\gamma t_i)R_i$, `ae72972:src/hawkes/models/hawkes_nll_function.py:285-316`), which the scan and its reference share. That is why Table 4a, which compares the two, could not see it.
  - **Part A (α gradient per-index) fails. It is moderate as evidence against the scan, because only part of the failure is specific to the scan.**
    - By the rule's strength definition the failure is strong:
      - every seed's worst value is at least 3× over the bound (7.7e-4 to 2.0e-2, `per_seed.csv`);
      - the flagged values include entries that are not near zero (`perindex_big` 4.0e-4 at 10⁴ and 1.3e-3 at 10⁵), so the A-normwise exemption does not apply.
    - Part of the failure is the paper's metric, not the scan.
      - The largest per-index values (1.4e-2, 2.0e-2) sit on near-zero entries.
      - The authors' float32 sequential recurrence (Q-old, 1.2e-3) and the float64 control (S-old-64, 1.0e-3 at 10⁴) also exceed 1e-4 per index, but only on near-zero entries.
      - S-old-64's only difference from R64 is that it computes softplus of the raw parameters in float64, about 1e-7 relative (*inferred*, from its intensity error of about 1e-7).
      - *Inferred:* those near-zero entries are a near-cancellation of the log-sum and integral terms. They are too sensitive for a 1e-4 per-index bound against float64.
    - Part of the failure is specific to the scan.
      - On entries that are not near zero (≥ 1e-3·max), both float32 scans reach 4e-4 (10⁴) and 1.3e-3 (10⁵): S-old, and S-new with the same values.
      - On the same entries, Q-old stays ≤ 2.9e-5 and S-old-64 ≤ 2.4e-5.
      - *Inferred:* the scan's reordered float32 accumulation loses more precision on these entries than the sequential loop. This is the "small numerical differences" the paper mentions (§4.4), and it is larger than the paper's bound.
    - Normwise, the scan's α gradient is within 1.7e-5 at N ≤ 10⁵, and 8.3e-5 at 10⁶ (1 seed). That is below 1e-4 but within 1.2× of it at 10⁶.
  - **What holds strongly:**
    - Intensity is within 4.1e-7 at every N, 24× below the 1e-5 bound, in every seed.
    - The μ gradient is below 1e-4 per index at every N.
    - The scan log-likelihood is within 6.8e-7 at every N, including 10⁶.
- **Kind of problem:** `numerics`.
  - The paper-era γ-gradient subtracts large absolute-time terms in float32, so its error grows with T and reaches 8e-2 at N = 10⁶.
  - The paper's correctness check could not catch this, because its reference (the sequential recurrence) uses the same formula. Against an independent float64 reference, the γ-gradient part of "less than 10⁻⁴ for the gradients" fails from N = 10⁴ upward.
  - The growing log-likelihood column of Table 4a (up to 4.50e-3) is an error of the authors' float32 sequential reference, not of the scan:
    - With the α index fixed, Q-old vs R64 is still 7.4e-4 at N = 10⁵. *Inferred:* the cause is its running float32 sum over events.
    - The scan itself is within 6.8e-7.
- **Where the claim holds:**
  - **Intensity:** exact to float32 precision at every N and seed (≤ 4.1e-7).
  - **Log-likelihood of the scan:** ≤ 6.8e-7 up to N = 10⁶.
  - **μ gradient:** per-index below 1e-4 everywhere.
  - **α gradient:** normwise ≤ 1.7e-5 at N ≤ 10⁵.
  - **γ gradient of the paper-era code:** only for short sequences (≤ 6.6e-5 normwise at N = 10², 1.2e-4 at 10³).
  - **HEAD code (`52b7bbf`, Eq. 13), which is what the paper's text describes:** its γ gradient is within 5.2e-7 normwise at every N up to 10⁶, so the γ problem is fixed there. Its α gradient behaves like the paper-era scan's: per-index failures up to 2.0e-2 at N ≤ 10⁵, up to 1.3e-3 on entries that are not near zero, and normwise ≤ 1.7e-5.
- **Rerun:** `bash papers/2604.01342/work/run.sh l3-quick` (smoke run, about 4 min); `bash papers/2604.01342/work/run.sh l3-full` (verdict run, about 19 min on an M1 Pro).
- **Code** (all in `work/`; the authors' code is imported unchanged from `src_ae72972/` and `src_52b7bbf/`):
  - `r64.py`: the reference, plus the autograd gate.
  - `l3_old.py`: S-old, Q-old (the one-line copy-and-fix is marked `CHANGED` in `QOldFixed.forward`), S-old-64 and the gate.
  - `l3_new.py`: S-new, in a separate process, because both commits are named `hawkes`.
  - `l3_verdict.py`: applies the rule.
  - `run.sh`: stages `l3-quick` and `l3-full`.
  - `pyproject.toml` / `uv.lock`: `numba` 0.68.1 added.
