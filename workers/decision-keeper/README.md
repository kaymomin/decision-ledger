# decision-keeper worker

An `OpsWorker` that maintains the git-backed **Decision Ledger** — the system of record for *why*
your team and your AI workers decided things.

## Skills
| Skill | What it does | Typical trigger |
|-------|--------------|-----------------|
| `record-decision`    | Capture a new decision as a permanent, committed record | `/decision "..."` |
| `supersede-decision` | Replace a decision while preserving the old reasoning   | `/supersede 0007 "..."` |
| `query-why`          | Answer "why did we decide X?" / "what did we believe on date Y?" from git history | `/why 0007`, `/why --as-of 2026-03-03` |
| `audit-ledger`       | Health-check + surface reviews due and triggers to eyeball | `/run decision-keeper audit-ledger` |

## Run it
```bash
/run decision-keeper record-decision
/run decision-keeper query-why
```
Or use the slash commands in `commands/`, which wrap these skills with friendlier ergonomics.

## Why git
Because the ledger is its own git repo (HQ knowledge-base pattern), the worker gets authorship,
timestamps, and diffs for free. `git blame` = "who decided this and when." `git log --until` = a
time machine. The worker's cardinal rule is **append-and-supersede, never rewrite**, which is what
makes that history trustworthy.

## Knowledge context
The worker loads `knowledge/decisions/` so past decisions inform new ones — it will warn you if a
new decision contradicts a live one.
