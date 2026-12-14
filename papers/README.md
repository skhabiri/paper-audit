# Example audits

Audits of five papers, run with this repository to test it. They are examples of the output, not published reviews.

| Paper | Level | Notes |
|---|---|---|
| [2604.01342](2604.01342/report.md) Hawkes prefix-scan likelihood | L2 | C1/C2 on a free Colab T4, C3 on CPU; memory scaling reproduces, the speedup over autograd is under 10×, Table 4's likelihood and gradient errors do not reproduce (reference code indexes α transposed) |
| [2604.17560](2604.17560/report.md) Multi-block DC functions | L3 | code passed with `--code` (OpenReview supplementary); L2 and L3 run locally on CPU; C4 holds against tuned SGD at equal epochs |
| [2605.09209](2605.09209/report.md) Bilevel HG-MS | L3 | appendix claim added with `--claim`; L2 and L3 run on RunPod H100 PCIe pods (about $3.10 in all); C1 reproduced, and holds at matched outer steps |
| [2609.33993](2609.33993/report.md) ASTRA satellite topology | L1 | control: a paper whose main speed claim held up in our own runs |
| [2610.37906](2610.37906/report.md) HRF-Res resonant reservoirs | L1 | default run |

**Status.** Two claims have a verdict, each under a rule written before the run: DC's C4 and bilevel's C1, both of
which hold at L3. Every other claim is "not tested".
- Two audits ran experiments:
  - DC reproduced its paper's numbers at L2 and tested C4 at L3.
  - Bilevel reproduced C1's numbers at L2 and tested C1 at matched outer steps at L3.
- A reproduction shows that the authors' numbers come back. It is not a test of the claim, so it gives no verdict.
- The other three audits only read the papers and the code.

The concerns in every report are automated warning signs, each with a page or `file:line` to check. Some may be
wrong. They are not findings that a paper is wrong, and they have not been reviewed by the papers' authors.

Each folder holds the level files (`L0_read.md`, `L1_code.md`, and where run `L2_reproduce.md` and `L3_test.md`) and
the report. Folders that reached L2 or L3 also hold `work/` (the scripts and locked environment that ran) and
`results/`. The papers, the authors' code, downloaded data and the agent logs are not included; `./audit.sh <id>`
downloads the paper again.
