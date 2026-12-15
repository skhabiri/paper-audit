# L0 read: Adaptive Prior Selection in Gaussian Process Bandits with Thompson Sampling (2502.01226)

Source read: LaTeX `paper/src/main.tex` (no PDF page renderer was available, so references are by section,
table, figure and theorem number rather than page). Section, table, figure and theorem numbers come from their
order in the source (`\numberwithin` section for theorems; appendices A–F in order) — *inferred*, not checked
against the compiled PDF.

## Paper
- Title: "Adaptive Prior Selection in Gaussian Process Bandits with Thompson Sampling"
- Authors: Jack Sandberg, Morteza Haghir Chehreghani (Chalmers University of Technology and University of Gothenburg)
- Venue/date: arXiv preprint (PRIMEarxiv style, no venue named in the source). The source cites
  `sandbergComments2026`, so this version is from 2026 or later (*inferred*). Source fetched 2026-12-15 (`paper/SOURCE.txt`).
- arXiv ID: 2502.01226
- Code: none given (no repository link anywhere in `main.tex`).

## Claims

### C1: Sublinear Bayesian regret bound for HP-GP-TS in terms of the hyperprior-weighted MIG
- **Claim (quoted):** "Our analysis of HP-GP-TS addresses the issues in the previous work and yields a regret bound
  of order $\O(\sqrt{T \bar{\gamma}_T(P_1) \log T})$ where $\bar{\gamma}_T(P_1)$ is a sum of maximum information gains
  with cardinality equal to the horizon $T$ times the hyperprior probability $P_1(\cdot)$ s.t.
  $\bar{\gamma}_T(P_1) < |P| \hat{\gamma}_T$ generally holds." (Sec. 1, Introduction). Formal statement: Theorem 4.4
  (`thm:HPGPTS`, eq. `hpgpts_regret_bound`); key step Lemma 4.3: "for HP-GP-TS, $\E[N_T(p)] = P_1(p)T$ and
  $\E [ \sumt \sigma_{t,p_t}^2(x_t) ] \leq C \bar{\gamma}_T(P_1)$". Abstract: "establish a sublinear regret bound for HP-GP-TS".
- **Compared against:** the bound of EGP-TS (Lu et al. 2023), $\sqrt{|P|\hat\gamma_T}$ dependence, which the paper
  says is invalid (Table 1: "(invalid)"; Sec. 4.3), and PE-GP-UCB/PE-GP-TS's $\sqrt{|P|\hat\gamma_T}$ (Table 1).
- **Stated setup:** Bayesian selection setting, $p^* \sim P_1$ known hyperprior, $f \sim \GP(\mu_{1,p^*},k_{1,p^*})$,
  finite arm set $\Xc \subseteq [0,r]^d$, finite $P$, kernels bounded in $[-1,1]$, Gaussian noise $\sigma^2$,
  $\beta_t = 2\log(|\Xc| t^2/\sqrt{2\pi})$, $\eta_T = 2\log|\Xc|T^6$, concave $\Gamma_p \ge \gamma_{t,p}$ (Theorem 4.4, Lemma 4.3).
  Empirical support: Fig. 3 left, "We note that $\bar{\gamma}_T(P_1)$ is significantly smaller than $|P|\hat{\gamma}_T$" (Sec. 5).
- **What would show it does not hold:** (a) A simulation of HP-GP-TS under the stated Bayesian model (e.g. the kernel
  setup, uniform $P_1$) where mean selection counts $N_T(p)$ differ from $P_1(p)T$ beyond Monte-Carlo error, or where
  the measured Bayesian regret exceeds the evaluated right-hand side of Theorem 4.4. (b) A step in the proof (App. B.2)
  that does not follow, e.g. the constant mismatch noted under Flags.
- **Flags:** none from the checklist apply directly (theory claim). Text inconsistencies to check in L1 (*inferred*
  relevance): the confidence-set radius is "$\xi_t(p) = \sigma \sqrt{12 N_{t-1}(p) \log(T)}$" in Sec. 4.2 but
  "$\xi_t(p) = \sigma \sqrt{14 N_{t-1}(p) \log(T)}$" in App. B.2; the Sec. 4.2 excess reward uses "$\sqrt{\eta}$, for
  $\eta > 0$" while App. B.2 uses $\sqrt{\eta_T}$. Note also the last term of the bound is, in the paper's words,
  "$\O(|P| \sqrt{T}$)" (Sec. 4.2), so the bound's $|P|$ dependence is linear in that term.

