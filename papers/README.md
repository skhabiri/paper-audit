# Example audits

Audits of five papers, run with this repository to test it. They are examples of the output, not published reviews.

| Paper | Level | Notes |
|---|---|---|
| [2604.01342](2604.01342/report.md) Hawkes prefix-scan likelihood | L1 | default run |
| [2604.17560](2604.17560/report.md) Multi-block DC functions | L3 | code passed with `--code` (OpenReview supplementary); L2 and L3 run locally on CPU; C4 holds against tuned SGD at equal epochs |
| [2605.09209](2605.09209/report.md) Bilevel HG-MS | L2 | appendix claim added with `--claim`; L2 run on a RunPod H100 PCIe (about $2.20); C1 MNIST numbers reproduced, at 4-7x fewer steps than the paper |
| [2609.33993](2609.33993/report.md) ASTRA satellite topology | L1 | control: a paper whose main speed claim held up in our own runs |
| [2610.37906](2610.37906/report.md) HRF-Res resonant reservoirs | L1 | default run |

**Status.** Only one claim has a verdict: DC's C4, which holds at L3 under the rule written before the run. Every
other claim is "not tested".
- Two audits ran experiments:
  - DC reproduced its paper's numbers at L2 and tested C4 at L3.
  - Bilevel reproduced C1's numbers at L2.
- A reproduction shows that the authors' numbers come back. It is not a test of the claim, so it gives no verdict.
- The other three audits only read the papers and the code.

The concerns in every report are automated warning signs, each with a page or `file:line` to check. Some may be
wrong. They are not findings that a paper is wrong, and they have not been reviewed by the papers' authors.

Each folder holds the level files (`L0_read.md`, `L1_code.md`, and where run `L2_reproduce.md` and `L3_test.md`) and
the report. Folders that reached L2 or L3 also hold `work/` (the scripts and locked environment that ran) and
`results/`. The papers, the authors' code, downloaded data and the agent logs are not included; `./audit.sh <id>`
downloads the paper again.
