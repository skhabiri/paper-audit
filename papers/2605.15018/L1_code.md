# L1 code audit: Generalized Priority-Aware Shapley Value (2605.15018)

## Code
- Source: https://github.com/KiljaeL/GPASV, commit 326b966d10c44c61fb9bc8f81b1667345e02c7ea ("Add citation section to README"), found via paper link (`appendix.tex:2`). Cloned to `papers/2605.15018/code/`. Unmodified.
- Contents: `exp1_simulation/` (Sim 1–3, pure Python + numba) and `exp2_llm_evaluation/` (Chatbot Arena graph + Qwen ensemble utility). No cached utilities, pickles or results are shipped. No tests. No theory-check code for C1 (Thm 1/2).
- Section numbers in the README and scripts ("Section 5/6") do not match the paper's Sec. 4/5 (cosmetic).
- Only reading was done. Nothing was run and no log was produced for this level (no experiment command).

## Paper vs code
| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C1 | Thm 1/2 (axioms, PASV limit) | theory | No code. Brute-force check must be written in `work/`. Pmf `log_unnormalized_pmf` is available: `exp2_llm_evaluation/sampler.py:142-175` (weights `exp(-αλ_k)`·`exp(-β v_k)`, stage-wise normalised) | n/a |
| C2 | chains per init | 1000 (`appendix.tex:1077`) | `--num_chains` default 10000 (`exp1_simulation/main_mixing.py:344`); `run_simulation.sh:29` uses defaults | **No** (10x) |
| C2 | graph draws × init draws | 5 × 5 (`appendix.tex:1079`) | `--graph_reps 1`, `--init_reps 1` (`main_mixing.py:345-346`) | **No** (defaults 1×1; 5×5 needs flags) |
| C2 | lazy prob | 1/2 | `--lazy_prob 0.5` (`main_mixing.py:351`) | Yes |
| C2 | grid | n, p_edge {0.2,0.8,1.0}, U_λ {1,100}, ω in (0,.5),(.5,1) | `main_mixing.py:19-23` n = 4..24 step 2, p {0.2,0.8,1.0}, U_λ {1,100}, ω intervals as paper, families random_dag / random_digraph | Yes |
| C2 | greedy init | Algorithm 1 | `--greedy_init_samples 1000` (`main_mixing.py:347`) | Plausible (not read in depth) |
| C3 | N_MC | 20,000 | `main_surrogate.py:1111` default 20000; but `main_accuracy.py:951` default **1000**, and `run_simulation.sh:39-41` passes only `--scenario`, `--n_grid` | surrogate yes; **accuracy script via run_simulation.sh: No** |
| C3 | burn-in | ⌈n^2.5⌉ (`appendix.tex:1307`) | `main_surrogate.py:1116` exponent 2.5; `main_accuracy.py:957` exponent **2.0** (default) | surrogate yes; **accuracy: No** |
| C3 | init | greedy | `main_surrogate.py:1118` greedy; `main_accuracy.py:960` default **random** | surrogate yes; **accuracy: No** |
| C3 | independent chains | 10 | `main_surrogate.py:1113` `--nreps` 2; `main_accuracy.py:954` `--nreps` 3 | **No** (check what a "rep" is in L2) |
| C3 | thinning | 1000 | `main_accuracy.py:958`, `main_surrogate.py:1117` = 1000 | Yes |
| C3 | n grid | Table 1 up to 1024, appendix 2048 | `run_simulation.sh:41` accuracy 32..2048; `:71` surrogate 64..1024; `main_surrogate.py:1133` `quadratic_max_n` 1024 | Yes |
| C3 | caching of U(S) | "caching U(S) significantly reduces cost" | `main_accuracy.py:498,622` `utility_cache` dict keyed by subset mask; counts `num_cached_subsets` (`:569`) | Yes (mechanism present) |
| C3 | runtime / memory in Table 1 | s, GB | `main_surrogate.py:161,364,394-398` `perf_counter`, `tracemalloc` (`:6`) | Mechanism present; numbers machine-dependent |
| C4 | n, group | n/2 players share λ_0 | `main_sweep.py:712-713` n=32, group 16 | Yes |
| C4 | N_MC, chains | 10,000 samples, 10 chains | `main_sweep.py:720` 10,000; `:719` nreps 10 | Yes |
| C4 | burn-in | 10,000 (`appendix.tex:1436`) | `main_sweep.py:721` burn_in **50,000**, thin 200 (`:722`) | **No** (5x) |
| C4 | SNIS reuse along λ_0 sweep | "we reuse previous samples through the SNIS rule" (`appendix.tex:1439`) | No SNIS or ESS code in `main_sweep.py`; each (λ_0, β) is sampled fresh (`:296-310`). No SNIS anywhere in `exp1_simulation/` (grep) | **No** (statement not implemented) |
| C4 | utilities | SOU and SOR | `main_sweep.py:165-233` `value_sum_*_unanimity`, `value_sum_race` with random carriers (`:68`, `num_carriers`) | Yes (by name; defs not read in depth) |
| C4 | PASV comparator | "black curve" | `METHOD_PASV` (`main_sweep.py:35`, `:249,:286`) | Yes |
| C5 | models | 20 | `graph.py:8-29` 20 names | Yes |
| C5 | edge weight, min comparisons | ω = p̂ − 1/2, ≥50 | `graph.py:59-80` (`min_count=50`, `w = p - 0.5`); only pairs with T ≥ 50 | Yes |
| C5 | soft prior | z_i=1 for open-source, λ_i = exp(−α z_i) | `graph.py:97-101` lam=0 for gpt-4, gpt-3.5-turbo, claude-v1, claude-instant-v1, palm-2 (paid), 1 otherwise; `sampler.py:364` `exp_node = exp(-α·lam)` | Yes |
| C5 | 19 settings | α, β, α=β slices on {1,2,4,8,16,32} + (0,0) | `main_subset.py:325-345` `alpha_sweep`, `beta_sweep`, `both_sweep`, power-of-two to 32 | Yes |
| C5 | N_MC / burn-in / thin | 1000 / 1e5 / 1e3 | `main_subset.py:63` n_samples 1000; `:364-365` burn_in 100000, thin 1000 | Yes |
| C5 | seeds | not stated | One seed per pair: `seed + i` (`main_subset.py:366`), seed default 42 (`:78`). `(0,0)` chain shared by all three sweeps (`:381-384`) | No replicate chains |
| C5 | SNIS reuse, ≥500 fresh | n_new = max(500, ⌈1000−ESS⌉) | `main_subset.py:63-68`, `main_value.py:~590` (`n_new = max(N_min, ceil(n_samples-ess))`, capped). But all 1000 samples per pair are still drawn; reuse only saves LLM calls | Yes for value step |
| C5 | headline run | uses reuse (5.4× fewer evals) | `run_llm.sh:48` calls `main_subset.py ... --no-ess-reuse` and `main_value.py` is called without that flag (`run_llm.sh:55-57`) | **Open**: script populates cache for all samples, then `main_value.py` defaults to reuse. Check consistent with the paper's tables |
| C5 | aggregator & judge | Qwen3.5-35B-A3B-fp8, 80 prompts × 2 turns | `config.py:60-68` `Qwen/Qwen3.5-35B-A3B-FP8`, thinking off; `utility_from_cache` mean over 2 turns × questions (`main_value.py:264-278`) | Yes |
| C5 | decoding | not stated in main text | temperature **1.0**, top_p 0.95, top_k 20 (`config.py:64`), `MAX_NEW_TOKENS` 2048 (`config.py:19`) | Stochastic: each (subset, question) cell is one sampled realisation, cached |
| C5 | judge failures | not stated | unparseable rating silently set to **5** (`main_subset.py:244-247`) | Undisclosed in L0 |
| C5 | utility of singleton | judged | single-model coalition = that model's raw answer, no aggregation (`main_subset.py:228-229`); larger sets pass through the aggregator | Consistent with paper's singleton check |
| C5 | reference-guided judge | not stated in L0 | questions with 0-based index 20–49 judged with reference answers (`main_subset.py:231-241`), others without | Detail; note for L2 |
| C5 | data | MT-Bench + Chatbot Arena | `load_data.py:20-55` `lmsys/mt-bench` space (GPT-4 judgment file used only to get the model answers), `lmsys/chatbot_arena_conversations` (gated, needs HF token) | Yes |

