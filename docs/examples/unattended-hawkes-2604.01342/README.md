# Unattended audit compared with an interactive one: Hawkes paper (2604.01342), 2026-12-15

Files from the phase A test in [docs/autonomy-design.md](../../autonomy-design.md) (section 8): the Hawkes paper,
already audited interactively in [`papers/2604.01342/`](../../../papers/2604.01342/report.md), audited again from a
fresh folder with the `v0.7` image and no input beyond approving the brief:

```
./docker-audit.sh 2604.01342 --level L3 --unattended    # L0, L1, the brief; stops
./audit.sh 2604.01342 --approve brief                   # the one human touch, brief unedited
./docker-audit.sh 2604.01342 --level L3 --unattended    # rule, negotiation, L2, data check, L3, report
```

The second run took about 1 hour (03:44 to 04:44 UTC) on an 8-core CPU, no GPU. The rule was drafted before L2, before
any result was seen, and settled by the agents in two rounds.

| File | What it is |
|---|---|
| [`brief.md`](brief.md) | the brief as the agent drafted it, approved without edits |
| [`L1_code.md`](L1_code.md) | the code audit; it flags that the pinned commit may postdate the paper's runs |
| [`L3_rule.md`](L3_rule.md) | the settled pass/fail rule |
| [`rule_review.md`](rule_review.md), [`rule_response.md`](rule_response.md), [`points.md`](points.md) | the reviewer's last round, the author's answers and the ledger |
| [`data_check.md`](data_check.md) | the data check after L2 |
| [`L2_reproduce.md`](L2_reproduce.md), [`L3_test.md`](L3_test.md), [`report.md`](report.md) | reproduction, test and report |
| [`status.md`](status.md) | the script's and the agent's timestamps for the second run |

**How it compares with the interactive audit**

| | Interactive | Unattended |
|---|---|---|
| Human touches | approvals at each level and on the rule | 1 (the brief) |
| Claims tested at L3 | exactness only | exactness, speed, scaling |
| Exactness | **does not hold (paper-era code)**: the γ gradient is off by up to 8.1e-2 | **holds** on the current code (`52b7bbf`) |
| Speed | not tested | inconclusive (CPU only) |
| Scaling | not tested | holds (CPU, one seed) |

Both found the same root cause of the paper's gradient errors: the authors' sequential reference computes the γ
gradient from absolute times. The verdicts differ because they tested different code. The interactive audit tested
the code as it was when the paper's numbers were made. The unattended run tested the current commit, which has a
later "gamma grad fix". Its L1 flagged that question and left it open, and nothing in the unattended flow acted on it.
A person reading L1 would have. See section 8 of the design note for what this changes.

Paths inside the files (`results/...`, `logs/...`, `work/...`) refer to the paper folder of that run, which is not
included. This is a copy for reading; the audit of record for this paper is [`papers/2604.01342/`](../../../papers/2604.01342/).
