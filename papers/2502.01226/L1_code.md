# L1 code audit: Adaptive Prior Selection in Gaussian Process Bandits with Thompson Sampling (2502.01226)

## Code
- Source: https://github.com/MachineLearning-DecisionMaking/Adaptive-Prior-Selection-GP-Bandits, commit
  `cea169f1dc19b1ba4a06bfd736d5543a3506c606`, found by search. The paper has no code link. A GitHub repository search
  for "prior selection" thompson sampling turned it up; the arXiv abs page, the arXiv HTML v1/v3 and the NeurIPS 2026
  poster page carry no link. It is treated as the authors' code because the README names the paper and arXiv
  2502.01226 (`README.md:1-3`), the BibTeX entry lists Sandberg and Haghir Chehreghani (`README.md:73-80`), and the
  only commit is authored by "Jack Sandberg <jack.sandberg@chalmers.se>". The owning GitHub organisation is not linked
  from the paper.
- Size: 9 algorithm/driver modules (~1,600 lines), 4 data scripts, 10 SLURM scripts, plotting scripts. Read in full
  before any run (rule 10). `data_scripts/pems_download.py` calls `curl` through `subprocess.run` with an argument list
  and rejects anything but header/cookie options (`pems_download.py:10-33`). It needs a PeMS login cookie.

## Code version
- Paper date: 2025-02-03 (arXiv v1, "Efficient Prior Selection in Gaussian Process Bandits with Thompson Sampling").
  The source audited in L0 is the current version. arXiv lists v2 2025-09-26, v3 2026-03-12 and v4 2026-06-08 (current
  title). The paper states no date for its experiments. Pinned commit date: 2026-11-06, after every arXiv version.
