
## Negotiation: stage `{{STAGE}}`, round {{NROUND}}

The rule's author and the agent that raised the points (the reviewer for the draft rule, the data checker after
L2) settle them by negotiation: the author argues for or against each point, and **the raiser has the final say**.
Every point and its status is kept in `{{P}}/points.md`. Only the raiser writes it, and the script reads it to see
whether the negotiation is making progress.

**Ledger format.** One line per point, exactly like this (the script parses it):

```
- **<ID>** [blocking|advisory] <status>: <the point in one line, and where it stands>
```

**How a point moves:**
1. **The raiser raises it** with status `open` and the smallest change that would fix it.
2. **The author answers** each point in `{{P}}/rule_response.md`, one of:
   - `accept`: make the change (or an equivalent one, and say so).
   - `counter`: make a different change and say why it is better, with its pros and cons in a sentence or two.
   - `dispute`: change nothing and argue that the point is wrong, with evidence the raiser can check (a quote
     with its page, a file:line, a count, a short check).
   - `applied`: for a point with status `ruling`, apply the ruling's text as written. One line of objection may be
     added for the record; it changes nothing.
   Do not accept a point you think is wrong just to finish, and do not dispute one you think is right.
3. **The raiser judges** each answer in the next round:
   - `resolved`: the change fixes the problem (check it in the rule, using the diff).
   - `conceded`: the author's counter or dispute is right. Concede whenever the author's evidence holds; being the
     judge does not make you right.
   - `insist`: the answer does not fix it. Give one sentence why, with evidence. A point can be insisted on once.
   - `ruling`: the author disputed or countered again after an `insist` (or this is a rulings round). Write the
     exact text the rule must contain, under "## Rulings" in your file, headed by the point's ID. The author must
     apply it as written.
   - `ruled`: a ruling the author applied correctly. This closes it and records that the raiser overruled the author.
   - `noted`: an advisory point, closed. Advisory points never block.
4. **New blocking points** are allowed only on text that changed since the last round (the diff). Anything else
   you notice is advisory.
5. **Never reopen a closed point, and never drop a point from the ledger.** The script treats either as a sign the
   negotiation is going in circles.

**Rulings round: {{RULING}}.** When this says `yes`, the negotiation stalled. For every blocking point that is not
closed, either concede it or write a ruling now: no point may stay `open` or `insist`.

**Limits.** At most {{HARD_ROUNDS}} rounds per negotiation, and an allowance for the whole run that only a
person's approval renews. A round that closes no blocking point, or reopens or drops one, is followed by a rulings
round. Points still unsettled after it are settled by the most conservative default (stage `draft`) or sent to a
person (stage `data`).
