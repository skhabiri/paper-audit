# Audit report: Generalized Priority-Aware Shapley Value

**Paper:** Kiljae Lee, Ziqi Liu, Weijing Tang, Yuan Zhang, NeurIPS 2026 style file (`final` option), arXiv 2605.15018 · **Code:** https://github.com/KiljaeL/GPASV at commit 326b966d10c44c61fb9bc8f81b1667345e02c7ea · **Audited:** 2026-12-14
**Deepest level reached:** L3 test

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: GPASV formula and its β→∞ limits (Thm 2; reduces to PASV on a DAG) | **holds** (strong for the formulas and limits tested; uniqueness in Thm 1 not tested). Cannot show: uniqueness under the three axioms; behaviour at large n | none found; no code for this claim in the repo (L1) | L3 |
| C2: greedy initialization significantly speeds up mixing | **holds** (weak; one cell from "inconclusive"; only for the graphs drawn). Cannot show: "competitive compared to literature"; n between sampled values; exact Fig. 1 curves (3x3 < 5x5 reps) | `selective_reporting` partly confirmed: gain clear on DAGs, shrinks on cyclic graphs as n grows; `weak_statistics`; released script defaults differ from the appendix (10000 chains, 1x1 reps) | L3 |
| C3: surrogates improve accuracy in most cases, at a runtime/memory cost | **does not hold** at n ≤ 128 (moderate). Memory part (quadratic > linear) holds. Cannot show: Table 1 at n=1024, n=2048, absolute runtimes; ordering at n ≤ 128 may differ from n=1024. Open agent-review points on this rule: C3 points 1–5 | `unstated_cost` confirmed: surrogates stop early and spend 0.5–15.5% of the "matched" budget; script defaults for Sim. 2a differ from the appendix | L3 |
| C4: λ moves GPASV more than PASV at small β; gap closes as β→∞ | **not tested** (reproduced in L2 in direction). Cannot show: the SNIS reuse statement (not implemented); anything beyond the definition | true by construction by the paper's own account; SNIS reuse described but not in the code (`main_sweep.py:296-310`); burn-in 50,000 in code vs 10,000 in paper | L2 |
| C5: priority balance changes LLM-ensemble valuations substantially (Chatbot Arena) | **not tested** | `weak_statistics` (one MC chain of 1000 permutations per setting, temperature-1.0 judge, ESS 80 at β=32); no cached utilities released; no code for the BT / round-robin baselines; single Qwen judge/aggregator; unparseable judge ratings silently set to 5 (`main_subset.py:244-247`) | L1 |

The paper defines a new way to share credit among players (GPASV) that respects soft "who should come first"
preferences, proves it is the only method with three properties, and shows it on simulations and on ranking LLMs.
The audit found the core formulas correct on every small case checked (C1), greedy start-up helps the sampler mostly
on graphs without cycles (C2, weak), and, at the small sizes this machine could run, the surrogate estimators were
less accurate *and* faster than plain Monte Carlo, the reverse of what C3 says; the LLM application (C5) could not be
run (it needs GPUs and about 25M LLM calls). The scope and scale of L2/L3 were chosen by the agent and not reviewed
by a person. The L3 rule was approved by a person on 2026-12-14T09:09:42Z, while a separate agent review of that
same version still asked for changes (`rule_review.md`, CHANGES NEEDED); the person approved over its open points,
C3 points 1–5 (charged vs uncharged time accounting, "remarkable" magnitude not judged, B' thresholds, no check of
the exact target, allotted vs spent budget).

