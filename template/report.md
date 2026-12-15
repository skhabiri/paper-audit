# Audit report: <paper title>

**Paper:** <authors>, <venue/date>, arXiv <id> · **Code:** <URL at commit, or "none found"> · **Audited:** <date>
**Deepest level reached:** <L0 read | L1 code audit | L2 reproduce | L3 test>

> **About this report.** Written by an AI agent following this repository's instructions. Until a claim has an
> L3 test, its verdict is "not tested" and the concerns listed are warning signs to check, not findings that the
> paper is wrong. The agent can misread a paper or code: check the cited page or `file:line` before relying on
> any point, and contact the authors before citing a concern publicly.

## 1. Summary
| Claim | Verdict | Concerns | Level |
|---|---|---|---|
| C1: <one-line name> | <holds / does not hold / inconclusive / not tested>, <with L3's qualifiers: the code tested and the setting> | <flags, or "none found"> | <L0-L3> |

<Two or three sentences: what the paper claims, what the audit found, and how much to trust it.>

## 2. Claims
### C1: <one-line name>
- **Claim:** "<quoted>" (<page / table / figure>)
- **Compared against:** <baseline and set-up>
- **Concerns:** <each flag: confirmed / cleared / open, with evidence (file:line or page)>
- **Evidence:**
  | Setting | Paper | Measured | Source |
  |---|---|---|---|
- **Verdict:** <verdict, with L3's qualifiers>, <strength: strong / moderate / weak, and why>
- **Where it holds:** <settings where the claim does hold, or "not tested">

## 3. Paper vs code
<The L1 table of differences that matter, or "Not run.">

## 4. Reproduction
<The L2 anchor table, or "Not run.">

## 5. Not tested
<Claims or parts of claims left out, and why.>

## 6. How to rerun
- Audit: `./audit.sh <id> --level <level>`
- Test: <`bash papers/<id>/work/run.sh quick`, or "no L3 test">
- Environment: <uv lock in papers/<id>/work/, hardware used, or "none">

## 7. Provenance
- Paper: <arXiv version / file and fetch date>
- Code: <URL and commit>
- Logs: `papers/<id>/logs/`
