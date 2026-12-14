# L1 code audit: Massively Parallel Exact Inference for Hawkes Processes (2604.01342)

## Code
- Source: https://github.com/ahmrr/HawkesTorch, commit `52b7bbf1843d65ff2328bf4c803cc5834c60c8b3` (HEAD of `main`, 2026-11-26), found via paper link (footnote in the Introduction, `main.tex:141`).
- The repository has later commits than the arXiv ID and several branches. Two versions matter here:
  - **HEAD `52b7bbf`** (cloned and pinned). Includes "gamma grad fix" (`858dc43`, 2026-11-02) and a CUB scan backend (`f201c23`, 2026-10-30). Its γ-gradient matches App. A of the fetched paper (Eq. 13, `main.tex:705`, $L_i = e^{-\gamma\Delta t_i}L_{i-1} + \Delta t_i R_i$). **But its reference (naive, sequential, autograd) implementations cannot run** (see flags).
  - **Branch `old/paper-version`, commit `ae72972`** (2025-12-08). This is the only version where all four Fig. 2 configurations can be selected through `HawkesRuntimeConfig` (`ae72972:src/hawkes/models/hawkes_base.py:376-405`). Its γ-gradient uses absolute times, not the paper's Eq. 13 (see C3 flag). *Inferred:* the figures and tables were produced around this commit (the paper cites a dataset snapshot from 2025-11-14, `main.tex:589`), but the repository does not say which commit was used.
- File paths below are at HEAD `52b7bbf` unless prefixed `ae72972:`. `README.md:78`: "PyTorch Blelloch scan ... This is also the implementation that we use in our paper to produce all figures and experiments."
- **No experiment scripts exist on any branch.** I listed every file ever added on any ref (`git log --all --diff-filter=A`). None of them builds the hub-and-spoke scaling data, times Figs. 1/2/4/5, runs the App. D correctness check, or preprocesses MemeTracker or Chicago. `git grep` for `memetracker|chicago|lazy|524288|262144|set_num_threads|synchronize` over all branches finds none of these terms in library code. The only match is `cuda.synchronize` in a scratch benchmark, `ae72972:temp.py:108`.