## 2. Claims
### C1: GPASV formula and its β→∞ limits (Thm 2; reduces to PASV on a DAG)
- **Claim:** "The only ROV satisfying GSCF + GWP + PVF is GPASV." (Thm 1, Sec. 3.4) and "If $G_\omega$ is a DAG: ... Theorem \ref{thm:hard-limit} shows that GPASV reduces to PASV \eqref{eq:pasv-prelim} on $G_\omega$." (Sec. 3.6, after Thm 2)
- **Compared against:** PASV, PSV, WSV, Shapley as analytical special cases; tested by brute force over all n! permutations for n∈{3,4,5,6}, 20 random graphs per n and case (PVF graphs, DAG equal weights, DAG unequal weights, cyclic), 2 λ cases (`L3_test.md`).
- **Concerns:** L0 hypothesis that unequal DAG weights break the PASV reduction: **cleared** (`VERDICT_c1.txt`). Possible code/paper pmf mismatch: **cleared**, the authors' `log_unnormalized_pmf` (`exp2_llm_evaluation/sampler.py:142-175`) agrees with the paper's formula to 1.3e-14. No code for this claim in the repo (L1).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | r2 appendix example, ratio on (1,2,3,5,4) | 2λ5/(λ3+λ5) = 1.25 | 1.2500000000000002 | `results/20261214T091510Z_full/VERDICT_c1.txt` |
  | (a) PVF: max abs diff vs exp(-βV)/Z | equal | 1.3e-14 (limit 1e-10) | same |
  | Authors' `log_unnormalized_pmf` vs reference | equal | 1.3e-14 | same |
  | (b) DAG equal weights, max TV at β=50 vs PASV | 0 in the limit | 2.7e-16 (limit 1e-6) | same |
  | (b) DAG unequal weights, max TV at β=50 vs PASV | 0 in the limit | 2.8e-16; monotone decrease in all 160 instances | same, `c1_rows.json` |
  | (d) Thm 2 closed form on cyclic graphs, max TV at β=50 | 0 | 2.8e-14 (limit 1e-6) | same |
- **Verdict:** **holds**, strong for the formulas and limits tested (every threshold missed by at least four orders of magnitude; deterministic, no seed noise). Says nothing about Thm 1's uniqueness, n>6, or the rate of convergence. *Brief, cannot show:* uniqueness under the three axioms (a numerical check cannot search all ROVs); behaviour at large n.
- **Where it holds:** every instance tested, n=3..6, all four graph cases. The DAG reduction also holds with unequal weights, so the Sec. 3.2 "equal nonzero ω" wording is stricter than needed.

### C2: greedy initialization significantly speeds up mixing
- **Claim:** "In particular, we find that our greedy initialization method (Algorithm 1) can significantly speed up mixing." (Sec. 4, Simulation 1, after Fig. 1)
- **Compared against:** random initialization of the same chain, matched per record (same graph, λ, ω, init rep); `main_mixing.py` at the paper's flags (1000 chains, lazy 0.5) on a reduced grid: n∈{8,16,24}, p∈{0.2,1.0}, random DAGs and random digraphs, 3x3 reps (n=24: 2x2).
- **Concerns:** `selective_reporting`: **partly confirmed**, Fig. 1 is one unnamed "representative setting"; the gain is clear on DAGs but shrinks on cyclic graphs (median T_greedy/T_random 0.5 at n=8, 1.0 at n=16 and 24; two of five informative cyclic cells do not pass) (`VERDICT_c2.txt`). `weak_statistics`: **confirmed**, mixing times are powers of 2 so many records tie; p=1.0 cells have one graph. `paper_code_mismatch`: **confirmed**, defaults are 10000 chains and 1x1 reps vs the appendix's 1000 and 5x5 (`main_mixing.py:344-346`). "Competitive compared to literature": open, no comparator stated.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | random DAG, n=8/16/24, p=0.2 | greedy faster | greedy-wins / random-wins / ties 24/4/17, 25/2/18, 14/1/5; all p<0.001, pass | `results/20261214T091510Z_full/VERDICT_c2.txt` |
  | random DAG, n=8/16/24, p=1.0 (single graph) | same | 9/1/2 (p=0.011), 7/1/4 (p=0.035), 6/0/2 (p=0.016); pass | same |
  | cyclic, n=8/16/24, p=0.2 | same | 18/1/17 (p<0.0001, pass), 16/2/18 (p=0.0007, pass), 9/4/3 (p=0.133, no pass) | same |
  | cyclic, n=8/16/24, p=1.0 (single graph) | same | 6/3/6 (p=0.254, no pass), 7/1/6 (p=0.035, pass), 2/0/8 (not informative) | same |
  | Totals | – | 9 of 11 informative cells pass (DAG 6/6, cyclic 3/5), k/m = 0.818 vs threshold 0.75 | same |
- **Verdict:** **holds**, weak: one cell from "inconclusive" (8/11 = 0.727 would be inconclusive), four passing cells have 0.01 ≤ p < 0.05, the rule was written after L2 summaries were read (capped at moderate), and the result applies only to the graphs drawn. *Brief, cannot show:* "competitive compared to literature"; behaviour for n between the sampled values; the exact Fig. 1 curves (3x3 is fewer replicates than 5x5).
- **Where it holds:** random DAGs at n=8, 16, 24 (6 of 6 cells); cyclic graphs at n=8 and 16 with p=0.2, and n=16 with p=1.0.

