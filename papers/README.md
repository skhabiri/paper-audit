# Example audits

Audits of six papers, run with this repository to test it. They are examples of the output, not published reviews.

| Paper | Level | Notes |
|---|---|---|
| [2604.01342](2604.01342/report.md) Hawkes prefix-scan likelihood | L3 | L2: C1/C2 on a free Colab T4, C3 on CPU; memory scaling reproduces, the speedup over autograd is under 10×. L3 on CPU against a float64 reference: C3 (exactness) does not hold for the paper-era code, whose γ gradient is off by up to 8e-2 at N = 10⁶; the authors' later code fixes it |
| [2604.17560](2604.17560/report.md) Multi-block DC functions | L3 | code passed with `--code` (OpenReview supplementary); L2 and L3 run locally on CPU; C4 holds against tuned SGD at equal epochs |
| [2605.09209](2605.09209/report.md) Bilevel HG-MS | L3 | appendix claim added with `--claim`; L2 and L3 run on RunPod H100 PCIe pods (about $3.10 in all); C1 reproduced, and holds at matched outer steps |
| [2609.33993](2609.33993/report.md) ASTRA satellite topology | L1 | control: a paper whose main speed claim held up in our own runs |
| [2610.37906](2610.37906/report.md) HRF-Res resonant reservoirs | L1 | default run |
| [2605.15018](2605.15018/report.md) Generalized priority-aware Shapley value (GPASV) | L3 | the first **unattended** run (`--unattended --accept-defaults`, in Docker, local CPU, $0): brief taken as drafted, rule approved by a person over open agent-review points (listed in the report). C1 holds at n ≤ 6; C2 holds weakly; C3 does not hold at n ≤ 128 (surrogates less accurate and faster than plain Monte Carlo) |

**Status.** Six claims have a verdict, each under a rule written before the run: DC's C4 and bilevel's C1 hold at
L3; Hawkes' C3 does not hold for the code the paper ran; GPASV's C1 and C2 hold and its C3 does not hold at the
sizes run. Every other claim is "not tested".
- Four audits ran experiments:
  - DC reproduced its paper's numbers at L2 and tested C4 at L3.
  - Bilevel reproduced C1's numbers at L2 and tested C1 at matched outer steps at L3.
  - Hawkes reproduced C1 and C2 at L2 (scaled to a T4) and tested C3 against an independent float64 reference at L3.
  - GPASV ran unattended: L2 at reduced scale on CPU, then L3 under a rule written after L2 (before the rule moved
    ahead of L2), so its strength is capped at moderate.
- A reproduction shows that the authors' numbers come back. It is not a test of the claim, so it gives no verdict.
- The other two audits only read the papers and the code.

The concerns in every report are automated warning signs, each with a page or `file:line` to check. Some may be
wrong. They are not findings that a paper is wrong, and they have not been reviewed by the papers' authors.

Each folder holds the level files (`L0_read.md`, `L1_code.md`, and where run `L2_reproduce.md` and `L3_test.md`) and
the report. Folders that reached L2 or L3 also hold `work/` (the scripts and locked environment that ran) and
`results/`. The papers, the authors' code, downloaded data, result pickles (GPASV's are about 380 MB; `work/run.sh`
and `work/run_l3.sh` make them again) and the agent logs are not included; `./audit.sh <id>`
downloads the paper again.