### C2: TS-based methods have lower regret than PE-GP-UCB across all experiments
- **Claim (quoted):** "Across the experiments, the Thompson sampling based methods outperform PE-GP-UCB." (Sec. 1);
  "We find that lowering the amount of optimistic exploration leads the algorithms to obtain lower or comparable regret
  than previous work." (Sec. 6, Conclusion). Supporting numbers, Table 2 (`tab:jointregret`), total regret ± 1 s.e.:
  PE-GP-UCB 121.6 / 114.2 / 389.0 / 173.0 / 2159.2 / 506.2 vs PE-GP-TS 62.0 / 61.8 / 177.1 / 106.5 / 1214.2 / 200.9 and
  HP-GP-TS 39.2 / 31.4 / 88.3 / 54.1 / 1327.8 / 167.7 (Kernel / Lengthscale / Subspace / Intel / PeMS / PNW).
  Also: "For the kernel and subspace experiments, PE-GP-TS has lower regret than the oracle GP-UCB." (Sec. 5).
- **Compared against:** PE-GP-UCB (Ziomek et al. 2025), with "$\delta = 0.05$ across all experiments, including the
  oracle methods" (App. E.1). The paper does not state how $\beta_t$ for PE-GP-UCB is set in the experiments, nor
  whose implementation is used.
- **Stated setup:** Synthetic: three setups (6 kernels; 8 RBF lengthscales in [1/2, 4]; 5 priors on 4-of-16-dim
  subspaces, RBF $\ell=8$), $p^*$ uniform over $P$, $\sigma^2 = 0.25^2$, $T = 500$, 500 arms ($[0,20]$ grid for setups 1–2,
  uniform in $[0,20]^{16}$ for setup 3), 500 seeds. Real-world: Intel Berkeley (46 sensors, 12 priors, $\sigma^2=0.7^2$),
  PeMS I-880 2023 (211 sensors, 7 priors, $\sigma^2=2.25^2$), PNW precipitation (167 regions, 12 priors, $\sigma^2=0.41^2$);
  train = first two-thirds in time, test = last third; priors are bucket-wise empirical mean/covariance (Sec. 5, App. E.2).
  Hardware: "a mix of GPUs (Nvidia A100, A40, T4 and V100)", about 5 min per seed-job, "combined 250 GPU-hours" (App. E).
- **What would show it does not hold:** Re-running the six settings with the authors' code at 500 seeds and finding
  PE-GP-UCB's mean total regret not above that of PE-GP-TS and HP-GP-TS in any setting; or showing that PE-GP-UCB with
  a smaller (tuned) $\beta_t$, given the same tuning as the TS methods, closes the gap.
- **Flags:**
  - `unequal_tuning`: the confidence parameters ($\beta_t$, $\delta = 0.05$) drive PE-GP-UCB's exploration, and the
    paper attributes its regret to "excessive optimistic exploration" (Sec. 5). The text does not say whether
    $\beta_t$ follows the theoretical schedule or is tuned. The paper argues against this concern: "even if PE-GP-UCB
    was optimized to perform as well as the oracle, it would still not achieve the regret of the TS methods" (Sec. 5),
    which holds only for Kernel and Subspace (Oracle GP-UCB 68.5 and 217.3 vs PE-GP-TS 62.0 and 177.1, Table 2); for
    Lengthscale, Oracle GP-UCB 48.3 < PE-GP-TS 61.8.
  - `weak_baseline`: no statement of which PE-GP-UCB implementation is used (*inferred*: likely the authors' own).
  - `weak_statistics` (minor here): margins are large relative to s.e. in all settings except PeMS, where s.e. are
    48–130.

### C3: HP-GP-TS has the lowest regret or is within 1 s.e. of the best, in every experiment
- **Claim (quoted):** "Across these experiments, HP-GP-TS has either the lowest regret or is within 1 standard error of
  the algorithm with the lowest regret." (Sec. 5, real-world); "We observe that HP-GP-TS either has the lowest regret or
  is within 1 standard error of the algorithm with the lowest regret across all the experiments." (App. F, Table 2);
  "With the extended time horizon, HP-GP-TS achieves the lowest regret across all synthetic experiments. Although, EEI is
  still within 1 standard error on the lengthscale experiment." (App. F, Table 3: HP-GP-TS 49.1 ± 1.6 / 39.7 ± 1.2 /
  103.4 ± 1.3 vs EEI 62.6 ± 6.2 / 45.7 ± 5.0 / 138.9 ± 9.2 at $T = 1500$). Sec. 5: "HP-GP-TS yields noticeably lower regret".