### C3: surrogates improve accuracy in most cases, at a runtime/memory cost
- **Claim:** "while surrogate methods improve estimation accuracy in most cases, they (especially the quadratic method) could introduce remarkable runtime and memory overhead." (Sec. 4, Sim. 2, Key takeaway; Table 1)
- **Compared against:** direct permutation Monte Carlo vs linear and quadratic surrogates, at the matched (allotted) utility budget B the script uses; n=64 and 128, 8 cases each, 5 chains, both synthetic scenarios (32 pairs, 16 memory units).
- **Concerns:** `unstated_cost`: **confirmed**, the "matched" budget is the allotted budget; surrogates stop early and spend 0.5–15.5% of it (mean 4.6%) (`VERDICT_c3.txt`). `paper_code_mismatch` for the Sim. 2a accuracy script: **confirmed**, `run_simulation.sh:39-41` runs `main_accuracy.py` with N=1000, burn-in n², random init, 3 reps vs the paper's 20,000, n^2.5, greedy, 10 chains (`main_accuracy.py:951-960`). `hardware_dependence`: open, n=1024 (Table 1) does not fit in 7 GB. Open agent-review points on this rule (approved over them by the person): 1. uncharged time accounting is not like-for-like; 2. "remarkable" magnitude not judged; 3. B' thresholds not aligned with the 0.6 reading; 4. no check of the exact target against brute force; 5. allotted vs spent budget not tied into part A (`rule_review.md`).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | A: accuracy at allotted budget, surrogate-wins / direct-wins / ties (32 pairs) | surrogates more accurate in most cases | 0 / 32 / 0; surrogate ARE 0.11–2.46 vs direct MC 0.007–0.22 | `results/20261214T091510Z_full/VERDICT_c3.txt` |
  | B: surrogate slower, uncharged time | remarkable runtime overhead | 0 slower / 32 faster (surrogate 0.13–1.5 s vs permutation 4.9–14 s) | same |
  | B: surrogate slower, charged time | same | 0 slower / 32 faster (surrogate 3.3–9.4 s) | same |
  | B': quadratic memory > linear (16 units) | quadratic has more overhead | 16 / 0 / 0 (n=128: 9.2–74.1 MB vs 1.8–14.4 MB) | same |
  | Reported: accuracy at the spent budget | not reported | 0 surrogate-wins / 12 direct-wins / 20 ties | same, `surrogate_rerun/surrogate.pkl` |
  | Table 1, n=1024, Scenario 2 | 205.55 / 725.34 / 1378.02 s, 108.3 GB | not run (memory) | n/a |
  | L2: direct-MC error vs budget, n=32/64/128 | "quickly decreases" | log-log slope −0.32 to −0.68 (mostly ≈ −0.5) | `results/c3_accuracy_summary.txt` |
  | L2: cache saving of utility calls | "significantly reduces cost" | 99.7% (ω=0.3 cases), 16–87% (scenario 2) | same |
- **Verdict:** **does not hold** at n ≤ 128, moderate: parts A and B each 32 of 32 against the claim (threshold 20), not near a threshold; capped at moderate because the rule was written after the L2 summaries were read. It does not refute the claim at n=1024, where Table 1 places the overhead. *Brief, cannot show:* the Table 1 values at n=1024; behaviour at n=2048; absolute runtimes; the ordering at n ≤ 128 may differ from n=1024.
- **Where it holds:** quadratic memory > linear memory at n=64 and 128 (16 of 16). From L2 (not judged in L3): direct-MC error falls with budget, and caching cuts utility calls. Surrogate error is closest to direct MC on the easy cases (Scenario 1, ω=0.3, n=128: 0.115 vs 0.114 at the spent budget, a tie).

