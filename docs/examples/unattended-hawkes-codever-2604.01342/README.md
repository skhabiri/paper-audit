# Unattended audit with the code-version fix: Hawkes paper (2604.01342), 2026-12-15

Files from the rerun in [docs/autonomy-design.md](../../autonomy-design.md) (section 8). This is the same paper and the
same flow as the [phase A test](../unattended-hawkes-2604.01342/), run again after the code-version fix (commit
`f14033e`): L1 dates the authors' code against the paper, and the brief and the rule say which version of it each
claim is tested on. The image was built locally from that commit; no published image has the fix yet.

```
./docker-audit.sh 2604.01342 --level L3 --unattended    # L0, L1, the brief; stops
./audit.sh 2604.01342 --approve brief                   # the one human touch, brief unedited
./docker-audit.sh 2604.01342 --level L3 --unattended    # rule, negotiation, L2, data check, L3, report
```

The second run took about 1.5 hours (09:35 to 10:59 UTC) on an 8-core CPU, no GPU. The rule was drafted before L2,
before any result was seen, and settled by the agents in two rounds.

| File | What it is |
|---|---|
| [`L1_code.md`](L1_code.md) | the code audit; its `## Code version` section names the paper-era commit `8b34e6a` |
| [`brief.md`](brief.md) | the brief as the agent drafted it, approved without edits; its `## Code` section sets which code each claim runs on |
| [`L3_rule.md`](L3_rule.md) | the settled pass/fail rule; the paper-era commit decides the exactness verdict |
| [`rule_review.md`](rule_review.md), [`rule_response.md`](rule_response.md), [`points.md`](points.md) | the reviewer's last round, the author's answers and the ledger |
| [`data_check.md`](data_check.md) | the data check after L2 |
| [`L2_reproduce.md`](L2_reproduce.md), [`L3_test.md`](L3_test.md), [`report.md`](report.md) | reproduction, test and report |
| [`VERDICT.txt`](VERDICT.txt) | the L3 script's verdict output, per commit and per N |
| [`status.md`](status.md) | the script's and the agent's timestamps |

**How it compares**

| | Interactive | Phase A (`v0.7`) | This rerun (fix) |
|---|---|---|---|
| Code that decides exactness | paper-era | current `52b7bbf` | paper-era `8b34e6a` |
| Exactness | **does not hold (paper-era code)**: γ gradient off by up to 8.1e-2 | **holds** | **does not hold (paper-era 8b34e6a)**: γ gradient off by up to 1.35 at N=10⁶ (limit 1e-4) |
| Human touches | approvals at each level and on the rule | 1 | 1 |

The fix did what it was for: the question L1 left open in phase A was settled in L1, and the verdict was decided on
the code behind the paper's numbers. Read the verdict with these caveats:

- The current code also fails here (26 of 76 gradient checks), where phase A found it holds. The data, the epoch-10
  fitted parameters and the larger N matter, not only the code version. Many large errors sit on small gradient
  entries.
- The α gradient fails too (up to 1.2). The interactive audit flagged only γ, so part of this verdict rests on a
  finding it did not make. The weakest violations are 1.0 to 1.1 times the limit at N=100.
- The summary table in `report.md` leaves "(paper-era 8b34e6a)" off the verdict; `L3_test.md` and `VERDICT.txt`
  have it.
- Speed: "does not hold on CPU against a compiled loop (current code)", against the agent's own numba loop. This
  says nothing about the paper's A100 timing.

Paths inside the files (`results/...`, `logs/...`, `work/...`) refer to the paper folder of that run, which is not
included. This is a copy for reading; the audit of record for this paper is [`papers/2604.01342/`](../../../papers/2604.01342/).
