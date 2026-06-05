# Decision Ledger — INDEX

> The system of record for **why** we decided things. One markdown file per decision.
> Git history is the ledger: every change has an author, a timestamp, and a diff.

## How to read this

- Each record is `NNNN-slug.md` with YAML frontmatter (`id`, `status`, `date`, `deciders`, `confidence`, `supersedes`, `superseded_by`).
- **Nothing is ever deleted or rewritten.** A decision that no longer holds is marked `superseded`
  and pointed at its replacement. The history of how thinking evolved stays intact.
- Use the commands instead of editing by hand:
  - `/decision "<what you decided>"` — record a new decision
  - `/why <id | "topic">` — surface the reasoning + full git history of a decision
  - `/supersede <old-id> "<new decision>"` — replace a decision, preserving the chain

## Status legend
`proposed` → under consideration · `accepted` → in force · `superseded` → replaced (see `superseded_by`) · `deprecated` → no longer relevant · `rejected` → considered and declined

## Records

<!-- This table is auto-generated. Run `scripts/ledger.sh reindex` to rebuild it.
     Do not hand-edit between the markers. -->
<!-- BEGIN RECORDS -->
| ID | Title | Status | Date | Deciders |
|----|-------|--------|------|----------|
| [0001](./0001-adopt-decision-ledger.md) | Adopt the Decision Ledger as our system of record for decisions | accepted | 2026-06-05 | krinza |
<!-- END RECORDS -->

## Quick git recipes (or just use `scripts/ledger.sh`)

```bash
# Everything that changed in the ledger, newest first
git log --oneline -- knowledge/decisions/

# Who decided 0001 and when, with the reasoning diff
git log -p --follow -- knowledge/decisions/0001-adopt-decision-ledger.md

# What did the ledger look like on a past date?
git log --until="2026-03-03" --oneline -- knowledge/decisions/
```
