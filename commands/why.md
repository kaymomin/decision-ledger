---
name: why
description: Ask why a decision was made, or what the ledger believed on a past date. Answers from real git history.
args: "<id | \"topic\" | --as-of YYYY-MM-DD>"
---

# /why

The time machine. Wraps `decision-keeper → query-why`. Every answer is grounded in real git
history of the ledger — never guessed.

## Usage
```
/why 0007                      # why did we decide 0007, and how has the reasoning changed?
/why "database"                # all decisions touching this topic, newest first
/why --as-of 2026-03-03        # what did we believe on this date, and what changed since?
```

## What it does
- **By id** — shows the decision, its original rationale, the full commit history of that record
  (so you see how thinking evolved), and whether it's still live or has been superseded.
- **By topic** — greps the ledger and returns matching decisions with one-line rationales + status.
- **`--as-of DATE`** — reconstructs which decisions existed and their status on that date via
  `git log --until`, then notes what has changed since.

## Under the hood
Runs `scripts/ledger.sh` (`why` / `search` / `as-of`), which is just `git log`, `git blame`, and
`git log --until` over `knowledge/decisions/`. You can run those directly too.
