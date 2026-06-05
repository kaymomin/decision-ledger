#!/usr/bin/env bash
# install.sh — one command to wire the Decision Ledger into an HQ.
# Idempotent: safe to re-run. Run from your HQ root:
#     ./decision-ledger/install.sh
# or from inside the package:  ./install.sh --hq /path/to/hq

set -euo pipefail
BOLD=$'\033[1m'; GRN=$'\033[32m'; YEL=$'\033[33m'; DIM=$'\033[2m'; RST=$'\033[0m'
ok() { printf '%s✓%s %s\n' "$GRN" "$RST" "$*"; }
info() { printf '%s•%s %s\n' "$DIM" "$RST" "$*"; }

# locate package dir (where this script lives) and HQ root (target)
PKG="$(cd "$(dirname "$0")" && pwd)"
HQ="$(pwd)"
[ "${1:-}" = "--hq" ] && { HQ="$2"; shift 2; }
VISIBILITY="private"   # or: --public
[ "${1:-}" = "--public" ] && VISIBILITY="public"

printf '%sInstalling Decision Ledger%s  →  HQ: %s\n' "$BOLD" "$RST" "$HQ"

# 1. worker, commands, script
mkdir -p "$HQ/workers" "$HQ/commands" "$HQ/scripts"
cp -r "$PKG/workers/decision-keeper" "$HQ/workers/"
cp "$PKG"/commands/*.md "$HQ/commands/"
cp "$PKG/scripts/ledger.sh" "$HQ/scripts/" && chmod +x "$HQ/scripts/ledger.sh"
ok "installed decision-keeper worker, /decision /why /supersede commands, and scripts/ledger.sh"

# 2. ledger as its own git repo (its history IS the ledger)
REPO="$HQ/repos/$VISIBILITY/knowledge-decisions"
if [ -d "$REPO/.git" ]; then
  info "ledger repo already exists at repos/$VISIBILITY/knowledge-decisions (leaving as-is)"
else
  mkdir -p "$REPO"
  cp -r "$PKG"/knowledge/decisions/* "$REPO"/
  (
    cd "$REPO" && git init -q
    # Ensure a commit identity exists so install never fails on a fresh machine.
    git config user.email >/dev/null 2>&1 || git config user.email "ledger@$(hostname 2>/dev/null || echo local)"
    git config user.name  >/dev/null 2>&1 || git config user.name  "Decision Ledger"
    git add . && git commit -q -m "init decision ledger"
  )
  ok "created ledger git repo at repos/$VISIBILITY/knowledge-decisions"
fi

# 3. install the append-only pre-commit hook
cp "$PKG/hooks/pre-commit" "$REPO/.git/hooks/pre-commit" && chmod +x "$REPO/.git/hooks/pre-commit"
ok "installed append-only pre-commit hook"

# 4. symlink into HQ knowledge/
mkdir -p "$HQ/knowledge"
if [ -L "$HQ/knowledge/decisions" ] || [ -e "$HQ/knowledge/decisions" ]; then
  info "knowledge/decisions already wired"
else
  ln -s "../repos/$VISIBILITY/knowledge-decisions" "$HQ/knowledge/decisions"
  ok "symlinked knowledge/decisions → repos/$VISIBILITY/knowledge-decisions"
fi

# 5. register for sync
if [ -f "$HQ/modules/modules.yaml" ] && ! grep -q "knowledge/decisions" "$HQ/modules/modules.yaml"; then
  echo "  - knowledge/decisions" >> "$HQ/modules/modules.yaml"
  ok "registered knowledge/decisions for cloud sync"
fi

cat <<EOF

${BOLD}Done.${RST} Try it:
  ${DIM}\$${RST} ./scripts/ledger.sh new "Use Postgres over DynamoDB" --why "relational patterns; no ms-scale need yet" --tags infra,database
  ${DIM}\$${RST} ./scripts/ledger.sh why 0002
  ${DIM}\$${RST} ./scripts/ledger.sh list

In Claude Code, also run ${BOLD}/search-reindex${RST} to index the ledger.
${YEL}Tip:${RST} re-run with ${BOLD}--public${RST} to share the ledger across HQs (consortium brain).
EOF
