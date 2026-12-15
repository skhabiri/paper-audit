# Example audits

Audits of ten papers, run with this repository to test it. They are examples of the output, not published reviews.

> [!NOTE]
> These audits were run to exercise the route (read, brief, rule, test, report) on real papers, not to settle each
> paper's claims exhaustively. Most ran at a reduced scale: on CPU or one small GPU, with smaller sizes, fewer seeds
> or fewer claims than the paper. Each report states the scale it ran at and what that scale can and cannot show, so
> read a verdict as holding for that setting only.

| Paper | Level | Notes |
|---|---|---|
| [2604.01342](2604.01342/report.md) Hawkes prefix-scan likelihood | L3 | L2: C1/C2 on a free Colab T4, C3 on CPU; memory scaling reproduces, the speedup over autograd is under 10×. L3 on CPU against a float64 reference: C3 (exactness) does not hold for the paper-era code, whose γ gradient is off by up to 8e-2 at N = 10⁶; the authors' later code fixes it |
| [2604.17560](2604.17560/report.md) Multi-block DC functions | L3 | code passed with `--code` (OpenReview supplementary); L2 and L3 run locally on CPU; C4 holds against tuned SGD at equal epochs |
| [2605.09209](2605.09209/report.md) Bilevel HG-MS | L3 | appendix claim added with `--claim`; L2 and L3 run on RunPod H100 PCIe pods (about $3.10 in all); C1 reproduced, and holds at matched outer steps |
| [2609.33993](2609.33993/report.md) ASTRA satellite topology | L1 | control: a paper whose main speed claim held up in our own runs |
| [2610.37906](2610.37906/report.md) HRF-Res resonant reservoirs | L1 | default run |
| [2605.04230](2605.04230/report.md) Layerwise LQR preconditioning (LLQR) | L3 | **unattended on Lor GPUs at the paper's scale** (8x H100, 200 epochs, 5 seeds, full CIFAR-100; $34.80): L2 reproduced a smaller gain than Table 1 (+0.58 ± 0.21 pp vs +0.99); L3 trained on 45k and scored the 5k the authors' test-set tuning never saw: C1 holds (moderate), +0.79 pp, 5 of 5 seeds |
| [2110.01950](2110.01950/report.md) Spiked-covariance classification (lda∘pca) | L1 | triage, in the sample batch [`batches/mixed-levels`](../batches/mixed-levels/summary.md); no code released for the method |
| [2502.01226](2502.01226/report.md) Prior selection in GP bandits (HP-GP-TS) | L1 | triage, in the same batch; its [ranking](../batches/mixed-levels/ranking.md) puts this paper's C4 first to test |
| [2502.03503](2502.03503/report.md) Transformers and distribution-independent in-context learning | L0 | read only (`--level L0` on its line in the sample batch) |
| [2605.15018](2605.15018/report.md) Generalized priority-aware Shapley value (GPASV) | L3 | the first **unattended** run (`--unattended --accept-defaults`, in Docker, local CPU, $0): brief taken as drafted, rule approved by a person over open agent-review points (listed in the report). C1 holds at n ≤ 6; C2 holds weakly; C3 does not hold at n ≤ 128 (surrogates less accurate and faster than plain Monte Carlo) |

**Status.** Seven claims have a verdict, each under a rule written before the run: DC's C4, bilevel's C1 and LLQR's
C1 (on held-out data) hold at L3; Hawkes' C3 does not hold for the code the paper ran; GPASV's C1 and C2 hold and its C3 does not hold at the
sizes run. Every other claim is "not tested".
- Five audits ran experiments:
  - DC reproduced its paper's numbers at L2 and tested C4 at L3.
  - Bilevel reproduced C1's numbers at L2 and tested C1 at matched outer steps at L3.
  - Hawkes reproduced C1 and C2 at L2 (scaled to a T4) and tested C3 against an independent float64 reference at L3.
  - GPASV ran unattended: L2 at reduced scale on CPU, then L3 under a rule written after L2 (before the rule moved
    ahead of L2), so its strength is capped at moderate.
  - LLQR ran unattended at the paper's full scale on Lor GPUs: L2 reproduced C1, and L3 tested it on a held-out split.
- A reproduction shows that the authors' numbers come back. It is not a test of the claim, so it gives no verdict.
- The other five audits only read the papers (and four of them the code); three came from a sample batch (`batch.sh`).

The concerns in every report are automated warning signs, each with a page or `file:line` to check. Some may be
wrong. They are not findings that a paper is wrong, and they have not been reviewed by the papers' authors.

Each folder holds the level files (`L0_read.md`, `L1_code.md`, and where run `L2_reproduce.md` and `L3_test.md`) and
the report. Folders that reached L2 or L3 also hold `work/` (the scripts and locked environment that ran) and
`results/`. The papers, the authors' code, downloaded data, result pickles (GPASV's are about 380 MB; `work/run.sh`
and `work/run_l3.sh` make them again) and the agent logs are not included; `./audit.sh <id>`
downloads the paper again.
