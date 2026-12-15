- **R1.1** [blocking] open: C1 (a),(b): the identity is hand-transcribed and "human-checked" with no human in the loop; make the script parse `main.tex:401-405` and assert equality with the transcription, mismatch gives INCONCLUSIVE.
- **R1.2** [blocking] open: C1 (c),(e): a lower-bound claim has no failure condition for fewer atoms than the bound; add "construction < 30 atoms does not hold" in (c), and "even s: construction < lower bound; odd s: construction ≠ prod(b+1)" in (e).
- **R1.3** [advisory] open: C1 (c): r_f for b=(1,1,2,4) is probably about 10-12, so "at least 30" is unverified; state this in the VERDICT line.
- **R1.4** [advisory] open: C1 overall: Acc-D gives 6, so PARTLY HOLDS is foreseeable; reconcile "counts as not holding as stated" with the PARTLY HOLDS rule in one sentence.
- **R1.5** [advisory] open: C2 C-ref: say which precision and which toy weights/seed the control uses.
- **R1.6** [advisory] open: C2 scale: float64 `full` probably over the 1 h clock; interleave blocks so the 500-line gate is met on all 13.
Negotiation: draft round 1
