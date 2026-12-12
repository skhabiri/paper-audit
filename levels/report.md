Write the report for `{{P}}`.

1. Read every level file that exists in `{{P}}/`: `L0_read.md`, `L1_code.md`, `L2_reproduce.md`, `L3_test.md`.
2. Read `template/report.md`. Copy it to `{{P}}/report.md` and fill in every `<...>` field.
3. Rules:
   - Keep every heading, table and column exactly as in the template, in the same order. Do not add sections.
   - Use only what the level files say. Every number keeps its source file. Do not run anything.
   - A level that was not run is written as "not run" in the summary and its section says "Not run."
   - Verdicts use only: **holds**, **does not hold**, **inconclusive**, **not tested**. Without L3, a claim is
     "not tested" even if L0/L1 found strong flags; the flags go in the "Concerns" column.
   - Keep it short and plain. Someone who has not read the paper should understand the summary.
