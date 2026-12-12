# L0 read: ASTRA: ADMM-Accelerated Topology Reconfiguration for Dynamic Satellite Constellations (2609.33993)

Source read: LaTeX in `paper/src/neurips_2026.tex` plus its `\input` files (`Files/`, `Tables/`, `Figures_tex/`).
The PDF could not be rendered here (no poppler), so references are to sections, tables and figures, not pages.
Table and figure numbers are *inferred* from caption order in the source; the LaTeX label is given with each.
No `focus.md` exists for this paper, so C1–C5 are the main claims only.

## Paper
- Title: "ASTRA: ADMM-Accelerated Topology Reconfiguration for Dynamic Satellite Constellations"
- Authors: João Norberto, Ricardo N. Ferreira, Cláudia Soares (NOVA School of Science and Technology)
- Venue/date: NeurIPS 2026 style with the `preprint` option, i.e. not marked as accepted (`neurips_2026.tex:12`). Date not stated in the source; *inferred* September 2026 from the arXiv ID.
- arXiv ID: 2609.33993 (`paper/SOURCE.txt`)
- Builds on the authors' own earlier paper, Norberto et al., "Online Learning for Dynamic Constellation Topologies", arXiv:2603.25954 (`mybib.bib:584`). This paper calls that method "GUTO" and uses it as the main baseline.
- Code: https://github.com/JDNorberto/ASTRA-NeurIPS26 (footnote in Sec. 4, "Numerical Experiments")

## Claims

### C1: ASTRA matches GUTO's topology on Iridium-like data in ~22% less time (and up to ~3× less at equal precision)
- **Claim (quoted):** "Furthermore, GUTO and ASTRA are equivalent, with ASTRA requiring approximately 22\% less execution time. Under comparable stopping criteria, the performance of ASTRA with respect to GUTO increases even further, up to three times faster (Appendix~\ref{app:time-eps-equal})." (Sec. 4, "State-of-the-art comparison"; Table 2 `tab:iridium-like_constellation`; Table 10 `tab:time_astra_guto_eps_2e-14`)
  - Table 2: GUTO E 128, A-Deg 3.88, CC 1, A-SP 3.767, Time 0.091 s; ASTRA 128, 3.88, 1, 3.767, 0.071 s. (0.091 → 0.071 s is a 22.0% cut.)
  - Table 10 ("run until achieving the same result", 10 runs): GUTO 0.991 ± 0.008 s, ASTRA 0.356 ± 0.051 s (ratio 2.78).
  - Abstract: "ASTRA matches or improves topology quality, presenting a good trade-off with computational time on synthetic constellations".
