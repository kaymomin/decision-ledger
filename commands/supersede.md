---
name: supersede
description: Replace an existing decision with a new one, preserving the old reasoning and the chain between them.
args: "<old-id> \"<new decision>\""
---

# /supersede

Change your mind the honest way. Wraps `decision-keeper → supersede-decision`. The old record is
never deleted or rewritten — it's marked `superseded` and linked to its replacement.

## Usage
```
/supersede 0007 "Move primary datastore to DynamoDB — traffic now needs single-digit-ms reads at scale"
```

## What it does
1. Creates a new record `MMMM-slug.md` with `supersedes: "0007"`, capturing **what changed** to
   force the new decision (the delta in reasoning is the valuable part).
2. Edits only the frontmatter of `0007` → `status: superseded`, `superseded_by: "MMMM"`. The old
   body stays exactly as written.
3. Updates `INDEX.md` and commits as `supersede(0007→MMMM): <title>`.
4. Replies with the chain: `0007 (superseded) → MMMM (accepted)`.

## Why not just edit the old one?
Because then you lose the most useful thing the ledger has: the record of how your thinking changed.
`/why 0007` will still show the original reasoning *and* walk you forward to the current decision.
