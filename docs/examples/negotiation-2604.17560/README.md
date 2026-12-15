# A real rule negotiation: DC paper (2604.17560), unattended L3, 2026-12-15

Files from one unattended L3 run of `docker-audit.sh 2604.17560 --level L3 --unattended` (image `v0.7`), kept as an
example of the rule negotiation and of a report from an unattended run. L0–L2 had been done earlier (interactively);
the brief was cut by hand to two quick claims (C1, C2) and a 1 h wall clock for this test. The rule was drafted
after L2, so it is not blind to L2's results (the report says so).

| File | What it is |
|---|---|
| [`brief.md`](brief.md) | the approved brief (the agent's draft, with the human edits marked) |
| [`L3_rule.md`](L3_rule.md) | the settled pass/fail rule |
| [`rule_review_draft_r1.md`](rule_review_draft_r1.md), [`rule_review_draft_r2.md`](rule_review_draft_r2.md) | the reviewer's two rounds (`CHANGES NEEDED`, then `ACCEPT`) |
| [`rule_response_draft_r1.md`](rule_response_draft_r1.md) | the author's answers to round 1 |
| [`rule_diff_draft_r2.txt`](rule_diff_draft_r2.txt) | the rule changes between the rounds |
| [`points_draft_r1.md`](points_draft_r1.md), [`points_draft_r2.md`](points_draft_r2.md) | the ledger after each round |
| [`negotiation.log`](negotiation.log) | the script's timestamps for the negotiation |
| [`data_check.md`](data_check.md) | the data check after L2 |
| [`L3_test.md`](L3_test.md), [`report.md`](report.md) | the test and the report |

Paths inside the files (`results/...`, `logs/...`, `work/...`) refer to the paper folder of that run, which is not
included. This is a copy for reading; the audit of record for this paper is [`papers/2604.17560/`](../../../papers/2604.17560/).