## Paper vs code
| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| all | Precision | "single-precision floating-point arithmetic (float32)" (`main.tex:415`) | No dtype set anywhere. Simulated times are built as default-float32 tensors (`hawkes_base.py:144,202`; `ae72972:src/hawkes/models/hawkes_base.py:133,172`). The CUB path accepts float64 (`_cub_scan.py:70`). | Yes (by default) |
| all | Optimizer / lr | Adam, lr 0.1 (`main.tex:415`) | Adam at `hawkes_base.py:245`. Library default lr is **0.01** (`config.py:26`; `ae72972:src/hawkes/utils/config.py:26`). Only the example sets 0.1 (`ae72972:examples/fit_model.py:85`). | Unverifiable: the runs' configs are not released |
| all | Penalty | $\lambda_1=0.01$, $h=0.05$, off-diagonal only (`main.tex:169,415`) | Paper-version: off-diagonal hinge L1 (`ae72972:src/hawkes/models/hawkes_base.py:244-253`), but defaults are l1 0.01, hinge **1**, **nuclear-norm 0.01** (`ae72972:src/hawkes/utils/config.py:27-29`). The example sets hinge 0.05 and nuc 0 (`ae72972:examples/fit_model.py:87-88`). HEAD: `HawkesPenalty` default `penalize_alpha_diag=True` (`hawkes_base.py:29`), weight 0 (`penalty.py:22`). | Unverifiable; the defaults differ from the paper |
| all | Parameterisation | softplus on μ, α, γ (`main.tex:173`) | `transformation=config.SOFTPLUS` (`hawkes.py:22,61,71`) | Yes |
| all | Objective | $-\mathcal{L}/N$ + penalty (`main.tex:167-170`) | `return -(nll_log_sum - nll_integral) / seq.N` (`hawkes_base.py:383`) | Yes |
| C1, C2 | Scan algorithm | Blelloch (§4.2, App. C) | Default `"blelloch"` (`config.py:59`, `_torch_scan.py:8`). It pads to the next power of two (`_torch_scan.py:108-115`). | Yes |
| C1, C2 | Epochs | 1000 (`main.tex:419,432`) | `FitConfig.num_steps=1000` default (`config.py:23`). The example uses 4000 (`ae72972:examples/fit_model.py:82`). | Yes (by default) |
| C1, C2 | Epoch timing | "average epoch time" (Figs. 1, 2) | `time.perf_counter()` around zero_grad/forward/backward/step (`hawkes_base.py:258,276`), with no `torch.cuda.synchronize()`. The NaN check `torch.isnan(p.grad).any()` in an `if` forces a sync before `optimizer.step()` (`hawkes_base.py:268-272`). Only the optimizer step can spill into the next epoch's timing. | Yes (adequate) |
| C1, C2 | Peak memory | "peak memory usage" | `torch.cuda.reset_peak_memory_stats()` / `max_memory_allocated()` (`hawkes_base.py:253,304`) | Yes |
| C2 | Batch size | $2^{19}$ (Fig. 1 caption, `main.tex:426`); real data $2^{18}$, "halve it if needed" (`main.tex:415`) | `FitConfig.batch_size=None` (no batching) by default (`config.py:24`). No code chooses $2^{19}$ or $2^{18}$, and nothing halves on OOM. | Unverifiable (not in code) |
| C2 | Constant memory via batching | "forward pass must immediately be followed by its backward pass ... each batch's stored intensities and derivatives are discarded after its backward pass" (App. B, `main.tex:742`) | Forward runs **all** batches, then backward runs all batches (`_hawkes_nll.py:42-79` then `116-145`). It keeps `intensity_at_events` [N] and `gamma_derivatives_at_events` [N,K] for the whole sequence (`_hawkes_nll.py:35-38,86-93`). The integral is also batched, though the paper says unbatched (`_hawkes_nll.py:268-275` vs `main.tex:744`). | Partial: per-batch working memory is constant, but there is an O(N) term (*inferred* ≈28 B/event at K=3, ≈1.9 GB at $N=2^{26}$; small next to 47.31 GiB) |
| C2 | Synthetic data | hub-and-spoke, one row of $\mathcal{A}$ = 0.1, hub μ=0.1, γ=1.5, K=3, $N=2^{10}..2^{26}$, $M=125..2000$ (`main.tex:419`) | Only an example: hub row **0.9**, hub μ 0.1, γ 1.5, **K=1** (`ae72972:examples/simulate_data.py:73-80`). The simulator appends one event at a time with `torch.cat` (`hawkes_base.py:201-202`), which costs O(N²) in copying. *Inferred:* it is impractical for $N=2^{26}$, so the scaling data came from unreleased code. | No / not released |
| C1 | Naive baseline | direct sum over previous events, O(N²) (`main.tex:432`) | Builds a dense [N,N,K] tensor and uses autograd gradients (`ae72972:src/hawkes/models/hawkes_base.py:766-800`; HEAD `_hawkes_reference.py:343-376`). | Yes |
| C1 | Sequential baseline | recurrences (3), (12), (13), on GPU and on CPU with 64 cores (`main.tex:432`) | Python `for i in range(seq.N)` loop, about 10 small torch ops per event in forward and about 20 in backward. No JIT, compile or C++ (`ae72972:src/hawkes/models/hawkes_nll_function.py:442-461,504-553`). The γ state uses **absolute** $t_{i-1}$ (`:527`) and $(1-\gamma t_i)$ (`:538`), not Eq. 13's $\Delta t_i R_i$. No `torch.set_num_threads` anywhere. | Partial: the loop matches, Eq. 13 does not |
| C1 | Autograd scan baseline | "PyTorch's default autograd gradients" (`main.tex:432`) | Unbatched `intensity_at_events` with `autograd_safe=True` (`ae72972:src/hawkes/models/hawkes_base.py:391,603`). The scan is the global default, Blelloch (`ae72972:src/hawkes/utils/config.py:57`, `_torch_scan.py:8`). | Yes (Blelloch, not Hillis-Steele) |
| C1 | Our method (manual grads) | prefix scan + manual gradients, batching | `HawkesLogSumIntensity` / `HawkesIntegratedExcitation` (`ae72972:src/hawkes/models/hawkes_nll_function.py:16-414`; HEAD `_hawkes_nll.py:12-329`) | Yes |
| C1 | Hardware | A100 80GB; Xeon 8580, 64 cores (`main.tex:415`) | Device chosen by the caller. No hardware-specific code. | n/a |
| C3 | Exactness reference | sequential recurrence (Eqs. 3, 12, 13) and naive; M=10, K=3, 5 seeds, N=10²..10⁶, 10 epochs (`main.tex:845-853`) | Paper-version scan γ-grad uses absolute times: `exp_dti * ti1 * alpha_mi` and `(1 - gamma * ti_b) * intensity_states_b` (`ae72972:src/hawkes/models/hawkes_nll_function.py:285-316`). This is **the same formula** as the sequential reference (`:524-540`). HEAD scan uses Eq. 13 (`_hawkes_nll.py:208-248`) but the HEAD sequential reference still uses the absolute-time form (`_hawkes_reference.py:541-557`). No script for App. D. | No: the formula in the paper is not what the paper-era code compares |
| C3 | Seeds | 5 seeds (`main.tex:845`) | Only a fixed `torch.manual_seed(42)` when `deterministic_sim` (`hawkes_base.py:72-75`). No seed loop. | Unverifiable |
| C4 | MemeTracker | K=1, 1000 epochs, ten subsets, batch $2^{18}$ (`main.tex:415,538`); Table 2 (`main.tex:546-566`) | Nothing: no loader, no subset selection, no preprocessing, no Lazy MHP code. | Not released |
| C4 | Lazy MHP baseline | "obtained from [nickel_modeling_2021]" (`main.tex:546`) | Not in code (copied numbers) | n/a |