- Later commits that change code a claim depends on: **none readable.** The public history is one squashed commit,
  `cea169f 2026-11-06 Initial public release (private commit 61e7c38)`.
  `git log --since=2025-02-03` returns only that commit. `git rev-list -1 --before=2025-02-03 HEAD` and
  `--before=2026-06-08` both return nothing. There are no other branches or tags. So the diff between the code behind
  the paper's numbers and the released code cannot be read. The release itself shows the code was edited after the
  experiments:
  - `tests/golden_logs.sh:2`: "Regression check for refactors: runs every algorithm for a few steps … and compares the
    logs with logs recorded before the change". The reference logs are not in the repository, and the script says to
    "Record and check on the same machine" (`:8-9`).
  - `uv.lock` pins packages uploaded after v1–v3: botorch 0.18.1 (uploaded 2026-06-08, `uv.lock:88-90`), jax 0.9.2
    (2026-03-18, `uv.lock:542-544`), gpytorch 1.15.2 and linear-operator 0.6.1 (2026-02-27/28, `uv.lock:467-469`,
    `:812-814`). `pyproject.toml:21` requires `torch>=2.12.0`. The locked environment therefore cannot be the one that
    produced the v1–v3 numbers. Whether it produced the v4 numbers is unknown (botorch 0.18.1 was uploaded on v4's date).
  - `experiment_scripts/subspace.sh:44` writes to `experiment_output/subspace-ol-16-4-3-dummy-$num_priors/`. The plot
    scripts and the README read `subspace-ol-16-4-3-<P>` (`plot/cumulative_regret.py:175`, `plot/scaling.py:133`,
    `README.md:46`). The script was edited after the runs that fed the tables.
  - `README.md:53`: "Since the random numbers differed between the architectures, the runs are kept separate". Per-seed
    results are architecture-dependent, so L2 can match only distributions, not exact seeds.
- Paper-era commit: **none available** in the public repository. L2 must use the pinned commit `cea169f`. If L2 misses
  a number, the cause cannot be split between a code change and seed or architecture noise without the private
  history (`61e7c38`). The `code_version` flag is set for C2–C5 below.

## Paper vs code
| Claim | Setting | Paper says | Code does (file:line) | Match? |
|---|---|---|---|---|
| C2–C5 | Algorithms in each synthetic run | PE-GP-UCB, oracle GP-UCB, PE-GP-TS, oracle GP-TS, HP-GP-TS, MAP GP-TS, EEI, SCoreBO (Sec. 5) | all 8 launched in parallel per seed (`experiment_scripts/kernels.sh:28-91`) | yes |
| C2–C5 | Seeds | "500 seeds on each setup" (Sec. 5) | `--seed ${SLURM_ARRAY_TASK_ID}` (`kernels.sh:16`), array `1-500` given at submission (`README.md:27`), not fixed in the scripts; `torch.manual_seed(args.seed)` (`DiscretePriorGPBandit.py:140`) | yes (set at submission) |
| C2–C5 | Paired design | "run in parallel in a single job for each seed" (App. E) | same seed for every algorithm; the true prior, $f$ and arm set are drawn before any algorithm-specific randomness (`DiscretePriorGPBandit.py:140-175`). So the per-seed problem is shared and a paired analysis is possible. Whether model construction consumes RNG draws is *inferred* not to; L2 can check from the logged `TruePriorIndex` | yes |
| C2–C5 | Horizon | $T=500$ (Sec. 5) | `--horizon 500` (`kernels.sh:18`, `subspace.sh:39`, `scalinglengthscales.sh:39`, `intel.sh:17`, `pems.sh:18`, `pnwrain.sh:18`) | yes |
| C3 | Long horizon | $T=1500$, HP-GP-TS and EEI only (App. F) | `--horizon 1500`, only `hpts` and `eei` (`long/kernels.sh:18,28-41`, `long/subspace.sh:39`, `long/scalinglengthscales.sh:42`); seed count set at submission, not stated in paper or scripts | yes; seeds unstated |
| C2–C5 | Noise | $\sigma^2=0.25^2$ synthetic | `--sigma_y 0.25` (`kernels.sh:19`); likelihood noise $=\sigma_y^2$ (`BaseGPModels.py:44-48`); observation noise $\sigma_y\cdot\mathcal N(0,1)$ (`BaseGPModels.py:343-344`) | yes |
| C2–C5 | Arms | 500 equidistant in $[0,20]$ (setups 1–2); 500 uniform in $[0,20]^{16}$ (setup 3) | `torch.linspace(lb, ub, num_arms)` (`BaseGPModels.py:384-385`), `torch.rand(...)*(ub-lb)+lb` (`:387-388`), lb=0, ub=20 defaults (`DiscretePriorGPBandit.py:77-78`), `--num_arms 500` | yes |
| C1–C5 | Bayesian setting | $p^*$ uniform over $P$; $f\sim\mathcal{GP}(\mu_{p^*},k_{p^*})$ | `--true_prior_index -1` → `torch.multinomial(uniform)` (`DiscretePriorGPBandit.py:106-109,123-124`); $f$ = one sample of the true prior on the arms (`BaseGPModels.py:377-381`) | yes |
| C2, C5 | Kernel set | RBF, RQ α=0.5, Matérn 5/2, Matérn 3/2, periodic ρ=5, linear $v=0.05^2$; ℓ=1, $k\le1$, zero mean (Sec. 5, App. E.1) | `experiment_specfiles/kernels.yml:1-35`: ℓ=1.0, nu 2.5/1.5, period 5.0, linear variance 0.0025, rq alpha 0.5; `ZeroMean`, no `ScaleKernel` (`BaseGPModels.py:123-131`) | yes |
| C2 | Kernel formulas | RBF $\exp(-\lVert x-\tilde x\rVert^2/\ell^2)$; periodic $\exp(-\tfrac12\sum\sin^2(\cdot)/\ell)$ (App. D) | GPyTorch `RBFKernel`/`PeriodicKernel` (`BaseGPModels.py:107-114`), which use other constants (RBF $/2\ell^2$; periodic $-2\sin^2/\ell^2$; *inferred* from GPyTorch's documented forms, not checked against the locked version) | description differs, *inferred*; experiment is what the code does |
| C4 | Lengthscale family | $|P|\in\{8,\dots,128\}$ equidistant in $[0.5,4]$, RBF | `np.linspace(0.5, 4.0, P)` (`create_lengthscale_specs.py:13`); `scalinglengthscales8.yml:2` = 0.5…4.0 step 0.5 | yes |
| C4 | Subspace family | $d=16$, 4 active dims per prior, RBF ℓ=8, wrap mod 5 for $|P|=5$; ≤3 shared dims | dims `((4-3)*p+i) % P` (`create_subspace_specs.py:19,28`); ℓ=8.0 (`:21`); `P5.yml` = [0,1,2,3]…[4,0,1,2] | yes. The active dims span exactly $|P|$ coordinates, so the design cannot go past $|P|=16=d$ without changing $d$ |
| C2 | δ for elimination methods | "$\delta=0.05$ across all experiments, including the oracle methods" (App. E.1) | `--delta 0.05` on all `peucb`/`pets` runs (`kernels.sh:31,39,48,56`; `intel.sh:30,38`; …) | yes |
| C2 | $\beta_t$ for PE-GP-UCB/-TS | not stated for experiments; Theorem 4.2: $\beta_t=2\log(2|\mathcal X||P|\pi^2t^2/3\delta)$ | $\sqrt{\beta_t}=\sqrt{2\log(|\mathcal X|\pi^2t^2/3\delta)}$, with no $|P|$ and no factor 2 (`PriorEliminationGP.py:46-50`), used as the UCB multiplier (`:171`) and in the elimination threshold (`:107-109,117-119`) | **no** vs Theorem 4.2; same for UCB and TS |
| C2 | $\xi_t$ | Theorem 4.2: $2\sigma^2\log(|P|\pi^2t^2/3\delta)$ (Lemma B.2 uses $6\delta$) | `2*R**2*log(U*(pi*t)**2/(3*delta))` with $U=|P|$ (`PriorEliminationGP.py:57-62`) | yes (Theorem 4.2) |
| C2 | Elimination rule | $|\sum_{S_{t,p_t}}\eta_i|>\sqrt{\xi_t|S_{t,p_t}|}+\sum\sqrt{\beta_i}\sigma_{i,p_t}(x_i)$, only $p_t$ can go (Alg. 2) | `PriorEliminationGP.py:96,107-127`; the last active prior is never removed (`:124`) | yes |
| C2 | PE-GP-UCB implementation | Ziomek et al. 2025; implementation not stated | the authors' own class `PriorEliminationGPUCB` (`PriorEliminationGP.py:158-175`): joint argmax over $(x,p)$ of $\mu+\sqrt{\beta_t}\sigma$ (`:87-89,171`) | own implementation |
| C2 | Oracles | $P_1=\{p^*\}$ | `--oracle` keeps only the true model (`DiscretePriorGPBandit.py:160-165`); same δ and β schedule (no $|P|$ term) | yes |
| C1, C3–C5 | HP-GP-TS | sample $p_t\sim P_t$, one posterior sample, argmax; $P_{t+1}\propto\mathcal N(y_t;\mu_{t,p},\sigma^2_{t,p}+\sigma^2)P_t$ (Alg. 1, Sec. 3.2) | `Categorical(probs).sample()` (`HyperPrior.py:43-46`), `model(input).sample()` + argmax (`:48-58`), update `likelihood(model(x_t)).log_prob(y_t)` + softmax (`:65-78`); data added after the update (`:81`) | yes |
| C3, C5 | MAP GP-TS | $p_t=\arg\max_p P_t(p)$ | `probs.argmax()` (`DiscreteGPMAP.py:13-16`) | yes |
| C3 | EEI | expectation over the discrete hyperposterior computed exactly | $\sum_p P_t(p)\,\mathrm{EI}_p(x)$ with incumbent = max posterior mean under each $p$ (`HyperExpected.py:32-43`) | yes |
| C3 | SCoreBO | BoTorch Community, $M=16$, $N=12$; two changes: `stable_qr_cpu_threshold=8` and einsum (App. E.1) | `--hyper_samples 16 --optimal_samples 12 --acq_batch_size 0` (`kernels.sh:87-89`); threshold 8 (`ScoreBO.py:8`); einsum patch (`:83-87`). **Third, unstated change**: Hellinger distance replaced by a version with `clamp_min(0.0)` (`:36-79`). First arm is uniform random (`:196-198`) | partly. One change is unstated |
| C2–C3 | Real-world priors | bucket-wise empirical mean and covariance (App. E.2) | `meantype: varying` (`intel.yml:3`, `pems.yml:3`, `pnwrain.yml:3`) → per-sensor mean (`BaseGPModels.py:323-324`), `np.cov` (`:38-42`), `IndexKernel` with that covariance (`:277-284`) | yes |
| C2–C3 | Intel split | 46 sensors, 19 days, first 12 train, 7 test; $\sigma^2=0.7^2$ | train if date < 2004-03-11, data to 2004-03-17 (`intel.py:63,138`); 46 sensors enforced (`:76`); `--sigma_y 0.7` (`intel.sh:18`) | yes (dates *inferred* to give 12/7) |
| C2–C3 | PeMS split | I-880, 211 sensors, 06:00–13:00 hourly buckets (7), train 2023-01-01…09-01; $\sigma^2=2.25^2$ | Freeway 880, hours 6–12 (`pems_parse.py:44,60-63`); train `<= 2023-09-01`, test after (`:131-134`); speeds negated (`:75`); `--sigma_y 2.25` (`pems.sh:19`). Sensor count not checkable without the data | yes |
| C2–C3 | PNW split | 167 regions, train < 1980, $\log(\cdot/10+0.1)$, monthly buckets; $\sigma^2=0.41^2$ | `year <= 1979` (`pnwrain.py:98`), `rain/10`, `log(+0.1)` (`:39,46`), group by month (`:90,101`); `--sigma_y 0.41` (`pnwrain.sh:19`). **Unstated filter**: days on which all regions have the same value are dropped (`:95-97`) | partly |
| C2–C3 | Test instance | "select a measurement of all sensors from the test data uniformly at random" (App. E.2) | uniform over bucket files (day/hour/month), then a uniform row in that file (`DataPriorGPBandit.py:95-102`). This is not uniform over measurements when buckets differ in size | minor mismatch |
| C3 | Intel outlier | one seed removed (App. E.2) | files containing `-74.` dropped for Intel only (`plot/utils.py:22-27`; `plot/cumulative_regret.py:254-257`); stated in `README.md:56` | yes, disclosed |
| C3 | "within 1 s.e." / bold rule | "within 1 standard error of the algorithm with the lowest regret" (Sec. 5, App. F) | bold if the intervals $[m\pm\mathrm{se}]$ of the method and the best non-oracle method **overlap** (`plot/utils.py:159-190`), i.e. gap ≤ se(method)+se(best). s.e. = sample std/√n over seeds (`utils.py:129-134`) | **no**: the code's rule is looser than the text's |
| C2–C4 | Table entries | final cumulative regret ± 1 s.e. | mean and s.e. of cumulative regret at the last step (`utils.py:136-150`; `cumulative_regret.py:268-292`; `scaling.py:101-122`) | yes |
| C5 | Accuracy | $\sum_t\mathbf 1\{p_t=p^*\}/T$ | diagonal / total of the confusion matrix pooled over seeds and steps (`confusion_matrices.py:22-33,75`). Every run has $T$ rows, so this equals the mean over seeds | yes |
| C1 | $\bar\gamma_T(P_1)$ vs $|P|\hat\gamma_T$ (Fig. 3 left) | "greedily maximal information gain" | greedy variance-maximising information gain divided by $(1-1/e)$, an upper bound on the MIG (`plot/information_gain.py:103-150`); $\bar\gamma$ for uniform $P_1$ = $\sum_p\gamma_{\lceil t/|P|\rceil,p}$ (`plot/utils.py:218-225`) | yes |
| C2–C5 | Hardware | A100/A40/T4/V100 GPUs; ~5 min per seed-job; 250 GPU-h; 40 min per seed at $|P|=128$ | `#SBATCH --gpus 1`, `-t 0-00:15:00` (`kernels.sh:2-3`); 2 h for the lengthscale scaling runs (`scalinglengthscales.sh:3`); float64 everywhere (`DiscretePriorGPBandit.py:137`) | consistent |

## Flags
- **code_elsewhere** (C2–C5): confirmed. The paper has no link, but the code exists in a public GitHub repository
  under the "MachineLearning-DecisionMaking" organisation; the only commit is by the first author's Chalmers address.
  See Code.
- **code_version** (C2–C5): confirmed. It cannot be resolved with public material. The one squashed commit
  (2026-11-06) postdates all four arXiv versions. It ships a "regression check for refactors"
  (`tests/golden_logs.sh:2`) without the reference logs, a lock file whose packages postdate v1–v3 (`uv.lock:88-90`,
  `:542-544`), and an output path that no longer matches the plotting code (`subspace.sh:44` vs `scaling.py:133`).
  There is no paper-era commit. L2 runs `cea169f`, and a failure to match cannot be blamed on code changes alone.
- **unequal_tuning** (C2): open, narrowed. PE-GP-UCB and PE-GP-TS use the same δ=0.05 and the same $\beta_t$ schedule
  (`PriorEliminationGP.py:46-50`), and neither schedule is tuned. Both schedules are smaller than Theorem 4.2's (no
  $|P|$, no factor 2), so the code does not inflate PE-GP-UCB's exploration beyond the stated theory. It is still the
  conservative theory-style value: from the formula, $\sqrt{\beta_t}\approx4.6$ at $t=1$ and $\approx6.8$ at $t=500$ for
  $|\mathcal X|=500$ (*computed from the formula, not measured*). The TS methods have no comparable knob in arm
  selection. C2's gap to PE-GP-UCB therefore depends on β. The paper's oracle argument (Sec. 5) covers only Kernel and
  Subspace (Table 2). An L3 test with a scaled-down β for PE-GP-UCB would settle it.
- **weak_baseline** (C2): confirmed. PE-GP-UCB is the authors' own implementation (`PriorEliminationGP.py:158-175`).
  No reference implementation is cited, and the β schedule differs from both the paper's Theorem 4.2 and its
  Lemma B.1. Whether it matches Ziomek et al.'s β is *open* (not checked against that paper).
- **weak_baseline / unequal_tuning** (C3, SCoreBO): confirmed, minor. SCoreBO has a third library change that App. E.1
  does not mention: the Hellinger distance is replaced by one with `clamp_min(0.0)` to avoid NaNs (`ScoreBO.py:36-79`).
  N=12 and M=16 are as stated. SCoreBO's large regret does not decide any claim (C3 is decided against EEI, PE-GP-TS and
  MAP), so this stays minor.
