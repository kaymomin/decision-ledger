---
id: "0001"
title: "Adopt the Decision Ledger as our system of record for decisions"
status: accepted
date: "2026-06-05"
deciders: [krinza]
confidence: high
supersedes: null
superseded_by: null
review_on: "2026-12-05"
tags: [meta, process, knowledge]
---

## Context
Our AI workers and team make dozens of consequential choices a month — what to build,
what to drop, which vendor, which architecture. The *reasoning* behind those choices
evaporates almost immediately. Chat sessions reset to zero, and three months later nobody
remembers why we picked Postgres over Dynamo, or why we killed the mobile app. We wanted a
durable, queryable record of not just *what* we decided but *why* — one that lives in git so
every change has an author, a timestamp, and a diff.

## Options considered
- A Notion database of decisions — searchable, but no real diff history and easy to silently edit.
- Comments in code / PR descriptions — decisions get buried and are unstructured.
- A git-backed markdown ledger (ADR-style), one file per decision, with a worker + `/why`
  command that walks history — durable, diffable, portable, and fits HQ's "files, not SaaS" model.

## Decision
Adopt a git-backed markdown Decision Ledger as the single source of truth for decisions,
recorded via the `decision-keeper` worker and the `/decision`, `/why`, and `/supersede` commands.

## Rationale (why)
HQ already treats knowledge bases as independent git repos. That means every decision record
inherits authorship, timestamps, and a full diff history for free — `git blame` becomes
"who decided this and when," and `git log` becomes a time machine. No other approach gives us
an immutable, inspectable reasoning trail without building infrastructure. The key assumption:
decisions are worth the ~3 minutes it takes to write a short record. If that friction proves too
high and adoption drops, this should be revisited.

## Consequences
- Every significant decision now has a home and a number.
- Superseding (not deleting) is enforced, so the history of how our thinking evolved stays intact.
- We can answer "what did we believe on date X?" and "why did we choose Y?" deterministically.
- Requires the discipline of actually recording decisions — the worker lowers but doesn't remove that cost.

## Revisit triggers
- If fewer than half of major decisions are being logged after 6 months.
- If the ledger grows past ~500 records and navigation/search becomes painful.