## Flags
- **`weak_baseline`** (C1): **confirmed.**
  - The sequential baseline is an interpreted Python loop over events. Each iteration launches about 10 (forward) and about 20 (backward) tiny tensor ops on [K, M] tensors (`ae72972:src/hawkes/models/hawkes_nll_function.py:442-461,504-553`), so its cost is per-op dispatch / kernel-launch overhead, not arithmetic.
  - Nothing is compiled (no `torch.compile`, TorchScript, Numba or C++), and no `set_num_threads` call exists. The 64 CPU cores cannot help, as the paper itself says (`main.tex:432`).
  - The GPU sequential run launches tiny kernels one event at a time.
  - *Inferred:* a compiled O(N·K·M) loop would be orders of magnitude faster than this baseline. The Fig. 2 gap therefore measures scan vs. Python-dispatch overhead, not scan vs. a good sequential implementation.
- **`unequal_tuning`** (C1, autograd baseline): **confirmed (likely), open on the run config.** The autograd baseline uses the global scan default, Blelloch (`ae72972:src/hawkes/utils/config.py:57`; `ae72972:src/hawkes/models/hawkes_base.py:603`). App. C says Hillis-Steele is faster under autograd (`main.tex:832`). Unless the unreleased run scripts set `prefix_scan_implementation="hillis-steele"` for that run, Fig. 2 used the slower variant.
  - Related: before commit `3a90486` (2025-11-27, "fixed scan implementation selection"), `prefix_scan` took the implementation from a default argument bound at import, so the config setting was ignored (diff of `3a90486`, `src/hawkes/utils/_torch_scan.py`). If the App. C Blelloch-vs-Hillis-Steele runs predate that commit, both curves would be Blelloch. Open.
- **`unequal_tuning`** (C4, Lazy MHP numbers copied): **confirmed.** No Lazy MHP code in the repository; Table 2 caption says the numbers are from [nickel_modeling_2021] (`main.tex:546`).
- **`weak_statistics`** (C1, C2, C4): **open, leaning confirmed.**
  - `fit` returns per-epoch times (`hawkes_base.py:280,334-341`), so the plotted "average epoch time" is a mean over epochs of one run.
  - No code repeats runs or seeds, and there is no seed handling beyond the fixed 42 (`hawkes_base.py:72-75`).
  - The C3 "5 seeds" loop is not in the code.
- **`hardware_dependence`** (C1, C2, C4): **confirmed, as expected.** Wall-clock `perf_counter` timing (`hawkes_base.py:258,276`).
  - Paper-version sets `torch.use_deterministic_algorithms(True)` (`ae72972:src/hawkes/models/hawkes_nll_function.py:10`). HEAD sets it to `False` (`_hawkes_nll.py:9`). This changes the CUDA kernels used (e.g. for `index_add_`), so absolute times also depend on the commit.
  - HEAD adds an optional CUB scan (`_cub_scan.py`) that the README calls "much faster" (`README.md:80`). Not used in the paper (`README.md:78`).
