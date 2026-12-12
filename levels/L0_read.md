Level L0 (read) for the paper in `{{P}}/paper/`. No code, no web, no experiments.

1. Read the paper: the LaTeX source in `{{P}}/paper/src/` if present, otherwise `{{P}}/paper/paper.pdf`.
2. Find the **main claims**: the 1-5 results the paper's abstract, introduction or conclusion rests on.
   Prefer quantitative claims (a speedup, an accuracy gap, an error bound).
   If `{{P}}/focus.md` exists, it lists claims the user wants covered: each must appear, as C1, C2, ...,
   before the main claims, even if it is in an appendix. Find it in the paper and quote it exactly; if you cannot
   find it, say so under that claim.
3. Read `levels/checklist.md` and flag what the paper text itself suggests.
4. Write `{{P}}/L0_read.md` in exactly this shape:

```
# L0 read: <paper title> (<id>)

## Paper
- Title, authors, venue/date, arXiv ID
- Code: <link given in the paper, or "none given">

## Claims
### C1: <one-line name>
- **Claim (quoted):** "<exact words>" (<page / table / figure>)
- **Compared against:** <baseline and how it is set up, as the paper states>
- **Stated setup:** <data, model/architecture, budget, seeds, hardware>
- **What would show it does not hold:** <a concrete, checkable test, in one or two sentences>
- **Flags:** <flag names from the checklist, each with the sentence or table that raised it, or "none">
### C2: ...

## Risk summary
<3-6 bullets: the flags most likely to matter, and which claim each affects>
```

Keep it factual. Mark anything you infer as *inferred*.
