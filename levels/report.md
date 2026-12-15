Write the report for `{{P}}`.

1. Read every level file that exists in `{{P}}/`: `L0_read.md`, `L1_code.md`, `L2_reproduce.md`, `L3_test.md`.
2. Read `template/report.md`. Copy it to `{{P}}/report.md` and fill in every `<...>` field.
3. Rules:
   - Keep every heading, table and column exactly as in the template, in the same order. Do not add sections.
   - Use only what the level files say. Every number keeps its source file. Do not run anything.
   - A level that was not run is written as "not run" in the summary and its section says "Not run."
   - Verdicts use only: **holds**, **does not hold**, **inconclusive**, **not tested**. Without L3, a claim is
     "not tested" even if L0/L1 found strong flags; the flags go in the "Concerns" column.
   - Copy each L3 verdict with its qualifiers, word for word, wherever it appears (the summary table and the
     claim's section): the code it was tested on (e.g. "(paper-era 8b34e6a)", "(pinned code)") and the setting it
     is limited to (e.g. "on CPU against a compiled loop"). A verdict without its code version can be read as a
     verdict on code it was not tested on.
   - **How the run was approved:** {{APPROVAL_NOTE}} If a brief was accepted without review, say so in one plain
     sentence in the summary ("The scope and scale of L2/L3 were chosen by the agent and not reviewed by a
     person."). Where `{{P}}/brief.md` gives a claim's "cannot show" limit, state it next to that claim's verdict.
     If the L3 rule was approved after an agent review rather than by a person, put "(rule reviewed by an agent,
     not a person: check the rule before citing)" next to every **does not hold** verdict. If `{{P}}/L3_rule.md`
     has a section "Unresolved review points", list each point next to the verdict of the claim it concerns. If a
     person approved the rule over open review points, say so in the summary and list the points' numbers.
     If `{{P}}/data_check.md` lists L2 statements as wrong, correct them where the report uses them.
     If the note says points were **ruled over the author's objection**, name each next to the verdict of the claim
     it concerns, with the author's objection in a few words (from `rule_response.md` and the archived responses in
     `logs/`), so a reader can see where the agents disagreed and who decided.
   - Keep it short and plain. Someone who has not read the paper should understand the summary.