- **weak_statistics** (C3): confirmed, and stronger than L0 said. The tie criterion in the code is "±1 s.e. intervals
  overlap" (`plot/utils.py:181-186`), which allows a gap up to se(method)+se(best). Two of the paper's ties hold only
  under that rule (arithmetic on paper numbers):
  - PeMS (Table 2): HP-GP-TS 1327.8 ± 107.9 vs PE-GP-TS 1214.2 ± 81.5. The gap is 113.6 > 107.9 and > 81.5, but
    ≤ 189.4 = 107.9 + 81.5.
  - Lengthscale at $T=1500$ (Table 3): EEI 45.7 ± 5.0 vs HP-GP-TS 39.7 ± 1.2. The gap is 6.0 > 5.0 and > 1.2, but
    ≤ 6.2 = 5.0 + 1.2. This is the App. F sentence "EEI is still within 1 standard error".
  
  No paired test is used, although the design is paired (same seed, same $f$, see table).
  **Correction to L0:** L0 wrote that the PeMS gap (113.6) "is within HP-GP-TS's own s.e. (107.9)". That is wrong:
  113.6 > 107.9. A dated note has been added to `L0_read.md`.
- **weak_statistics** (C4, C5): open. Nothing in the code changes them. The scaling numbers are final-step means and
  s.e. (`scaling.py:101-122`), and the accuracy is pooled with no interval (`confusion_matrices.py:75`). Per-seed logs
  hold everything a paired or interval analysis needs (`p_t` and `regret` per step, `PriorEliminationGP.py:139-155`,
  `HyperPrior.py:86-128`).
