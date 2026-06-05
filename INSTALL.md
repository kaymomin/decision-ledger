# Install

The Decision Ledger works two ways: on its own in any folder, or as an [Indigo HQ](https://www.getindigo.ai/)
package. All it needs is **git** and **bash**.

## Standalone (any project)

Copy `scripts/`, `hooks/`, and `knowledge/decisions/` into your project, then turn the ledger into a
git repo and add the append-only hook:

```bash
cd knowledge/decisions
git init -q && git add . && git commit -q -m "init decision ledger"
cp ../../hooks/pre-commit .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
cd ../..
chmod +x scripts/ledger.sh
```

Now use it from your project root:

```bash
./scripts/ledger.sh new "First decision" --why "because ..."
./scripts/ledger.sh list
```

## As an [Indigo HQ](https://www.getindigo.ai/) package

From your HQ root, run the installer — it does everything below for you and is safe to re-run:

```bash
./decision-ledger/install.sh          # add --public to share the ledger across HQs
```

Then in Claude Code, run `/search-reindex` so the ledger is searchable.

What the installer wires up:

- copies the `decision-keeper` worker, the `/decision` `/why` `/supersede` commands, and `scripts/ledger.sh`
- creates the ledger as its own git repo under `repos/private/knowledge-decisions`
- installs the append-only pre-commit hook
- symlinks it into `knowledge/decisions` (the HQ knowledge-base pattern)
- registers it for cloud sync

### Manual wiring (if you'd rather not run the script)

```bash
cp -r decision-ledger/workers/decision-keeper workers/
cp    decision-ledger/commands/*.md           commands/
mkdir -p scripts && cp decision-ledger/scripts/ledger.sh scripts/ && chmod +x scripts/ledger.sh

REPO="repos/private/knowledge-decisions"
mkdir -p "$REPO" && cp -r decision-ledger/knowledge/decisions/* "$REPO"/
( cd "$REPO" && git init -q && git add . && git commit -q -m "init decision ledger" )
cp decision-ledger/hooks/pre-commit "$REPO/.git/hooks/pre-commit" && chmod +x "$REPO/.git/hooks/pre-commit"
ln -s "../$REPO" knowledge/decisions
echo "  - knowledge/decisions" >> modules/modules.yaml
```

## Check it works

```bash
./scripts/ledger.sh timeline      # lists the seed commit
./scripts/ledger.sh why 0001      # decision + reasoning + history
make test                         # full self-check, prints ALL GREEN
```

## Notes

- Commit decisions inside the ledger repo (`repos/private/knowledge-decisions` in HQ), not the HQ
  root — HQ tracks the symlink, the ledger repo tracks the content and its history.
- Use `repos/public/` (or `install.sh --public`) to share one ledger across teams.
- For a weekly health check, have your scheduler run `./scripts/ledger.sh audit`.
