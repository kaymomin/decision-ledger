# knowledge/decisions — the Decision Ledger knowledge base

This is a standalone git repo, symlinked into HQ at `knowledge/decisions/` following the
[HQ knowledge-base symlink pattern](https://docs.getindigo.ai/hq/guide/6-knowledge-bases/).

Because it is its own repo, **its commit history _is_ the ledger** — independent of the rest of HQ.

## What goes here
- `_template.md` — the ADR-style record template.
- `NNNN-slug.md` — one file per decision, never deleted.
- `INDEX.md` — human-readable table of all decisions (maintained by the `decision-keeper` worker).

## The one rule
Records are **append-and-supersede**, never edit-to-rewrite. Fixing a typo is fine; changing what
was decided is not — you supersede it. This is what makes the history trustworthy.

## Wiring it into a worker
Any worker that should be able to read past decisions adds this to its `worker.yaml`:

```yaml
context:
  base:
    - knowledge/decisions/
```
