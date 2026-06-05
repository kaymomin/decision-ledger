---
name: decision
description: Record a new decision in the git-backed Decision Ledger (captures the WHY, not just the what).
args: "\"<what you decided>\""
---

# /decision

Record a decision so the reasoning behind it survives. Wraps `decision-keeper → record-decision`.

## Usage
```
/decision "Use Postgres for the primary datastore instead of DynamoDB"
```

## What it does
1. Hands the statement to the `decision-keeper` worker.
2. The worker asks (at most one concise prompt) for the **rationale** and the **assumptions that
   would make us reconsider**, if you didn't include them.
3. Writes `knowledge/decisions/NNNN-slug.md` from the ADR template, updates `INDEX.md`, and commits
   it in the ledger repo as `decision(NNNN): <title>`.
4. Replies with the new id and reminds you it can be revisited with `/why NNNN`.

## Tips
- Include the why inline to skip the follow-up:
  `/decision "Postgres over Dynamo — relational access patterns, team already knows it, no need for single-digit-ms scale yet"`
- Floating an idea, not committing? Say so and it's recorded as `status: proposed`.
