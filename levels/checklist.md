# Risk checklist

Patterns that often decide whether a claim holds. L0 flags what the paper text suggests; L1 confirms or clears
each flag in the code. Use these names in the level files.

| Flag | Look for |
|---|---|
| `weak_baseline` | baseline in an interpreted language or single-threaded; an old library version; "our implementation of X"; a hardware claim ("64-core CPU") the code does not actually use |
| `unequal_tuning` | the method's search space or budget is wider than the baseline's; a parameter tuned for one and fixed for the other; the baseline taken from another paper's numbers |
| `paper_code_mismatch` | architecture, data size, split, step counts, learning rates or preprocessing differ between the paper and the code |
| `numerics` | float32 subtraction of two large, growing terms (absolute times or positions); a correctness check against a reference that uses the same formula |
| `weak_statistics` | few seeds; "significant" from non-overlapping intervals; no paired comparison; best-of-N reported as typical |
| `unstated_cost` | comparison at equal epochs or steps when one method does much more work per step (inner loops, extra passes) |
| `code_version` | the released code is newer than the paper: commits after the paper's date that fix or change code a claim depends on ("fix", a changed formula or default), so the code you get is not the code behind the paper's numbers |
| `code_elsewhere` | no code link in the paper, but code in a supplementary, another branch, or a different repository |
| `hardware_dependence` | wall-clock budgets or speedups that change with the machine |
| `selective_reporting` | only some datasets, seeds or settings shown; a headline figure from a setting not described in the text |
| `data_leakage` | test data used in tuning or early stopping; overlap between train and test |