- **selective_reporting** (C3): cleared for the Intel seed: the removal of seed 74 is disclosed in the paper and the
  README, and applies to all methods (`plot/utils.py:22-27`). Still open: the $T=1500$ seed count, which neither the
  scripts nor the paper state.
- **selective_reporting** (C4): confirmed for the subspace design limit. The construction ties the number of active
  coordinates to $|P|$ (`create_subspace_specs.py:19,28`), so $|P|=16=d$ is the largest possible value without changing
  the design. The lengthscale family is near-duplicate by construction (`create_lengthscale_specs.py:13`).
- **paper_code_mismatch** (C2): confirmed. The $\beta_t$ in the code differs from Theorem 4.2's (see the table), so the
  PE-GP-TS experiments do not run the analysed algorithm's parameters. The theorem itself (C1) is unaffected.
- **paper_code_mismatch** (C2, C3): confirmed, minor. (a) The PNW preprocessing drops days on which every region has
  the same value, which is unstated (`pnwrain.py:95-97`). (b) Test instances are drawn uniformly over buckets, then
  rows, not over measurements (`DataPriorGPBandit.py:95-102`). (c) The App. D kernel formulas differ from GPyTorch's
  (*inferred*). (d) `subspace.sh:44` writes to a `-dummy-` directory that the plot scripts never read.