### C4: λ moves GPASV more than PASV at small β; gap closes as β→∞
- **Claim:** "When $\beta$ is small, $\lambda_0$ moves the results more under GPASV than under PASV (black curve); this is a direct consequence of GPASV's full support on $\Pi$ rather than a separate finding, and the gap closes as $\beta\to\infty$." (Sec. 4, Sim. 3, Fig. 4)
- **Compared against:** PASV on the same graph; `main_sweep.py`, n=32, group of 16, N_MC 10,000, 5 chains, p∈{0.2,0.5,0.8}, β∈{1,10,100}.
- **Concerns:** true by construction by the paper's own account (open, not a defect). `paper_code_mismatch`: **confirmed**, burn-in 50,000 / thin 200 in code vs 10,000 in the paper (`main_sweep.py:721-722`); the "SNIS reuse" in `appendix.tex:1439` is not implemented (`main_sweep.py:296-310`). Burn-in made no difference in L2.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | range over λ_0 of group mean rank, β=1, GPASV vs PASV | GPASV moves more | p=0.2 6.33 vs 2.45; p=0.5 5.64 vs 0.72; p=0.8 3.36 vs 0.07 | `results/c4_summary.txt` |
  | same, β=10 / 100 | gap closes | p=0.2 2.41/2.41 vs 2.45; p=0.5 0.75/0.77 vs 0.72; p=0.8 0.1/0.34 vs 0.07 | same |
  | burn-in 50,000 (code default), β=1 | – | 6.38, 5.62, 3.36 | same |
- **Verdict:** **not tested** (no L3 rule; left out in the brief). L2 reproduced the direction with large margins at both burn-ins. *Brief, cannot show:* anything about the SNIS reuse statement; a result about the method beyond the definition.
- **Where it holds:** not tested (L2 saw the stated direction at all three p values and both burn-ins).

### C5: priority balance changes LLM-ensemble valuations substantially (Chatbot Arena)
- **Claim:** "different balances of pairwise graph priority versus individual soft priority produce substantively different valuations of the same data." (Abstract); "At β=32, gpt-4 alone attains GPASV value 6.85 over 5× the runner-up"; "At (32,32), guanaco-33b leads at 3.98, while gpt-4 drops to rank 4 at 1.05" (Sec. 5)
- **Compared against:** the no-priority Shapley value at (α,β)=(0,0) and ranking-then-PASV baselines (Bradley–Terry, round-robin) (Sec. 5, App. robustness).
- **Concerns:** `weak_statistics`: open, supported by code: one chain per (α,β) with seed `seed+i` (`main_subset.py:366`), one cached LLM sample per cell at temperature 1.0 (`config.py:64`), bootstrap ESS 80 [13, 209] at β=32 (paper). `selective_reporting`: open (7 of 19 settings in the main text). `unequal_tuning`: open, no baseline code released, so the Kendall-τ numbers cannot be reproduced. Missing artefacts: no utility cache (~25M LLM calls, `run_llm.sh:9-10`). Judge parse failures silently scored 5 (`main_subset.py:244-247`), not disclosed. Open: `run_llm.sh:48,55` uses `--no-ess-reuse` for the cache step and reuse for the value step; needs checking against "5.4× fewer evaluations". Graph, λ, sweep grid, MC settings and model match the paper (L1).
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | – | 1.26, 6.85, 3.98, 1.05 | not run | n/a |
- **Verdict:** **not tested**. Left out in the brief: needs GPU, the unreleased LLM cache and the gated Arena data (`HF_TOKEN`).
- **Where it holds:** not tested.

## 3. Paper vs code
| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C2 | chains per init | 1000 (`appendix.tex:1077`) | `--num_chains` default 10000 (`exp1_simulation/main_mixing.py:344`); `run_simulation.sh:29` uses defaults | **No** (10x) |
| C2 | graph draws × init draws | 5 × 5 (`appendix.tex:1079`) | `--graph_reps 1`, `--init_reps 1` (`main_mixing.py:345-346`) | **No** |
| C3 | N_MC (accuracy script) | 20,000 | `main_accuracy.py:951` default 1000; `run_simulation.sh:39-41` passes only `--scenario`, `--n_grid` | **No** |
| C3 | burn-in (accuracy script) | ⌈n^2.5⌉ (`appendix.tex:1307`) | `main_accuracy.py:957` exponent 2.0 | **No** |
| C3 | init (accuracy script) | greedy | `main_accuracy.py:960` default random | **No** |
| C3 | independent chains | 10 | `main_surrogate.py:1113` `--nreps` 2; `main_accuracy.py:954` `--nreps` 3 | **No** |
| C4 | burn-in | 10,000 (`appendix.tex:1436`) | `main_sweep.py:721` 50,000, thin 200 (`:722`) | **No** (5x) |
| C4 | SNIS reuse along λ_0 sweep | "we reuse previous samples through the SNIS rule" (`appendix.tex:1439`) | not implemented; each (λ_0, β) sampled fresh (`main_sweep.py:296-310`) | **No** |
| C5 | seeds | not stated | one chain per pair, `seed + i` (`main_subset.py:366`); (0,0) chain shared by all sweeps (`:381-384`) | No replicate chains |
| C5 | headline run reuse | 5.4× fewer evaluations | `run_llm.sh:48` `--no-ess-reuse` for cache; `main_value.py` default reuse (`run_llm.sh:55-57`) | **Open** |
| C5 | judge failures | not stated | unparseable rating set to 5 (`main_subset.py:244-247`) | Undisclosed |
| C5 | ranking-then-PASV baselines | BT, round-robin (App. robustness) | no code in repo | Missing |

