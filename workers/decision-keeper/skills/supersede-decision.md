# Skill: supersede-decision

Replace an existing decision with a new one **without destroying the old reasoning**. This is how
the ledger stays honest: you can always see how thinking evolved.

## When to use
A past decision no longer holds and a new choice replaces it. Invoked by `/supersede <old-id>` or
`/run decision-keeper supersede-decision`.

## Inputs
- `old-id` of the decision being replaced (required).
- The new decision statement + rationale for the change (required — capture *why we changed our mind*).

## Steps
1. Read the old record `NNNN-*.md`. Confirm it exists and is currently `accepted`/`proposed`.
2. Create the new record via the same id-assignment logic as record-decision → `MMMM-slug.md`.
   - In the new record frontmatter, set `supersedes: "NNNN"`.
   - In the new record's "Context", briefly summarize what the old decision was and **what changed**
     to force a new one. This is the most valuable part — the delta in reasoning.
3. Edit the OLD record's frontmatter ONLY:
   - `status: superseded`
   - `superseded_by: "MMMM"`
   Do not alter the old record's body. The original reasoning must remain readable as it was.
4. Update both rows in `INDEX.md`.
5. Commit as a single supersede in the knowledge repo:
   ```bash
   cd "$(readlink -f knowledge/decisions)"
   git add NNNN-*.md MMMM-*.md INDEX.md
   git commit -m "supersede(NNNN→MMMM): <new title>"
   ```
6. Report the chain: `NNNN (superseded) → MMMM (accepted)`.

## Verification
- Old record: `status: superseded`, `superseded_by` set, body unchanged (diff touches frontmatter only).
- New record: `supersedes` set, full rationale present.
- One commit with message `supersede(NNNN→MMMM)`.

## Guardrails
- Never delete the old file. Never edit the old "Decision"/"Rationale" body.
- If the old id is already superseded, follow the chain to the latest live record and supersede that instead.