- **numerics** (C2–C5): open, low risk. Everything runs in float64 (`DiscretePriorGPBandit.py:137`,
  `DataPriorGPBandit.py:109`). The real-world priors use empirical covariances with a root decomposition
  (`BaseGPModels.py:280`) and are checked against the target matrix by assertion (`:283-284`).
- **hardware_dependence** (C2–C5): confirmed for exact reproduction only. Per-seed results differ by CPU architecture
  (`README.md:53`; `tests/golden_logs.sh:8-9`) and are likely to differ between GPU and CPU (*inferred*). No claim
  depends on wall-clock time.
- **C1 constant inconsistencies** (L0: $\sqrt{12\ldots}$ vs $\sqrt{14\ldots}$; $\eta$ vs $\eta_T$; $3\delta$ vs $6\delta$):
  open. HP-GP-TS uses no confidence set in the code. The only $\beta_t$ it computes, for logging, matches Theorem 4.4,
  $2\log(|\mathcal X|t^2/\sqrt{2\pi})$ (`HyperPrior.py:115`). The code cannot settle a proof question; it belongs to L3
  (proof check).

## For L2
- Environment: Python 3.11 (`.python-version`), uv project with the locked versions torch 2.12.0, gpytorch 1.15.2,
  botorch 0.18.1 (SCoreBO via `botorch_community`), linear-operator 0.6.1, jax 0.9.2, numpy 2.4.6, polars 1.41.2,
  scipy 1.17.1 (`uv.lock`). `jax[cuda13]` is installed only on Linux (`pyproject.toml:13`). Copy the code to
  `work/`, then `UV_PROJECT_ENVIRONMENT=.venv_$(uname -m) uv sync` there. On macOS `uname -m` is `arm64`, and the
  scripts `source .venv_$(uname -m)/bin/activate` (`kernels.sh:9-10`). The plots need SciencePlots and possibly LaTeX
  (`README.md:13`).
