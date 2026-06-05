# Skill: query-why

Answer "**why did we decide this?**" and "**what did we believe on date X?**" using the real git
history of the ledger — never from memory or guesswork.

## When to use
Invoked by `/why <id | "topic" | --as-of DATE>` or `/run decision-keeper query-why`.

## Modes

### 1. Why a specific decision (`/why 0007`)
1. Locate `0007-*.md`.
2. Run `scripts/ledger.sh why 0007`, which returns:
   - current record (decision + rationale + revisit triggers),
   - full commit history of that file (`git log -p --follow`) so every change in reasoning is visible,
   - the supersede chain if any (`supersedes` / `superseded_by`).
3. Summarize for the user: the decision, the original rationale, how/if it changed over time, and
   whether it is still live. Link the file and the relevant commits.

### 2. Why on a topic (`/why "database"` or `/why "pricing"`)
1. `scripts/ledger.sh search "<topic>"` (greps frontmatter `tags` + titles + bodies).
2. Return the matching decisions ranked by recency, each with its one-line rationale and status.
   Offer to drill into any with `/why <id>`.

### 3. Time-travel (`/why --as-of 2026-03-03`)
1. `scripts/ledger.sh as-of 2026-03-03` lists which decisions existed and their status **as of that date**,
   reconstructed from git (`git log --until`), plus any decisions made after that have since changed them.
2. Present it as "Here's what we believed on 2026-03-03, and here's what changed since."

## Output
Prose answer first (what + why + still-true?), then a compact evidence list: file path, key commits
(hash + message + date + author), and the supersede chain. Always ground claims in real git output.

## Guardrails
- If the script returns nothing, say so plainly — do not fabricate a rationale.
- Quote the recorded rationale; clearly label any interpretation you add as your own.