- **`selective_reporting`** (C1 "orders of magnitude" not quantified): **open.** No timing logs or result files are released, so the speedup can only be read from Fig. 2 or re-measured in L2.
- **`selective_reporting`** (C2, powers of two only): **confirmed mechanism.** Blelloch pads every scan to $2^{\lceil\log_2 n\rceil}$ (`_torch_scan.py:108-115`). Hillis-Steele does the same (`_torch_scan.py:48-51`). An unbatched run with $N=2^{k}+1$ scans a sequence of length $2^{k+1}$.
  - *Inferred:* with batching, only the last (partial) batch is padded, so the cost is bounded by one extra batch. The ~2× penalty applies to unbatched runs and to the Fig. 2 autograd baseline.
- **`paper_code_mismatch`** (C2, batch size $2^{19}$ vs $2^{18}$): **open (not in code).** The library default is no batching (`config.py:24`), and no released code sets either value or implements "halve it if needed" (`main.tex:415`).
- **`paper_code_mismatch`** (C2, new: memory and batching order): **confirmed, minor.** App. B says forward/backward alternate per batch and per-batch intensities/derivatives are discarded (`main.tex:742`). The code runs all forward batches, then all backward batches, keeping O(N) arrays (`_hawkes_nll.py:35-38,42-93,116-145`). Working memory per batch is constant, so the C2 shape is unaffected. "Constant memory" is approximate (*inferred* ≈1.9 GB extra at $N=2^{26}$, K=3).
- **`paper_code_mismatch`** (C2, new: synthetic setup): **open.** The only released hub-and-spoke generator uses hub row 0.9 and K=1 (`ae72972:examples/simulate_data.py:73-80`). The paper uses 0.1 and fits K=3 (`main.tex:419`). The generator's per-event `torch.cat` (`hawkes_base.py:201-202`) makes $N=2^{26}$ impractical. The scaling data generator is unreleased.
- **`numerics`** (C3, reference shares formula): **confirmed, and stronger than L0 stated.**
  - In the paper-era code, the scan γ-gradient (`ae72972:src/hawkes/models/hawkes_nll_function.py:285-316`) and the sequential γ-gradient (`:524-540`) both compute $\gamma L_i + (1-\gamma t_i)R_i$ with $L_i$ accumulating $t_{i-1}\alpha$. This is a float32 difference of two terms that grow with absolute time, so "scan vs sequential" (Table 4a) compares two copies of the same cancellation-prone formula.
  - The authors replaced this in `858dc43` ("gamma grad fix", 2026-11-02) with the inter-event form now printed as Eq. 13 (`main.tex:700,705`: "avoiding the issue of subtracting large terms that depend on the absolute time"; `_hawkes_nll.py:208-248`). The HEAD sequential reference was not updated (`_hawkes_reference.py:541-557`).
  - *Inferred:* the Table 4 numbers were produced with the absolute-time formula, but the paper describes the Δt formula.
  - The γ-gradient gap vs. naive in Tables 4b/4c (1.41e-2 at $N=10^4$) is consistent with this cancellation. To test in L3.
- **`numerics`** (C3, `(T - t_i)` in the integral): **confirmed, low risk.** `-torch.expm1(-gamma * (seq.T - ti_b))` and `(seq.T - ti_b) * exp(...)` in float32 (`_hawkes_nll.py:274,308,318-319`). Here the subtraction is of the observed absolute times themselves. Its error is the float32 rounding of $t_i$ (relative ~6e-8 of $T$), multiplied by a decaying exponential, so only events near $T$ matter. *Inferred* to be small.
- **`numerics`** (C3, new: float32 event times create ties): **open.**
  - Simulated times are stored as float32 (`hawkes_base.py:144,202`). At $T\sim10^6$ the float32 spacing is 0.0625–0.125, comparable to the kernel time scale $1/\gamma\approx0.67$, so distinct events can share a timestamp.
  - The naive reference excludes ties (`valid = dt > 0`, `ae72972:src/hawkes/models/hawkes_base.py:783`). The recurrence/scan counts an earlier-indexed simultaneous event with weight $e^{0}=1$ (`hawkes_base.py:493-510`).
  - So naive and scan compute different likelihoods whenever ties exist. This also matters for real data with timestamps rounded to seconds (Chicago, MemeTracker).
- **`numerics`** (C3, new: sequential log-likelihood indexes α transposed): **open, L2 check.**
  - α is stored as `alpha[k, source, dest]`: the state adds `alpha[:, m_{i-1}, :]` (`hawkes_base.py:495,501`), and the scan integral sums over destinations, `alpha.sum(dim=-1)[:, mi]` (`_hawkes_nll.py:266,275`).
  - The sequential reference's forward integral uses `alpha[:, :, m]` (sum over *sources*) (`ae72972:src/hawkes/models/hawkes_nll_function.py:461`; `_hawkes_reference.py:483`). Its own backward uses `alpha[:, m, :]` (`:547-550`).
  - For a non-symmetric α, the sequential log-likelihood value is then wrong, while its gradients are of the correct likelihood. That conflicts with the small Log-Lik. errors in Table 4a (3.58e-7 at $N=10^2$), unless the App. D script did not use this path. The script is not released.