## 4. Reproduction
| Claim | Setting | Paper | Ours | Source file | Match? |
|---|---|---|---|---|---|
| C2 | DAG, p=0.2, n=8/16/24 | greedy "significantly" faster | median mixing checkpoint random→greedy 256→128, 2048→1024, 8192→4096 (ratio 0.5); bootstrap intervals mostly reach 1 | `results/c2_paper_summary.txt` | Partly (weak) |
| C2 | DAG, p=1.0 | same | ratio 0.5, 1.0, 0.42; intervals include 1 | same | Partly / weak |
| C2 | cyclic, p=0.2 and 1.0 | same | ratio 0.5 at n=8; 1.0 at n=16 and 24 | same | No for n≥16 (median) |
| C2 | code defaults, n=8 | – | ratio 0.5 / 0.667 on 4–5 replicates | `results/c2_default_summary.txt` | Same direction, tiny sample |
| C3 | direct-MC error vs budget; caching (paper flags, n=32/64/128) | error decreases quickly; caching reduces cost | slope −0.32 to −0.68; cache saves 99.7% (ω=0.3) to 16–87% (scenario 2) | `results/c3_accuracy_summary.txt` | Yes |
| C3 | accuracy at script defaults, n=32 | – | ARE 0.023–0.35 vs 0.005–0.077 at paper flags | same | Paper flags give lower error |
| C3 | surrogate accuracy, n=64/128 | surrogate error below direct MC | not seen: e.g. n=128 0.0091 / 0.115 / 0.128 (perm / lin / quad) | `results/c3_surrogate_summary.txt`, `results/c3_surrogate_n128_quad_summary.txt` | No |
| C3 | runtime and memory ordering | perm < lin < quad (Table 1, n=1024) | memory quad > lin, yes; runtime reversed at n ≤ 128 (perm 5–11 s, surrogates 0.1–1.5 s) | same | Memory yes; runtime no |
| C4 | n=32, β∈{1,10,100}, burn-in 10,000 and 50,000 | GPASV moves more at small β; gap closes | β=1: 6.33 vs 2.45, 5.64 vs 0.72, 3.36 vs 0.07; at β=10/100 within chain noise of PASV | `results/c4_summary.txt` | Yes |

Correction (from `L3_test.md`, CLAUDE.md rule 9): L2 note 4 said the surrogate budgets "are not matched". The *allotted* budget is matched; the *spent* budget is not. The C3 verdict does not depend on which is used.

## 5. Not tested
- **C1, Thm 1 uniqueness:** a proof; a numeric check cannot search all random order values. Only formulas and limits at n ≤ 6 were tested.
- **C2, "competitive compared to literature":** the paper names no comparator.
- **C3 at n ≥ 256, including Table 1 (n=1024):** the quadratic surrogate needs ~108 GB; this machine has 7 GB.
- **C4:** left out of L3 in the brief (true by construction by the paper's account); L2 only.
- **C5:** needs GPUs, the unreleased cache of ~25M LLM calls, and gated Arena data; baseline code not released.

## 6. How to rerun
- Audit: `./audit.sh 2605.15018 --level <level>`
- Test: `bash papers/2605.15018/work/run_l3.sh quick c1` (likewise `c2`, `c3`); full run: `bash papers/2605.15018/work/run_l3.sh full all` (about 16 min). L2: `bash papers/2605.15018/work/run.sh quick|full`
- Environment: uv project in `papers/2605.15018/work/` (`uv.lock` sha256 `e852bbde…8424`, Python 3.12, pins from `code/requirements.txt`, no torch/vllm); local container, Linux aarch64, 8 CPU cores, 7 GB RAM, no GPU

## 7. Provenance
- Paper: arXiv 2605.15018, LaTeX source and PDF in `papers/2605.15018/paper/`, fetched 2026-12-14T05:26Z
- Code: https://github.com/KiljaeL/GPASV at commit 326b966d10c44c61fb9bc8f81b1667345e02c7ea
- Logs: `papers/2605.15018/logs/`