- Hardware: the paper used one GPU per seed-job. The code falls back to CPU (`DiscretePriorGPBandit.py:136-139`).
  `compute.txt` says local only, no GPU. Exact per-seed agreement is not expected (architecture-dependent RNG); compare
  means and s.e. over seeds.
- Data: synthetic needs none. PNW is included (`data/pnwrain.50km.daily.4994.nc`, 9.3 MB); run
  `python data_scripts/pnwrain.py`. Intel: download `data.txt.gz` from https://db.csail.mit.edu/labdata/labdata.html to
  `data/intel.txt`, then run `python data_scripts/intel.py`. PeMS needs a Caltrans PeMS account and a browser cookie
  for 365 daily files of ~30 MB each, about 11 GB (`data/pems_response.txt`; `README.md:22`). Likely out of scope
  locally.
- Required fixes in the `work/` copy (note each): (1) change `subspace.sh:44` `-dummy-$num_priors` → `-$num_priors`, so
  that the output lands where `plot/scaling.py:133` and `plot/cumulative_regret.py:175` read it. (2)
  `plot/cumulative_regret.py` loads the synthetic, `_long1500` and real-world directories in one `main()`
  (`:196-266`), so a partial reproduction needs a trimmed copy to build Table 2 without the others.
- Command for each headline number (run from the repository root of the `work/` copy; `s` = 1…500):
  - Table 2 Kernel column (C2, C3, C5 Fig. 4): `SLURM_ARRAY_TASK_ID=$s bash experiment_scripts/kernels.sh`, then
    `python plot/cumulative_regret.py --refresh-cache` → `wip_figures/joint_final_regret.tex`, and
    `python plot/confusion_matrices.py --refresh-cache` → `confmats_kernels*.pdf` (accuracy cell).
  - Table 2 Lengthscale column and Table 4 (C2–C4): `SLURM_ARRAY_TASK_ID=$s bash experiment_scripts/scalinglengthscales.sh -P {8,16,32,64,128}`,
    then `python plot/scaling.py --refresh-cache` → `regret_lengthscale.tex`.
  - Table 2 Subspace column and Table 5 (C2–C5): `SLURM_ARRAY_TASK_ID=$s bash experiment_scripts/subspace.sh -P {5,8,12,16}`
    (after fix 1), then `plot/scaling.py` → `regret_subspace.tex`.
  - Table 2 real-world columns (C2, C3): `intel.sh`, `pems.sh`, `pnwrain.sh` with the same pattern, then
    `plot/cumulative_regret.py`.
  - Table 3 (C3): `long/kernels.sh`, `long/scalinglengthscales.sh -P 8`, `long/subspace.sh -P 5` →
    `wip_figures/long_regret.tex`.
  - Every run's stdout/stderr is teed to `papers/2502.01226/logs/`. The per-algorithm `.log` files under
    `experiment_output/` are the result files.