## Flags
- **weak_statistics** (C5): open, supported by code. One chain per (α,β) pair with seed `seed+i` (`main_subset.py:366`), and one cached LLM realisation per (subset, question) at temperature 1.0 (`config.py:64`). The code has no repeat-seed option for the headline run. The values 1.26 / 6.85 / 3.98 / 1.05 cannot get an MC interval without new chains. Rankings from the (0,0) chain are shared across all three sweeps (`main_subset.py:381-384`), so the sweep points are correlated.
- **weak_statistics** (C2): open. Default `--graph_reps 1 --init_reps 1` (`main_mixing.py:345-346`) vs paper 5×5. A "not mixed" censoring rule exists in the paper; L2 needs to check how `mixing_core.py` treats it.
- **weak_statistics** (C3): open. `--nreps` is 2 (surrogate) or 3 (accuracy) by default vs the paper's 10 chains. One synthetic instance per (n, case) (`--dag_seed 42`, `main_accuracy.py:965`).
- **paper_code_mismatch** (C2, C3, C4): **confirmed**. The released scripts do not run the settings the appendix describes unless flags are changed:
  - Sim 1: 10000 chains instead of 1000, 1×1 reps instead of 5×5 (`main_mixing.py:344-346`).
  - Sim 2a: `run_simulation.sh:39-41` runs `main_accuracy.py` with defaults N=1000, burn-in n², random init, nreps 3 (`main_accuracy.py:951-960`) vs paper N=20,000, n^2.5, greedy, 10 chains.
  - Sim 3: burn-in 50,000 and thin 200 (`main_sweep.py:721-722`) vs paper burn-in 10,000; the "SNIS reuse" described in `appendix.tex:1439` is not implemented in `main_sweep.py`.
  The authors may have used non-default flags for the paper. Nothing in the repo records the flags. L2 must run the paper's settings explicitly and report both.
