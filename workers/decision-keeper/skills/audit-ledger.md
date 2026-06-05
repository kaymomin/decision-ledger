# Skill: audit-ledger

Health-check the ledger and surface decisions that need attention. Good to run on a schedule.

## When to use
Invoked by `/run decision-keeper audit-ledger`, or on a schedule (e.g. weekly) via HQ.

## Checks
1. **Integrity**
   - Every record's frontmatter parses; `id` is unique and matches filename prefix.
   - Every `superseded` record has a valid `superseded_by`; every `supersedes` points at a real id.
   - No record's "Decision" body was edited after acceptance (compare against git history;
     flag substantive post-acceptance edits as `no-destructive-edit` violations).
2. **Staleness / review due**
   - List `accepted` records whose `review_on` is in the past → "due for review."
   - List `accepted` records older than 12 months with no review date → "consider a review date."
3. **Revisit triggers fired** (best-effort, advisory)
   - Surface the "Revisit triggers" of live decisions so the user can eyeball whether any have been met.
4. **Coverage gaps** (advisory)
   - Note long stretches with no recorded decisions, in case decisions are happening but not being logged.

## Output
Write a report to `workspace/reports/decision-ledger-audit-<date>.md`:
- Integrity: pass/fail with specifics.
- Due for review: table of id, title, review_on.
- Triggers to eyeball: id, title, trigger text.
Then print a 3-line summary to the user with the count in each bucket.

## Guardrails
- Read-only except for writing the report. This skill never edits records.