- **Compared against:** MAP GP-TS, PE-GP-TS, PE-GP-UCB, SCoreBO (BoTorch Community implementation, $M = 16$,
  $N = 12$ — "we increase the $N$ value from 8 to 12", with two GPyTorch changes for speed/memory), EEI (expectation over
  the discrete hyperposterior computed exactly), and oracle GP-TS/GP-UCB given $P_1 = \{p^*\}$ (Sec. 5, App. E.1).
- **Stated setup:** as C2; $T = 1500$ extension only for HP-GP-TS and EEI on the synthetic setups (App. F, Fig. 8, Table 3);
  number of seeds at $T = 1500$ not stated.
- **What would show it does not hold:** In a reproduction at 500 seeds, any of the six Table 2 settings where HP-GP-TS's
  mean exceeds the best non-oracle method's mean by more than one s.e. Specific close calls to check: PeMS (HP-GP-TS
  1327.8 ± 107.9 vs PE-GP-TS 1214.2 ± 81.5), Intel (54.1 ± 3.0 vs EEI 51.6 ± 4.8), Kernel (39.2 ± 1.4 vs EEI 39.0 ± 2.6).
- **Flags:**
  - `weak_statistics`: "within 1 standard error" is used as a tie criterion with unpaired s.e.; the PeMS gap (113.6) is
    within HP-GP-TS's own s.e. (107.9) but larger than PE-GP-TS's (81.5) — the text does not say which s.e. is used.
    *Correction (2026-12-15, L1):* this was wrong. 113.6 > 107.9, so the PeMS gap exceeds both s.e.s. It passes only
    under the overlapping-intervals rule the code applies (gap ≤ 107.9 + 81.5; `plot/utils.py:159-190`). See `L1_code.md`.
    No paired tests across seeds, although all algorithms run on the same seed ("The algorithms were run in parallel in
    a single job for each seed", App. E).
  - `selective_reporting`: "In the Intel experiment, we removed one outlier seed. All methods had a final cumulative
    regret around 6000°C on this instance" (App. E.2). The $T = 1500$ comparison includes only HP-GP-TS and EEI.
  - `unequal_tuning`: SCoreBO's $N$ changed from its paper's 8 to 12 and its GPyTorch internals modified (App. E.1);
    SCoreBO's regret (e.g. 180.4 Kernel, 3460.2 PeMS) is far above the others.
  - `weak_baseline`: SCoreBO run with QR on GPU via `stable_qr_cpu_threshold = 8` and an einsum replacement (App. E.1);
    numerics of these changes are unverified.

### C4: HP-GP-TS regret does not increase with the number of priors |P|
- **Claim (quoted):** "Additionally, we find that the regret of HP-GP-TS does not increase with $|P|$ in our scaling
  experiments." (Sec. 1); contribution bullet: "the regret of HP-GP-TS does not empirically increase with $|P|$"
  (Sec. 1); "In the subspace experiment, the regret of the prior elimination algorithms scales approximately as
  $\sqrt{|P|}$ whilst MAP- and HP-GP-TS are consistently close to the constant regret of the oracle." (Sec. 5, Fig. 5).
  Table 4: HP-GP-TS 31.4 / 31.7 / 30.8 / 30.7 / 31.0 for $|P| = 8,16,32,64,128$; Table 5: HP-GP-TS 88.3 ± 0.9 /
  88.8 ± 0.9 / 89.5 ± 0.9 / 90.8 ± 0.9 for $|P| = 5,8,12,16$.
- **Compared against:** PE-GP-TS, PE-GP-UCB, MAP GP-TS, EEI, SCoreBO, oracles (Tables 4, 5).
- **Stated setup:** Lengthscale: equidistant lengthscales in $[0.5, 4]$, $|P| \in \{8,16,32,64,128\}$. Subspace:
  $|P|$ from 5 to 16, "Each prior can share at most 3 out of 4 dimensions with other priors". "the average difficulty of
  the problem is kept constant such that the regret of the oracle models is constant" (Sec. 5). Other settings as C2.
  $|P|=128$ run took ~40 min per seed, ~330 GPU-hours total (App. E).
- **What would show it does not hold:** A regression of HP-GP-TS total regret on $\log|P|$ (or $|P|$) across the
  subspace settings with a positive slope clearly separated from zero at 500 seeds; the reported values already rise
  monotonically from 88.3 to 90.8 (≈2.8 s.e.), so a reproduction confirming that trend, or extending $|P|$ beyond 16 and
  finding continued growth, would contradict "does not increase".
- **Flags:**
  - `weak_statistics`: the subspace numbers rise monotonically (88.3 → 88.8 → 89.5 → 90.8, s.e. 0.9 each); "does not
    increase" rests on reading this small, consistent rise as noise. Over the same range Oracle GP-TS is flat-to-falling
    (86.0 → 84.8).
  - `selective_reporting`: only two scaling families; the lengthscale family adds near-duplicate priors, and the paper
    itself says "increasing the number of priors above 8 does not affect the regret for any algorithm, likely due to the
    increased redundancy in the priors" (Sec. 5), so that family is weak evidence for the claim. Subspace tops out at
    $|P|=16$. The theory term is $\O(|P|\sqrt{T})$ (Sec. 4.2), so the claim is empirical only.

### C5: HP-GP-TS selects the true prior much more often than the elimination methods
- **Claim (quoted):** "Finally, we analyze the priors selected by the algorithms and observe that HP-GP-TS selects the
  correct prior more often than the other algorithms." (Sec. 1); "The overall ``accuracy" of the selected priors, i.e.
  $\sumt \1\{ p_t = p^* \} / T$, for the elimination-based methods is around $17\%$ in the kernel experiment compared to
  $62.9\%$ and $63.2\%$ for MAP and HP-GP-TS respectively." (Sec. 5, Fig. 4); "In the subspace experiment, HP- and MAP
  GP-TS have an accuracy of around 96\% whereas PE-GP-TS and -UCB have accuracies 30\% and 36\% respectively." (App. F, Fig. 11);
  "PE-GP-UCB selects the Matérn-3/2 kernel more than 96\% of the rounds." (Sec. 5).
- **Compared against:** PE-GP-TS, PE-GP-UCB, MAP GP-TS (confusion matrices, Figs. 4, 11). SCoreBO and EEI do not select a
  single $p_t$ in the same way and are compared by hyperposterior entropy instead (Sec. 5, Figs. 3, 10).
- **Stated setup:** kernel, lengthscale ($|P|=8$) and subspace ($|P|=5$) synthetic setups as C2.
- **What would show it does not hold:** Recomputing $\sumt \1\{p_t = p^*\}/T$ from per-round logs of a reproduction and
  finding HP-GP-TS's accuracy not above the elimination methods' in the kernel setup, or HP-GP-TS's 63.2% vs MAP's 62.9%
  reversed (this one is within noise and the claim "more often than the other algorithms" depends on it).
- **Flags:**
  - `weak_statistics`: HP-GP-TS vs MAP GP-TS accuracy differs by 0.3 points (63.2% vs 62.9%) with no interval given;
    "more often than the other algorithms" is weak against MAP.
  - `selective_reporting`: accuracy numbers given for kernel and subspace only; the lengthscale accuracy is shown only as
    a confusion matrix (Fig. 11b).

## Risk summary
- **No code link in the paper** (`code_elsewhere` to check in L1): every empirical claim (C2–C5) depends on finding the
  authors' implementation; if none exists, reproduction requires re-implementation of all eight methods.
- **PE-GP-UCB's confidence parameter is unstated** (`unequal_tuning`, `weak_baseline`; C2, C3): the size of the
  TS-vs-UCB gap depends on $\beta_t$; the paper's own oracle argument covers only two of three synthetic settings.
- **"Does not increase with |P|" vs a monotone rise** (`weak_statistics`, `selective_reporting`; C4): subspace regret
  for HP-GP-TS goes 88.3 → 90.8 across $|P| = 5..16$, while the theoretical bound grows linearly in $|P|$ in one term.
- **"Within 1 s.e." ties with unpaired errors, plus one removed Intel seed** (`weak_statistics`, `selective_reporting`;
  C3): PeMS, Intel and Kernel are close calls; the seed removal affects all methods' Intel means.
- **SCoreBO modified and re-parametrised** (`unequal_tuning`, `weak_baseline`; C3): $N$ raised from 8 to 12 and GPyTorch
  internals patched; its very high regret should be checked against its reference implementation.
- **Theory constants inconsistent between main text and appendix** (C1): $\sqrt{12\ldots}$ vs $\sqrt{14\ldots}$ in
  $\xi_t(p)$; for PE-GP-TS, Theorem 4.2 uses $\beta_t = 2\log(2|\Xc||P|\pi^2t^2/3\delta)$ and $\xi_t$ with $3\delta$
  while Lemma B.1 and Lemma B.2 use $|\Xc||P|\pi^2t^2/3\delta$ and $6\delta$. Also, the PE-GP-TS bound (Theorem 4.2) has
  a term "left unbounded" ("the sublinearity of $\sumt \sigma_{t,p^*}^2(x^*)$ is not demonstrated", Sec. 4.1), so only
  HP-GP-TS has a sublinear bound.