- **`code_elsewhere`** (new, all claims): **confirmed.** The paper links the library, but none of the experiment drivers, data generators, MemeTracker/Chicago preprocessing or result files are in the repository (any branch). The reference implementations exist only in a runnable state on `old/paper-version`.
  - At HEAD, `_hawkes_reference.py` imports a module that no longer exists (`from .hawkes_nll_function import HawkesLogSumIntensity`, `_hawkes_reference.py:8`; renamed to `_hawkes_nll.py` in `622f6b6`). It uses undefined `Any` (`:449`) and removed `FitConfig` fields (`:42,83-112` vs `config.py:23-30`), and it is not exported (`models/hawkes/__init__.py`).
  - HEAD's `HawkesBase.nll` ignores the `intensity_implementation` and `use_autograd_gradients` flags that `config.py:56,58` still documents (`hawkes_base.py:344-383`).
- **`unstated_cost`**: **cleared.** All configurations do the same work per epoch (one forward/backward over all N events), and Fig. 2 compares per-epoch time.
- **`data_leakage`**: not applicable (no train/test split in any claim).

## For L2
- **Environment:**
  - Python ≥3.11 (`pyproject.toml`; `typing.Self` in `utils.py:3`).
  - `torch` and `matplotlib` unpinned (`pyproject.toml`); no lockfile. *Inferred:* a late-2025 PyTorch (2.8/2.9) for `ae72972`. `torch._higher_order_ops.associative_scan` is only on the unused "pytorch" path.
  - Install into a uv project in `papers/2604.01342/work/` with `PYTHONPATH` pointing at a `git worktree`/archive of the chosen commit in `work/` (never edit `code/`).
  - Use `ae72972` for C1 (all four implementations) and for C3 as the paper ran it.
  - Use `52b7bbf` for C2 timing of the current method, and for C3 with the Eq. 13 γ-gradient. That needs a fixed copy of `_hawkes_reference.py` in `work/` (import path, `Any`, config fields, and α index at `:483`), with each change noted.
  - The paper-version has `use_deterministic_algorithms(True)`, which may error on some CUDA ops. Record which commit each timing uses.
- **Hardware:**
  - C3 (M=10, N≤10⁶) runs on CPU (this Mac is fine).
  - C1/C2/C4 timings need an NVIDIA A100 80GB to compare absolute numbers (Figs. 1, 2; Table 2). Memory at $M=2000$, batch $2^{19}$ is ~47 GiB (`main.tex:421`).
  - The CPU baseline of Fig. 2 needs a many-core x86 box only to match the setting. Core count is irrelevant to the Python loop.
- **Data:**
  - Synthetic: write a vectorised hub-and-spoke generator in `work/` per `main.tex:419` (hub row 0.1, hub μ 0.1, γ=1.5). *Inferred:* the cascade is one generation deep (spokes excite nothing), so it can be simulated exactly without thinning. The released simulator is O(N²). Timing does not depend on the exact event times, but the float32 tie issue does. Generate times in float64, then cast, and record both.
  - App. D: M=10, K=3, 5 seeds; α for the simulation is not stated (write the choice in L2).
  - MemeTracker: Gomez-Rodriguez et al. curated cascades (`main.tex:538`). The source URL is to be located and checked. Subset selection and preprocessing are unreleased, so node and event counts in Table 2 (e.g. Prince William, 2,494 nodes, 32,687,780 events, `main.tex:566`) are the only target to match.
