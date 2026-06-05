# Skill: record-decision

Capture a new decision as a permanent, git-committed ledger record.

## When to use
The user (or another worker) has made a choice worth remembering: an architecture call, a vendor
pick, a scope cut, a hiring call, a process change. Invoked by `/decision` or
`/run decision-keeper record-decision`.

## Inputs
- A one-line statement of what was decided (required).
- Optionally: context, options considered, rationale, deciders, confidence, tags, review date.
  If the user gives only the outcome, **ask one concise follow-up** for the rationale and the
  assumptions that would make us reconsider. The "why" is the whole point — do not skip it.

## Steps
1. Read `knowledge/decisions/` and find the highest existing record id. New id = that + 1, zero-padded to 4 digits.
2. Derive a short kebab-case slug from the title. Filename: `NNNN-slug.md`.
3. Copy `_template.md` and fill every section. Leave a section out only if it is genuinely N/A,
   and say so explicitly rather than padding.
4. Set frontmatter: `status: accepted` (or `proposed` if the user is only floating it),
   `date` = today, `deciders`, `confidence`, `tags`, optional `review_on`.
5. Append a row to `INDEX.md`.
6. Commit **inside the knowledge repo** (the symlink target), one commit for this record:
   ```bash
   cd "$(readlink -f knowledge/decisions)"
   git add NNNN-slug.md INDEX.md
   git commit -m "decision(NNNN): <title>"
   ```
7. Report back: the id, file path, and the one-line decision. Remind the user it can be revisited
   with `/why NNNN` and replaced with `/supersede NNNN`.

## Verification
- Frontmatter parses and `id` is unique and monotonic.
- A new commit exists whose message starts with `decision(NNNN)`.
- `INDEX.md` contains the new row.

## Guardrails
- Do not fabricate rationale. If the user won't provide it, record `confidence: low` and note
  "rationale not captured at decision time" rather than inventing one.