- **paper_code_mismatch** (C5): partly cleared. Graph, λ, sweep grid, MC/burn-in/thin, model and judge settings all match (table above). Open: `run_llm.sh` uses `--no-ess-reuse` for the cache step and the default reuse path for the value step (`run_llm.sh:48,55`); the paper's "5.4× fewer distinct utility evaluations" needs that to be consistent.
- **selective_reporting** (C2, C4, C5): open. The code runs the whole grid and all 19 settings (`main_subset.py:325-345`, `run_simulation.sh`), so the full set can be produced. Whether the main-text figure is typical must still be checked in L2.
- **unstated_cost** (C3): open. `main_surrogate.py` times surrogate fit and prediction (`:364-398`) and reports `num_cached_subsets` (`:569`). Accuracy is compared on utility-call budget (`num_unique_checkpoints`, `main_surrogate.py:1132`); the 4–7× runtime cost is in the paper's Table 1. The flag stands as a question of which budget is fair.
- **hardware_dependence** (C3, C5): open. Table 1 runtimes and memory (108.3 GB) depend on the cluster; this sandbox has 8 cores and 7 GB RAM (`nproc`, `free`), so n=1024 quadratic cannot be reproduced here. C5 needs H100/H200-class GPUs with vLLM 0.17 (`run_llm.sh:16-18`).
- **numerics** (C5): added. `log_ess_from_log_weights` and SNIS use log-sum-exp (`main_subset.py:271-278`, `sampler.py:132-139`): fine. Utilities are floats of integer 1–10 ratings; rating parse failure → 5 (`main_subset.py:244-247`), so a judge that omits `[[n]]` biases cells to the mid-scale. The rate of this is not logged in the code (inferred; check cache if available).
- **unequal_tuning** (C5): open. The ranking-then-PASV baselines (BT, round-robin) are described in the appendix but no code for them is in the repo (file list: no `baseline` script; grep for "Bradley" not found in `exp2_llm_evaluation/`, inferred from file list). The Kendall-τ robustness numbers (0.418, 0.174, 0.459, 0.91) cannot be reproduced from released code.
- **code_elsewhere**: cleared. Code is the linked repo; no other version found.
- **New: missing artefacts** (C5): no cache or value pickles released. The cache needs ~25M LLM calls (`run_llm.sh:9-10`).
- **New: README/paper cost mismatch** (C5): `run_llm.sh:21-22` says about 1 GPU-day per question ×80 questions, vs the paper's "about 30 GPU-days on 2 H200s" (L0). Not necessarily a conflict (different counts of GPUs and reuse), but not the same number.
- **New: C1 has no code**: the axiomatic claim and the PASV-limit statement have no implementation to test. An independent brute-force check on small n is needed.