- **Command for each headline number** (no released driver; each is a small script to write in `work/` that calls the library):
  - C2 (Fig. 1, 246.67 s/epoch, 47.31 GiB at $M=2000$, $N=2^{26}$):
    ```
    Hawkes(gamma=torch.tensor([g0]*3), gamma_param=True, base_process=Poisson(2000), device="cuda").fit(seq, FitConfig(num_steps=E, batch_size=2**19, learning_rate=0.1))
    ```
    Read `epoch_times`, `peak_memory_usage` (`hawkes_base.py:334-341`). A handful of epochs (E≈5) suffices for per-epoch time.
  - C1 (Fig. 2): at `ae72972`, `HawkesFullRank(M, gamma, gamma_param=True, runtime_config=HawkesRuntimeConfig(intensity_implementation=X, use_autograd_gradients=Y))` with X∈{general, sequential, parallel}, Y∈{False, True}, `fit(seq, HawkesFitConfig(num_steps=E, learning_rate=0.1, l1_penalty=0.01, l1_hinge=0.05, nuc_penalty=0))`. Run on cuda and cpu, over $N=2^{10}..2^{26}$ until OOM or >86.4 s/epoch. Repeat the autograd case with `prefix_scan_implementation="hillis-steele"`.
  - C3 (Table 4): at `ae72972`, per seed and N, fit 10 epochs with `parallel`. At each epoch compute intensity, log-likelihood and `.grad` with `parallel`, `sequential` and `general` (N≤10⁴). Add an independent float64 naive reference. Repeat at HEAD with the fixed reference.
  - C4 (Table 2): K=1, batch $2^{18}$, per-subset `fit` with E≈5 epochs after rebuilding the subsets. Lazy MHP needs its authors' code (not in this repo).
- **Estimated cost:**
  - C3: ~1 CPU-day. The sequential Python loop at N=10⁶ is *inferred* to be minutes per epoch × 10 epochs × 5 seeds.
  - C2: ~3–6 A100-hours for the $M$×$N$ grid at a few epochs per point.
  - C1: ~4–8 A100-hours (sequential/naive points are capped by the 86.4 s/epoch limit, so measure 1–3 epochs).
  - C4: ~2–4 A100-hours plus a day of data work; exact subset match is unlikely.
  - Total ≈ 10–20 A100-hours.

## Suggested next step
- **C3 deserves L2 and then L3 first.** It is the cheapest (CPU only) and the code shows the most direct problem. In the paper-era code, the scan and the sequential reference share the absolute-time γ-gradient formula that the authors later replaced. The paper describes the replacement (Eq. 13) but its correctness table plausibly comes from the old formula. The sequential log-likelihood also indexes α transposed, and float32 times produce ties on which naive and scan disagree.
  - L2: rerun App. D at `ae72972` to match Table 4.
  - L3: compare both commits against an independent float64 naive reference, with log-likelihood and γ-gradient error vs N up to 10⁶.
- **C1 deserves L2 plus a targeted L3.** The sequential baseline is a Python-dispatch loop and the autograd baseline uses Blelloch.
  - L2: reproduce Fig. 2 ratios at a few N.
  - L3: add a compiled sequential loop (e.g. `torch.compile`/Numba/C++ in `work/`) and the Hillis-Steele autograd variant, and check whether "orders of magnitude" survives at the largest N each finishes.
- **C2 deserves a short L2** (a few epochs at $M=2000$, $N=2^{24..26}$, batch $2^{19}$, plus one non-power-of-two N) on an A100. The code supports linear scaling with bounded per-batch memory, so a strong contradiction is not expected.
- **C4 is low priority for L2.** No data pipeline is released and the Lazy MHP comparison uses copied numbers on other hardware, which the paper itself concedes. Only the "fits 3.2×10⁷ events" part is testable, and it is largely implied by C2.

## Amendments
- **2026-12-14, from L2** (`L2_reproduce.md`):
  - **Settled.** `paper_code_mismatch` (C2, batch 2¹⁹ vs 2¹⁸): measured peak memory reproduces Fig. 1 to 3 decimals with batch **2¹⁸** (*inferred*: the Fig. 1 caption's 2¹⁹ is an error).
  - **Confirmed.** `numerics` (C3, sequential log-likelihood indexes α transposed): it explains the whole Table 4a log-likelihood gap. Correcting that one index brings the error to the paper's values.
  - **Confirmed.** `numerics` (C3, float32 ties): they explain the whole intensity and gradient gap against naive.
- **2026-12-14, from L3** (`L3_test.md`):
  - **Confirmed.** `numerics` (C3, reference shares formula): the paper-era scan's γ-gradient is 1.1e-3–3.2e-3 normwise off a float64 reference at N = 10⁵, and 8.1e-2 at N = 10⁶. The float32 sequential reference has the same error, so the paper's scan-vs-sequential check could not see it. HEAD's Eq. 13 form (`_hawkes_nll.py:208-248`) is within 5.2e-7.
  - **New.** The authors' float32 sequential log-likelihood is also inaccurate with the α index fixed: 7.4e-4 at N = 10⁵.

