# Audit report: ASTRA: ADMM-Accelerated Topology Reconfiguration for Dynamic Satellite Constellations

**Paper:** João Norberto, Ricardo N. Ferreira, Cláudia Soares (NOVA School of Science and Technology), NeurIPS 2026 style, preprint (not marked accepted); date not stated, *inferred* September 2026, arXiv 2609.33993 · **Code:** https://github.com/JDNorberto/ASTRA-NeurIPS26 at commit 72f531f16a4e5b605d7bd1ad51528864f7701d28 · **Audited:** 2026-12-11
**Deepest level reached:** L1 code audit

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: ASTRA matches GUTO on Iridium-like data, ~22% faster (up to ~3× at equal precision) | not tested | 22% is from one timing per method; GUTO baseline runs SCS with acceleration turned off, timed including CVXPY setup; ASTRA tuned on the same instance; Table 10 code uses a different geometry (11×6) and H, not H+C; "64% more" text has the wrong direction | L1 |
| C2: On real Starlink data, ASTRA keeps GUTO's connectivity, 15% faster than GUTO and 83% faster than DoTD | not tested | Only 4 of ~288 snapshots released; Table 3 driver crashes; no DoTD code; Table 5 spread is over runs on one snapshot; no code counts fully connected topologies, and the table's mean CC favours GUTO; 10⁻³ loss check never computed | L1 |
| C3: Objective is strongly convex, so OGD has logarithmic static regret | not tested | μ = 1e-10 in the code, so the bound constant is huge; no experiment uses the needed 1/(μt) step; gradient-bound assumption over all of ℝ^{n×n} cannot hold (*inferred*) | L1 |
| C4: Path-length-tuned OGD has lower regret; on Starlink ASTRA-OGD has lowest regret and runs ~89% faster | not tested | Tuned step uses hindsight P from the evaluated run (hard-coded, no code computes it); OCG baseline step is ~16 000× too large and lacks σ_t; Starlink code uses √12490 not √3280.452 and covers 3 topologies, not 70; 89% compares unequal work; "640%" should be 539% | L1 |
| C5: ASTRA-OGD adapts to satellite removal/addition without recomputing | not tested | Only 3 removal draws; Fig. 2 cannot be regenerated from the committed code (TypeError) and was plotted from shipped pickles; OCG comparison uses the mis-implemented OCG; uses hindsight P | L1 |

ASTRA is a faster solver for choosing satellite-to-satellite links. The paper claims it gives the same links as the authors' earlier method (GUTO) in less time, and that an online version adapts well as the constellation changes. No experiment was run, so no claim was tested. Reading the code found serious problems: the speed-ups are measured against a slowed-down baseline with single timings, the OCG online baseline is implemented with a step size about 16 000× larger than the paper states, and most Starlink results cannot be rebuilt from the released code and data. Treat the headline numbers as unverified and the online-method comparisons as doubtful.