## For L2
- Environment: Python ≥3.11 (README); pinned in `requirements.txt`: numpy 2.2.6, pandas 3.0.1, scipy 1.17.1, numba 0.61.2, torch 2.10.0, vllm 0.17.0, transformers 4.57.6, datasets 4.6.0. This sandbox has no `python3`, only `uv`; use a uv project in `work/` (exp1 needs numpy, pandas, scipy, scikit-learn, numba, matplotlib, seaborn, tqdm only; skip torch/vllm).
- Hardware: exp1 is CPU only (8 cores here, 7 GB RAM; the n=1024 quadratic surrogate at 108 GB and n=2048 will not fit). exp2 needs a GPU for vLLM (not available here, `compute.txt` says local).
- Data: exp1 is synthetic, no download. exp2 needs `HF_TOKEN` for `lmsys/chatbot_arena_conversations` (gated) and `lmsys/mt-bench`, plus Qwen weights (~35 GB). The graph and permutation sampling part of exp2 (`graph.py:run_ranking`) needs only the Arena data, not a GPU.
- Command for each headline number:
  - C1: write own brute-force check (n ≤ 6) in `work/` against `exp2_llm_evaluation/sampler.py:log_unnormalized_pmf`.
  - C2 (Fig. 1): `python main_mixing.py --num_chains 1000 --graph_reps 5 --init_reps 5` from `exp1_simulation/` (paper's settings, not defaults); reduce the n grid for the cost.
  - C3 (Fig. 2/3, Table 1): `python main_accuracy.py --scenario all --n_grid 32,128 --num_samples 20000 --burnin_exponent 2.5 --init_mode greedy --nreps 10` and `python main_surrogate.py --scenario all --n_grid 64,128,256 --nreps 10`; run the full grid only if memory permits.
  - C4 (Fig. 4): `python main_sweep.py --burn_in 10000` (paper) and with default 50,000 (code).
  - C5: `run_llm.sh` steps 2–3 only need the cache. No cache is available, so the stated values cannot be reproduced without ~25M LLM calls. A cheaper partial check is possible: sampling the ranking chains (`graph.run_ranking`, no LLM) and comparing rank distributions and ESS with the paper's ESS table (80 [13,209] at β=32).
- Estimated cost: exp1 "several hours on multi-core CPU" (`run_simulation.sh:9`) at full scale; reduced grids feasible in under an hour to a few hours here. exp2 full: tens of GPU-days (README: ~1 GPU-day per question). Not feasible here; only the LLM-free parts (permutation sampling, ESS, pmf) are.

## Suggested next step
- **C1**: L3 brute-force check on n ≤ 6 (pmf = exp(−βV)/Z form, DAG limit, cyclic limit). Cheap and decisive for the theory claim.
- **C3 and C2 at the paper's settings** (not the script defaults) in L2, with both the paper's and the default flags reported, since the released scripts differ from the appendix. C3: check whether surrogates beat direct MC at matched utility calls and also at matched wall-clock.
- **C4**: rerun with burn-in 10,000 and 50,000. It is true by construction per L0, so low priority.
- **C5**: full reproduction is out of reach (no cache, GPU needed). L2 should do the LLM-free part: re-sample the ranking chains with several seeds and check the stability of rank statistics and ESS. L3 can test MC noise on the rank-order claims by running independent chains, using the paper's reported utilities if the authors supply them (ask or note as not available). Judge/aggregator sensitivity cannot be tested here.