- **Compared against:** GUTO (the authors' earlier formulation, solved by "generic optimization pipelines"/"generic solver calls", Sec. 1; the solver itself is not named in the text). Also +Grid, ×Grid, DoTD and Motif on graph metrics. GUTO uses "the same \(\lambda\) and approximation" as ASTRA, with \(\Lambda = 10^{-4} I\) for both (Sec. 4, "Ablation study").
- **Stated setup:** Iridium-like synthetic constellation, "6 elliptical orbital planes, each one with 11 satellites per plane" (Sec. 4). ASTRA: λ = 0.6, ρ = 1, proj_its = 5, FOV approximation "H+C"; ADMM stop when relative change of the dual variable < ε = 10⁻⁷. Hardware for timing: "an M5 Pro MacBook Pro CPU". Seeds/repeats: Table 2 gives single values with no spread; Table 10 is "average ... over 10 runs". GUTO's own stopping rule is not given; App. "Time comparison under Equal precision" says "it is not possible to define identical stopping criteria for ASTRA and GUTO, we run both algorithms until convergence".
- **What would show it does not hold:** Run both with the authors' code on the Iridium-like instance, repeated (e.g. ≥10 timings each) on one machine. The claim fails if ASTRA's median time is not clearly below GUTO's (e.g. less than ~10% lower, or overlapping spreads), or if the final graph metrics (E, A-Deg, CC, A-SP) differ. It also fails if, with both stopped at the same final objective gap, ASTRA is not ≥2× faster.
- **Flags:**
  - `weak_statistics`: the 22% comes from single sub-0.1 s timings with no spread (Table 2).
  - `hardware_dependence`: millisecond-scale wall-clock times on a laptop CPU (Sec. 4: "executed on an M5 Pro MacBook Pro CPU").
  - `unequal_tuning`: ASTRA's ρ, proj_its and λ were picked by ablation on this same Iridium instance (App. "Ablation Studies", Tables 7–9), while GUTO's solver settings are only described as "the same \(\lambda\) and approximation". The stopping rules also differ ("not possible to define identical stopping criteria").
  - `weak_baseline`: GUTO is the authors' own earlier method run with an unnamed "generic" solver. Which solver it uses, and how it is configured, decides the speedup.
  - `data_leakage` (*inferred*, mild): hyper-parameters were selected on the same Iridium instance on which the comparison is reported.
  - Text vs table (not a checklist flag): App. "Time comparison" says "GUTO takes on average 64\% more execution time than ASTRA". Table 10 gives 0.991 vs 0.356 s, which means GUTO takes 178% more time, or equivalently ASTRA takes 64% less. The direction of the percentage is wrong in the text. "up to three times faster" rounds the measured 2.78×.

### C2: On real Starlink data, ASTRA keeps GUTO's connectivity at lower cost (15% faster than GUTO, 83% faster than DoTD)
- **Claim (quoted):** "In terms of wall-clock time (Tab.~\ref{tab:times_offline}), ASTRA achieves 83\% faster execution time on average when compared with DoTD and 15\% when compared with GUTO, obtaining a similar loss function value to GUTO, up to a precision of \(10^{-3}\)." (Sec. 4, "Starlink data"; Table 5 `tab:times_offline`). Also: "On real Starlink data, ASTRA preserves the connectivity quality of SOTA and attains the largest number of fully connected topologies while offering substantially lower computational cost." (Sec. 1, Contributions). And: "only GUTO and ASTRA attain fully connected topologies in at least some runs" (Sec. 4; Table 3 `tab:offline_starlink`).
  - Table 5 (10 runs): +Grid 0.021 s, ×Grid 0.026 s, DoTD 3262.927 ± 48.097 s, GUTO 665.027 ± 2.093 s, ASTRA 567.949 ± 5.615 s. (Cuts of 14.6% vs GUTO and 82.6% vs DoTD.)
  - Table 3, CC (lower is better), H approximation: GUTO 1.233 ± 0.491, ASTRA 1.264 ± 0.533. H+C: GUTO 1.642 ± 0.878, ASTRA 1.646 ± 0.878. DoTD 4.211, +Grid 9.038, ×Grid 3.346.
- **Compared against:** GUTO, DoTD, +Grid, ×Grid. "we do not evaluate Motif, as its implementation is not designed to support constellations with orbital planes containing a varying number of satellites" (Sec. 4). Who implemented DoTD, and with what settings, is not stated.
- **Stated setup:** "1591 Starlink satellites, distributed across 50 orbital planes, containing between 14 and 64 satellites, whose state was retrieved every five minutes during a period of 24 hours" (Sec. 4). This gives 288 snapshots (*inferred*). Same parameters as Iridium "with the exception of \(\text{proj}_{its}= 20\) and \(\tau = -0.45\)". Metrics are "mean values and their respective standard deviations across all time steps". Timing is "after 10 runs" (Table 5 caption). Hardware: "Wall clock time experiments were executed on an M5 Pro MacBook Pro CPU, with Starlink metric experiments executed in 4 cores of an Intel(R) Xeon(R) Gold 6330". It is ambiguous which machine produced the Starlink times in Table 5 (*inferred*).
- **What would show it does not hold:** On the same Starlink snapshots and one machine, time ASTRA and GUTO per topology. The claim fails if ASTRA is not faster than GUTO by more than run-to-run spread, or if GUTO's final objective is better than ASTRA's by more than 10⁻³. Count the snapshots with CC = 1 for each method. If GUTO has more fully connected snapshots than ASTRA, the "largest number of fully connected topologies" claim for ASTRA fails.
- **Flags:**
  - Text vs table (not a checklist flag): the Contributions sentence credits ASTRA with "the largest number of fully connected topologies". Table 3 reports no count of CC = 1 snapshots, and GUTO's mean CC is lower than ASTRA's under both approximations. The table supports "GUTO and ASTRA" jointly, not ASTRA alone.
  - `hardware_dependence`: Starlink times are minutes-scale wall clock, and the text names two different machines without saying which one timed Table 5.
  - `weak_baseline`: no source or configuration is given for DoTD. Its 3262.9 s per topology is ~5.7× ASTRA's, and the 83% headline rests on it. GUTO's solver is unnamed (see C1).
  - `unequal_tuning`: proj_its and τ were changed for Starlink "due to increased complexity". The text does not say whether GUTO's solver tolerances were adjusted too. Stopping rules differ (ε on ASTRA's dual variable vs GUTO's unstated rule).
  - `selective_reporting`: Motif is dropped on Starlink. The ASTRA-vs-GUTO gap is 15%, with a 10⁻³ objective tolerance, and the text calls it "substantially lower computational cost".
  - Observation (*inferred*): at ~568 s per topology, ASTRA is slower than the 300 s snapshot interval of the data.

### C3: For entry-wise nonzero utilities the objective is strongly convex, so OGD has logarithmic static regret
- **Claim (quoted):** "Then, if $U_{ij} \not= 0$ for all $i,j \in \{1, 2, \dots, n\}$, $f$ is $\mu$-strongly convex, with $\mu = \min\{U_{ij}^2\}$." (Theorem 3.1 `thm:strong-convexity-proof`, Sec. 3.1; proof in App. C). And: "This implies logarithmic static regret for OGD against any fixed topology comparator" (Sec. 1, Contributions), via the restated bound "\mathrm{Regret}_T \leq \frac{L^2}{2\alpha}(1+\log T)" with "step sizes \(\eta_t = \frac{1}{\alpha t}\)" (App. A, Theorem A.1 restating Hazan Thm. 3.3).
- **Compared against:** the standard \(O(\sqrt{T})\) static regret of OGD for general convex losses (Remark after Thm. 3.1).
- **Stated setup:** the utility used is \(U = \lambda U^{\text{3-closest}} + (1-\lambda) U^{\text{sat\_dist\_rec}}\) with λ ∈ [0, 1). "The diagonal values, where $d_{ij} = 0$, are bounded by \(1\times 10^{-5}\)". "Each row of the utility matrices is normalized by its maximum value." (Sec. 4)
- **What would show it does not hold:** Compute μ = min U_ij² for the U the experiments actually use, and the gradient bound L over the feasible set. If L²/(2μ)·(1+log T) is larger than the linear-in-T regret for any realistic T, the bound is vacuous. Separately, check whether any reported experiment runs OGD with η_t = 1/(μt). If none does, the log-regret claim has no empirical counterpart.
- **Flags:**
  - Theory scope (not a checklist flag): the experiments run OGD with a constant step η = √(P/T) or η = 1/√T (Sec. 4, Fig. 1), not with η_t = 1/(αt), so the log-regret guarantee is never exercised empirically. With diagonal utilities of ~10⁻⁵ before row normalization, μ = min U_ij² is plausibly ~10⁻¹⁰ (*inferred*). The bound constant L²/(2μ) would then be very large, which the Remark concedes in general terms ("the strong convexity constant ... deteriorates as they approach zero").
  - Theory assumption (not a checklist flag, *inferred*): App. G Assumption G.2 requires "$\| \nabla f_t(X) \|_F \leq L$, $\forall X \in \mathbb{R}^{n \times n}$". A strongly convex quadratic has unbounded gradient on all of ℝ^{n×n}, so this holds only if restricted to a bounded set. This affects C4/the dynamic-regret theorem more than C3.
  - Text error (not a checklist flag): App. A defines the best fixed comparator in hindsight and then says "the metric is called \emph{dynamic regret}". This should say static regret.
  - `numerics` (*inferred*, minor): μ at ~10⁻¹⁰ scale and objective comparisons "up to a precision of \(10^{-3}\)" may make strong convexity numerically invisible. L1 should check the dtype.

### C4: OGD with a path-length-tuned step size achieves lower regret, and on Starlink ASTRA-OGD has the lowest regret and runs ~89% faster than offline ASTRA
- **Claim (quoted):** "In Fig.~\ref{fig:regret_comparison}, we show that a deployed OGD with the fine-tuned step-size $\eta = \sqrt{\frac{P(U_1, \dots, U_T)}{T}}$ achieves a smaller regret, therefore superior results, than a deployed OGD with the standard step-size $\eta = \frac{1}{\sqrt{T}}$ used in OCO." (Sec. 4, Fig. 1 `fig:regret_comparison`). Starlink online: "Regret-wise, while ASTRA-OGD achieves a regret of \(2294.224\), ASTRA-OCG sees an increase of 640\%, obtaining a regret value of \(14659.08\)" and "taking on average \(62.857_{\pm 6.058}\)(s), a 89\% faster execution than ASTRA" (App. "Online Algorithms on Starlink data"; Table 11 `tab:online_vs_offline_strl_70its`, Fig. 3).
  - The comparator path length is computed from the offline run: "we consider the offline ASTRA as the dynamic comparator, for which we obtain $P(U_1, \dots, U_T) \approx 9393$" (Iridium). For Starlink, "$\sqrt{\frac{3280.452}{T}}$".
  - Table 11 (70 Starlink snapshots, "H"): ASTRA-OGD E 2746.68, CC 1.855, #{¬P} 6153 (A-#{¬P} 89.174). ASTRA E 2897.87, CC 1.171, #{¬P} 0. ASTRA-OCG #{¬P} 15199.
- **Compared against:** OGD with η = 1/√T (Iridium). ASTRA-OCG with η = 1/T^{3/4}, σ_t = min{1, 2/√t}. Offline ASTRA and GUTO (Starlink, 70 snapshots).
- **Stated setup:** Iridium-like constellation (Fig. 1) and the first 70 Starlink topologies with the "H" approximation (App. on Starlink online). Seeds/repeats for regret curves are not stated. Hardware is not stated for the 62.857 s figure.
- **What would show it does not hold:** Re-run OGD with both step sizes, with P estimated from a *different* window or constellation run than the one evaluated. If the tuned step no longer gives lower regret, the gain comes from using hindsight information. Also, if OGD's regret advantage over OCG disappears once outputs are restricted to links allowed by P, the claim does not hold.
- **Flags:**
  - `data_leakage`: the "fine-tuned" step uses P computed from the offline comparator sequence on the same run that is then evaluated ("Exploiting the previous experiment, we consider the offline ASTRA as the dynamic comparator"). Regret is also measured against that comparator.
  - `unstated_cost`: the 89% time saving of ASTRA-OGD sets "around six to seven thousand" online iterations against one offline ASTRA solve. Per-topology work is not equalized. OGD also gives up feasibility: "3,25\% of the connections of these topologies do not conform with matrix \(P\)" (6153 infeasible links in Table 11).
  - `weak_statistics`: no repeats or spread are reported for the regret curves (Fig. 1, Fig. 3).
  - Text vs numbers (not a checklist flag): 14659.08 / 2294.224 = 6.39, i.e. a 539% increase, not "an increase of 640\%".
  - `hardware_dependence`: the 62.857 s and the OCG times in Table 12 come from an unstated machine.

### C5: Online ASTRA-OGD adapts to satellite removal/addition without recomputing from scratch
- **Claim (quoted):** "We see that ASTRA-OGD easily adapts to the addition and removal of satellites, while ASTRA-OCG seems to struggle with satellite addition" (Sec. 4, "Changes in constellation topology"; Fig. 2 `fig:adapt_online_rem_add`). Conclusion: "adapts to satellite additions and removals without recomputing the topology from scratch".
- **Compared against:** GUTO's offline solution as the reference matrix, through "Avg-RpE" = ‖X_on − X_GUTO‖²_F divided by the count of nonzeros in X_GUTO. ASTRA-OCG is the other online method.
- **Stated setup:** Iridium-like constellation. "randomly select six satellites to be removed", removed at iteration 300 and restored at iteration 650 (Fig. 2 caption). OGD η = √(9393/T). The curve is "smoothed". The number of random draws is not stated (*inferred*: one).
- **What would show it does not hold:** Repeat the removal over several random 6-satellite subsets and seeds. If ASTRA-OGD's Avg-RpE after removal/re-addition does not return to its pre-event level within a fixed number of iterations in most draws, the claim fails. It also fails if the resulting thresholded graphs differ from GUTO's on E/CC/A-SP.
- **Flags:**
  - `weak_statistics`: a single random removal is shown, with a smoothed curve and no spread.
    - *Correction (2026-12-11, from L1):* the code averages 3 removal draws (seeds 42–44) and plots ±std bands (`code/sat_rem_exp/algorithm_evaluation.py:292`, `code/algorithm_evaluation.py:428-472`). "Single draw" was wrong; three draws is still few. See `L1_code.md`.
  - `selective_reporting`: only the residual to GUTO is shown, not the graph metrics after the event. The adaptation is only shown on the 66-satellite synthetic case, not on Starlink.
  - `data_leakage` (*inferred*): the step size uses P = 9393 from the C4 hindsight computation.

## Risk summary
- **Speedups depend on unequal stopping rules and an unnamed baseline solver (C1, C2).** ASTRA stops on a dual-variable criterion (ε = 10⁻⁷). GUTO's rule and solver are not stated, and the paper concedes identical criteria are "not possible". The 22% and 15% gains are small enough to flip with solver settings or hardware (`unequal_tuning`, `weak_baseline`, `hardware_dependence`).
- **The Iridium headline rests on single sub-0.1 s timings (C1).** No spread is given, and ASTRA's hyper-parameters were tuned on the same instance (`weak_statistics`, `data_leakage`). The "64% more" sentence in the appendix gets the direction of the percentage wrong.
- **Starlink connectivity is credited to ASTRA but the table favours GUTO (C2).** Mean CC is 1.233 for GUTO vs 1.264 for ASTRA, and no count of fully connected snapshots is reported. The 83% gain over DoTD depends on a DoTD implementation the paper does not describe.
- **The tuned OGD step uses hindsight from the evaluated run (C4, C5).** P is computed from the offline comparator on the same data. OGD's speed also comes with 6153 links that violate the feasibility matrix P (`data_leakage`, `unstated_cost`). The "640%" figure should be 539%.
- **The log-regret theorem is not what the experiments run (C3).** The guarantee needs η_t = 1/(μt), with μ = min U_ij² likely tiny given the 10⁻⁵ diagonal. The experiments use constant steps. The gradient-bound assumption on all of ℝ^{n×n} cannot hold for a strongly convex quadratic (*inferred*).
- **Results are mostly from one instance with no seeds (C1, C4, C5).** Iridium results come from one constellation. The removal experiment uses one random draw. Regret curves show no repeats (`weak_statistics`).
