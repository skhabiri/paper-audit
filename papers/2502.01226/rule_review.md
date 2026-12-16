# Rule review: Adaptive Prior Selection in Gaussian Process Bandits with Thompson Sampling (2502.01226)
Reviewed 2026-12-15 by a separate agent, round 2 (draft). Rule file reviewed: L3_rule.md as it stands now.

## Earlier points
- R1.1: resolved: the margin is now m = r × mean R_HP(5) with r = 2.5/88.3 ≈ 2.83% (`L3_rule.md:28-36`, branch 5 at :132-133, branch 4 note at :130-131), so "holds" needs the interval to exclude a rise the size of Table 5's own (`main.tex:1469`). The Counts arithmetic (:102-107) is redone correctly: 2.5 − 1.8 = 0.7, 2.5 − 3.2 = −0.7, and the strong threshold 0.7 − 0.9 = −0.2.
- R1.2: noted: the failed-seed definition is now exact (`L3_rule.md:110-113`). A traceback fails at once. A kill fails only after its one retry also dies.
- R1.3: noted: `Done`, the exit code and the traceback flag are now read from each run's saved stdout and stderr (`L3_rule.md:83-87`). This matches the code: the logger writes only to the file (`DiscretePriorGPBandit.py:22-23`) and `print("Done")` is at :206.
- R1.4: noted: arm/f identity is now marked *inferred* and hash-checked in quick mode (`L3_rule.md:69-78`). The cites hold: the oracle branch rebuilds models at `DiscretePriorGPBandit.py:161`, `GPBlackbox` is built at :167, and the torch RNG calls in `BaseGPModels.py` are at :344, :381 and :388 only.
- R1.5: noted: the line cites are fixed (`HyperPrior.py:127` inside the call at :126, `PriorEliminationGP.py:220` inside the call at :219). Both checked.

## C4: HP-GP-TS regret does not increase with |P|
| Check | OK? | Finding |
|---|---|---|
| Quote | yes | Unchanged since round 1 and verbatim: `main.tex:325` and `:334`. The Table 5 rows are at `:1469` and `:1472`; `:615` and `:617` are quoted exactly. This is the claim the brief selects (C4). |
| Scope | yes | "Does not hold" uses the literal reading: any clear increase. "Holds" now requires the 95% upper bound to fall below Table 5's own rise (r ≈ 2.83% of mean R_HP(5)), so a "holds" verdict rules out the rise the test exists to check (R1.1 resolved). The family limit and the endpoint limit (\|P\| = 8 and 12) are stated in the verdict line. The smallest passing margin is reported next to r and 5%. |
| Computable | yes | Every condition is a number in `summary.json`/`per_run.csv`, and the run-status columns now come from the saved stdout/stderr. Branches 1→6 are ordered. Branches 4, 5 and 6 cover every remaining case, ties included. N_eff < 300 goes to branch 2d. The reachability for m ≈ 2.5 is stated correctly. There is one minor gap in the seed-set wording (R2.1, advisory). |
| Reference | yes | f_opt is the exact maximum over the 500 arms (`BaseGPModels.py:349`), so it is a brute-force maximum by construction. The rule also guards it with the per-step regret ≥ −1e-6 check and the parser-vs-`plot/utils.py` check. |
| Scale and noise | yes | The comparison is paired by seed with s.e. = sd(d_s)/√N, and seeds are the independent units. With the tighter m, "holds" needs Δ̂ < ≈ 0.7 at N = 1000 (strong: < ≈ −0.2). At N = 300 a "holds" needs an observed decrease, and it is weak there anyway. The rule says both. "Does not hold" at about 2 s.e. agrees with the brief's "cannot show" line. |
| Fairness | yes | HP-GP-TS is compared with itself at \|P\| = 5 and 16, with the same code, flags, seeds, device path and wave. |
| Code tested | yes | The rule tests the pinned `cea169f` (one squashed commit; no paper-era commit exists, per L1). The verdict line says so, and the rule states that the verdict covers the released code only. |
- **R2.1** [advisory] C4 Computable: under "Analysed seed set" (`L3_rule.md:108-114`), a seed with a run that exits cleanly but fails the setup check (for example a wrong row count) is neither "complete" nor "failed". The wording therefore silently ends the analysed range at that seed, and branch 2a ("any analysed run fails the setup check") can never fire. A systematic setup error still ends in "inconclusive" through 2d (N_eff < 300), and a sporadic one lowers N_eff, so this cannot produce a wrong verdict. Suggestion: count such a seed as part of the analysed set, so that 2a fires ("…in which every seed is complete, failed, or has a run that finished without error but fails the setup check (→ branch 2a)"), or state that it ends the range and is listed.

## Decision
Verdict: ACCEPT

Review round: draft 2
Reviewed rule sha256: 134bb01d05900310e82798186b3e7c866d10cda8de503fdbe32b18589f2f4a60
