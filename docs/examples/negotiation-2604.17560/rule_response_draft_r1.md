# Response to papers/2604.17560/rule_review.md (stage draft, round 1)
- R1.1: accept. C1 step 1 now has the script parse `main.tex:401-405` itself and assert equality with the transcription; new reference check R5; a mismatch or parse failure gives INCONCLUSIVE.
- R1.2: accept. (c) now needs exactly 30 atoms in the verified construction (fewer or more does not hold); (e) requires even-s constructions between the lower and upper bound, odd-s equal to prod(b+1), and lists violators.
- R1.3: accept. (c) now says the VERDICT first line reads "lower bound not independently confirmed" (with r_f) when r_f < 30.
- R1.4: accept. One sentence added in (d): "not holding as stated" is what produces PARTLY HOLDS.
- R1.5: accept. C-ref runs in float32 with torch.manual_seed(0), default init, 4 inputs from randn(4,16); the authors' 7.451e-08 is not expected to be matched exactly; criterion stays error < 1e-5.
- R1.6: accept. Settings: float64 lines run in rounds of 100 across all 13 blocks; float32 only after all blocks reach the gate; per-block progress logged each round.