- Estimated cost: the paper reports ~5 GPU-minutes per seed for all 8 algorithms (App. E). That is ~42 GPU-h per
  setting at 500 seeds, 250 GPU-h for Table 2, and ~330 GPU-h more for $|P|=128$ alone. CPU-only local cost is unknown
  and SCoreBO is the expensive method. *Rough, to be measured*: time 2 seeds of `kernels.sh` with and without SCoreBO
  first, then choose the seed count. A plausible local scope is Kernel, Lengthscale ($|P|=8$), Subspace ($|P|=5$) and
  PNW without SCoreBO. Intel is optional (public download). PeMS, $|P|\ge32$ lengthscale and the $T=1500$ runs are
  likely out of local budget unless timing says otherwise.

## Suggested next step
Go to L2. The code is complete, readable and maps onto every stated setting, apart from the unstated $\beta_t$ and the
minor preprocessing differences above. The audit cannot stop here because three questions need numbers:

1. **C3 (main risk)**: the "within 1 s.e." claim rests on an overlapping-intervals rule (`plot/utils.py:159-190`).
   Under that rule PeMS and the $T=1500$ lengthscale tie pass, and under the stated single-s.e. reading they fail.
   L2 should reproduce Table 2 for the feasible settings. L3 should apply a paired comparison per seed, which the
   design supports.
2. **C2**: reproduce the TS-vs-PE-GP-UCB gap. Then, in L3, run PE-GP-UCB with a reduced β (e.g. $\sqrt{\beta_t}$ scaled
   by 0.5 and 0.25) to see whether the gap survives the tuning the paper's oracle argument does not cover
   (Lengthscale).
3. **C4**: reproduce the subspace $|P|=5..16$ row for HP-GP-TS and test the trend (88.3 → 90.8) with a pre-registered
   slope rule. The design cannot go past $|P|=16$, so "does not increase" can only be tested on this range.

C5 (accuracy 63.2% vs 62.9%) comes for free from the same logs. C1 is a proof question; check it separately and do
not run anything for it. Everything L2 runs uses `cea169f` with the `code_version` caveat above.