## 2. Claims
### C1: ASTRA matches GUTO on Iridium-like data, ~22% faster (up to ~3× at equal precision)
- **Claim:** "Furthermore, GUTO and ASTRA are equivalent, with ASTRA requiring approximately 22\% less execution time. Under comparable stopping criteria, the performance of ASTRA with respect to GUTO increases even further, up to three times faster" (Sec. 4, "State-of-the-art comparison"; Table 2 `tab:iridium-like_constellation`; Table 10 `tab:time_astra_guto_eps_2e-14`)
- **Compared against:** GUTO (authors' earlier method), which the code runs as CVXPY + SCS with `eps=1e-7` and `acceleration_lookback=0` (`code/algorithms/offline_topology_configuration.py:77`); same λ and Λ = 10⁻⁴ I. Iridium-like constellation, 6 planes × 11 satellites (`code/algorithm_evaluation.py:39`), M5 Pro MacBook Pro CPU (Sec. 4).
- **Concerns:**
  - weak_statistics: confirmed. Table 2 times are one `time.time()` pair per method, no repeats or warm-up (`code/algorithm_evaluation.py:44-59`).
  - weak_baseline: confirmed. SCS's default Anderson acceleration is turned off and CVXPY canonicalization is inside the timed region (`code/algorithms/offline_topology_configuration.py:77`, `code/algorithm_evaluation.py:44-48`). The solver is not named in the paper.
  - unequal_tuning: confirmed. ASTRA's λ, ρ, proj_its were ablated on the evaluation instance (`code/algorithm_evaluation.py:223-275`); stopping rules differ (`code/algorithms/admm_topology_configuration.py:19-25` vs SCS tolerances).
  - data_leakage (mild): confirmed. Ablations and comparison share the same instance (`code/algorithm_evaluation.py:39,224,242,260`).
  - paper_code_mismatch (Table 10): confirmed. Code builds 11 planes × 6 satellites while the utility is told 6 × 11, and uses H, not H+C (`code/algorithm_evaluation.py:593-594,607,612`). "Same result" is printed, never checked (`:622`).
  - numerics (Table 10): open. ε = 2e-14 is near double-precision limits; GUTO may stop at its iteration cap, and the count is discarded (`code/algorithm_evaluation.py:600,606`) (*inferred*).
  - hardware_dependence: open. Millisecond timings on one laptop; thread pin probably has no effect on macOS arm64 (*inferred*, `code/algorithm_evaluation.py:2`).
  - Text error: "GUTO takes on average 64\% more execution time" — Table 10 (0.991 vs 0.356 s) means 178% more, or ASTRA 64% less (App. "Time comparison").
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Table 2, GUTO time | 0.091 s | not run | Paper Table 2 |
  | Table 2, ASTRA time | 0.071 s | not run | Paper Table 2 |
  | Table 2, graph metrics (E, A-Deg, CC, A-SP) | 128, 3.88, 1, 3.767 for both | not run | Paper Table 2 |
  | Table 10, GUTO / ASTRA (10 runs) | 0.991 ± 0.008 s / 0.356 ± 0.051 s | not run | Paper Table 10 |
- **Verdict:** not tested
- **Where it holds:** not tested

### C2: On real Starlink data, ASTRA keeps GUTO's connectivity, 15% faster than GUTO and 83% faster than DoTD
- **Claim:** "In terms of wall-clock time (Tab.~\ref{tab:times_offline}), ASTRA achieves 83\% faster execution time on average when compared with DoTD and 15\% when compared with GUTO, obtaining a similar loss function value to GUTO, up to a precision of \(10^{-3}\)." (Sec. 4, "Starlink data"; Table 5). Also: "On real Starlink data, ASTRA preserves the connectivity quality of SOTA and attains the largest number of fully connected topologies while offering substantially lower computational cost." (Sec. 1, Contributions)
- **Compared against:** GUTO, DoTD, +Grid, ×Grid on 1591 Starlink satellites in 50 planes, snapshots every 5 min for 24 h (Sec. 4). Motif dropped. Times from `get_times(runs=10)` on one snapshot, H only (`code/algorithm_evaluation.py:278-327`).
- **Concerns:**
  - paper_code_mismatch: confirmed. Only 4 snapshots ship (`code/constellation_info/const_state_{0,5,10,15}.txt`); the Table 3 driver reads files that do not exist and crashes unpacking 4 values from a 3-value return (`code/algorithm_evaluation.py:81-82,89`). H+C rows have no code path (`:91,:104`).
  - weak_baseline: confirmed. No DoTD code in the repo; the 83% figure rests on it. GUTO's SCS settings as in C1.
  - weak_statistics: confirmed. Table 5's ± is over 10 runs on one snapshot, not across time steps (`code/algorithm_evaluation.py:281-327`).
  - selective_reporting: confirmed in part. No code counts snapshots with CC = 1 (`code/algorithm_evaluation.py:123-159`); Table 3's mean CC is lower (better) for GUTO (1.233 vs 1.264 H; 1.642 vs 1.646 H+C). Motif dropped.
  - "similar loss ... 10⁻³": `loss_function` is defined (`code/algorithm_evaluation.py:330-333`) but never called.
  - hardware_dependence: open. Two machines named; code does not say which timed Table 5.
  - Observation (*inferred*, L0): ~568 s per topology is longer than the 300 s snapshot interval.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Table 5, GUTO time (10 runs) | 665.027 ± 2.093 s | not run | Paper Table 5 |
  | Table 5, ASTRA time (10 runs) | 567.949 ± 5.615 s | not run | Paper Table 5 |
  | Table 5, DoTD time | 3262.927 ± 48.097 s | not run | Paper Table 5 |
  | Table 3, CC (H) GUTO / ASTRA | 1.233 ± 0.491 / 1.264 ± 0.533 | not run | Paper Table 3 |
- **Verdict:** not tested
- **Where it holds:** not tested

### C3: Objective is strongly convex, so OGD has logarithmic static regret
- **Claim:** "Then, if $U_{ij} \not= 0$ for all $i,j \in \{1, 2, \dots, n\}$, $f$ is $\mu$-strongly convex, with $\mu = \min\{U_{ij}^2\}$." (Theorem 3.1, Sec. 3.1). "This implies logarithmic static regret for OGD against any fixed topology comparator" (Sec. 1, Contributions), with step sizes η_t = 1/(αt) (App. A, Thm. A.1).
- **Compared against:** standard O(√T) static regret of OGD for general convex losses (Remark after Thm. 3.1).
- **Concerns:**
  - numerics: confirmed for μ. The diagonal of U is 1e-5, so μ = 1e-10 and L²/(2μ) ≈ 5·10⁹·L² (`code/utility_functions.py:17,55,83`).
  - Theory scope: confirmed. Every OGD call uses a constant step; no 1/(μt) schedule exists (`code/algorithm_evaluation.py:381,384,194,541`).
  - Assumption G.2 (gradient bounded on all of ℝ^{n×n}) cannot hold for a strongly convex quadratic (*inferred*, L0).
  - Text error: App. A calls the fixed-comparator metric "dynamic regret"; it is static regret.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | μ = min U_ij² (Iridium U) | not stated | not run (1e-10 by construction, read from code) | `L1_code.md`; `code/utility_functions.py:17,55,83` |
- **Verdict:** not tested
- **Where it holds:** not tested

### C4: Path-length-tuned OGD has lower regret; on Starlink ASTRA-OGD has lowest regret and runs ~89% faster
- **Claim:** "we show that a deployed OGD with the fine-tuned step-size $\eta = \sqrt{\frac{P(U_1, \dots, U_T)}{T}}$ achieves a smaller regret, therefore superior results, than a deployed OGD with the standard step-size $\eta = \frac{1}{\sqrt{T}}$ used in OCO." (Sec. 4, Fig. 1). "while ASTRA-OGD achieves a regret of \(2294.224\), ASTRA-OCG sees an increase of 640\%, obtaining a regret value of \(14659.08\)" and "taking on average \(62.857_{\pm 6.058}\)(s), a 89\% faster execution than ASTRA" (App. "Online Algorithms on Starlink data"; Table 11, Fig. 3)
- **Compared against:** OGD with η = 1/√T (Iridium); ASTRA-OCG with η = 1/T^{3/4}, σ_t = min{1, 2/√t}; offline ASTRA and GUTO on the first 70 Starlink snapshots.
- **Concerns:**
  - data_leakage: confirmed. P = 9393 is hard-coded with no code that computes it (`code/algorithm_evaluation.py:384`); the regret comparator is offline ASTRA on the same trajectory (`:357,371-377`).
  - paper_code_mismatch (OCG): confirmed. `lr = 1 / 2*(runs**(3/4))` evaluates to T^{3/4}/2, ~16 000× the stated step at T = 1000 (`code/algorithms/admm_topology_configuration.py:181`); σ_t mixing is missing (`:199-220`). OCG's higher regret and P-violations may come from this bug (*inferred*).
  - paper_code_mismatch (Starlink): confirmed. Code uses √12490, not √3280.452 (`code/algorithm_evaluation.py:194`); covers 3 topologies, not 70 (`:166`); init line would fail (`:175-178`, *inferred*). No code for regret, #{¬P} or Table 12 timing.
  - unstated_cost: confirmed. 89% compares one gradient step + projection against a full offline solve (`code/algorithms/admm_topology_configuration.py:129-157`), and OGD leaves 6153 links that violate P (Table 11).
  - weak_statistics: confirmed. Fig. 1 is one deterministic trajectory (`code/algorithm_evaluation.py:356-400`).
  - Text error: 14659.08 / 2294.224 is a 539% increase, not 640%.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Starlink regret, ASTRA-OGD / ASTRA-OCG | 2294.224 / 14659.08 | not run | Paper App. "Online Algorithms on Starlink data" |
  | Starlink ASTRA-OGD time | 62.857 ± 6.058 s | not run | Paper App. "Online Algorithms on Starlink data" |
  | Table 11, #{¬P} ASTRA-OGD / ASTRA / ASTRA-OCG | 6153 / 0 / 15199 | not run | Paper Table 11 |
- **Verdict:** not tested
- **Where it holds:** not tested

### C5: ASTRA-OGD adapts to satellite removal/addition without recomputing
- **Claim:** "We see that ASTRA-OGD easily adapts to the addition and removal of satellites, while ASTRA-OCG seems to struggle with satellite addition" (Sec. 4, "Changes in constellation topology"; Fig. 2)
- **Compared against:** GUTO's offline solution re-solved each step, via Avg-RpE = ‖X_GUTO − X‖²_F / nnz(X_GUTO) (`code/sat_rem_exp/algorithm_evaluation.py:67-70,100-109`); ASTRA-OCG. Iridium-like, 6 satellites removed at step 301, restored at 650 (`:57-65`).
- **Concerns:**
  - weak_statistics: cleared in part. L0 *inferred* a single draw; the code averages 3 seeds (42–44) with ±std bands (`code/sat_rem_exp/algorithm_evaluation.py:292`, `code/algorithm_evaluation.py:428-472`). Three draws is still few; the caption does not mention them.
  - code_elsewhere: open. The generation loop is commented out and, if re-enabled, raises TypeError (`code/sat_rem_exp/algorithm_evaluation.py:48-50,295-299` vs `code/algorithms/offline_topology_configuration.py:29-31`). Fig. 2 is plotted from shipped pickles of unknown origin (not loaded).
  - paper_code_mismatch: confirmed. OCG uses the same wrong step and no σ_t (`code/sat_rem_exp/admm_topology_configuration.py:160`); inner ε is 1e-6, not 1e-7 (`:146,232`).
  - selective_reporting: only the residual to GUTO is shown, not graph metrics; only the 66-satellite case.
  - data_leakage (*inferred*): step uses hindsight P = 9393 (`code/sat_rem_exp/algorithm_evaluation.py:77`).
  - Minor: `_update_sats_per_plane` may charge a removed first-of-plane satellite to the previous plane (`code/sat_rem_exp/algorithm_evaluation.py:17`); whether seeds 42–44 hit this is open.
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
  | Fig. 2, Avg-RpE after removal/re-addition | shown as a curve, no numbers | not run | Paper Fig. 2 |
- **Verdict:** not tested
- **Where it holds:** not tested

## 3. Paper vs code
Differences that matter, from `L1_code.md`:

| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C1 | Constellation for Table 10 | Same Iridium-like instance | 11 planes × 6 satellites, utility told 6 × 11 (`code/algorithm_evaluation.py:593-594`) | **No** |
| C1 | GUTO solver | "generic solver calls"; not named | CVXPY → SCS, `eps=1e-7`, `acceleration_lookback=0` (acceleration off); canonicalization timed (`code/algorithms/offline_topology_configuration.py:77`) | Unstated in paper |
| C1 | Table 10 protocol | "run until achieving the same result", 10 runs | Both at ε = 2e-14, ASTRA uses H not H+C; GUTO iteration count discarded; "same result" never checked (`code/algorithm_evaluation.py:600-622`) | Partly |
| C1 | Hyper-parameter selection | Ablations incl. "real-world data" | All ablations on the Iridium evaluation instance; no Starlink ablation code (`code/algorithm_evaluation.py:223-275`) | Partly |
| C2 | Starlink data | ~288 snapshots (*inferred*) | 4 snapshots shipped (`code/constellation_info/`) | **No** |
| C2 | Table 3 driver | Mean ± std over all time steps, H and H+C | Reads missing files, crashes at unpack, H only (`code/algorithm_evaluation.py:81-82,89,91,104`) | **No** |
| C2 | Table 5 timing | DoTD, GUTO, ASTRA, 10 runs | One snapshot, H only; no DoTD code (`code/algorithm_evaluation.py:278-327`) | Partly |
| C2 | Loss within 10⁻³; most fully connected topologies | Sec. 4; Sec. 1 | `loss_function` never called; no CC = 1 count (`code/algorithm_evaluation.py:123-159,330-333`) | Not in code |
| C3 | OGD step for log regret | η_t = 1/(αt) | Constant steps everywhere (`code/algorithm_evaluation.py:194,381,384,541`) | N/A (theory not exercised) |
| C4 | Starlink OGD η | √(3280.452/T) | √12490/√T (`code/algorithm_evaluation.py:194`) | **No** |
| C4 | Starlink online horizon | First 70 topologies | 3 topologies; init would fail (`code/algorithm_evaluation.py:166,175-178`) | **No** |
| C4/C5 | OCG step size | 1/T^{3/4} | T^{3/4}/2 by operator precedence (`code/algorithms/admm_topology_configuration.py:181`; `code/sat_rem_exp/admm_topology_configuration.py:160`) | **No** |
| C4/C5 | OCG mixing σ_t | σ_t = min{1, 2/√t} | Absent, i.e. σ_t ≡ 1 (`code/algorithms/admm_topology_configuration.py:199-220`) | **No** |
| C5 | Inner ADMM ε | 10⁻⁷ | 1e-6 (`code/sat_rem_exp/admm_topology_configuration.py:146,232`) | Partly |
| C5 | Fig. 2 reproducibility | — | Generation commented out; re-enabled raises TypeError (`code/sat_rem_exp/algorithm_evaluation.py:48-50,295-299`) | Not reproducible as committed |
| App. MIP | OGD step for GUROBI comparison | √(P/T), P = 9393 implied | √939.3/√T (`code/algorithm_evaluation.py:541`) | No (minor) |

## 4. Reproduction
Not run.

## 5. Not tested
- All five claims: no L2 or L3 was run, so no number was reproduced or tested.
- C2 Table 3, the DoTD comparison and "largest number of fully connected topologies": the released code and data cannot produce them (4 of ~288 snapshots, crashing driver, no DoTD code, no CC = 1 count). L1 recommends reporting this rather than testing.
- C4 Table 11, Fig. 3, the 62.857 s figure and Table 12: not reproducible from the released code (wrong step size, 3 topologies, missing data and regret code).
- C3: L1 judged it a scope finding that needs no run (μ = 1e-10 by construction; no experiment uses the 1/(μt) schedule).
- Motif and MA-IILP baselines: no code in the repo.

## 6. How to rerun
- Audit: `./audit.sh 2609.33993 --level <level>`
- Test: no L3 test
- Environment: none

## 7. Provenance
- Paper: LaTeX source `paper/src/neurips_2026.tex` and its `\input` files; arXiv ID from `paper/SOURCE.txt`; version and fetch date not recorded in the level files
- Code: https://github.com/JDNorberto/ASTRA-NeurIPS26 at commit 72f531f16a4e5b605d7bd1ad51528864f7701d28
- Logs: `papers/2609.33993/logs/`
