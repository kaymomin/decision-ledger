#!/usr/bin/env bash
# test.sh — self-contained test suite for the Decision Ledger CLI + hook.
# Builds a throwaway ledger in a temp dir and exercises every command. No real HQ needed.
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
LEDGER="$HERE/ledger.sh"
HOOK="$HERE/../hooks/pre-commit"
SEED="$HERE/../knowledge/decisions"
export NO_COLOR=1

pass=0; fail=0
check() { # check <desc> <cmd...>  — passes if cmd exits 0
  local d="$1"; shift
  if "$@" >/dev/null 2>&1; then printf '  ✓ %s\n' "$d"; pass=$((pass+1)); else printf '  ✗ %s\n' "$d"; fail=$((fail+1)); fi; }
checkout() { # checkout <desc> <expected-substr> <cmd...>
  local d="$1" exp="$2"; shift 2; local out; out="$("$@" 2>&1)"
  if printf '%s' "$out" | grep -qF "$exp"; then printf '  ✓ %s\n' "$d"; pass=$((pass+1));
  else printf '  ✗ %s (missing: %s)\n' "$d" "$exp"; fail=$((fail+1)); fi; }
refute() { # refute <desc> <cmd...> — passes if cmd exits NON-zero
  local d="$1"; shift
  if "$@" >/dev/null 2>&1; then printf '  ✗ %s (expected failure)\n' "$d"; fail=$((fail+1)); else printf '  ✓ %s\n' "$d"; pass=$((pass+1)); fi; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
cp "$SEED"/*.md "$TMP"/
cd "$TMP"
git init -q; git config user.email t@t.co; git config user.name Tester
cp "$HOOK" .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
git add . && git commit -q -m "decision(0001): seed"

echo "CLI"
checkout "next-id is 0002" "0002" "$LEDGER" next-id
check    "new (non-interactive) succeeds" "$LEDGER" new "Use Postgres over DynamoDB" --why "relational; no ms-scale yet" --tags infra,database
checkout "list shows new record" "Postgres" "$LEDGER" list
checkout "list --status accepted works" "0002" "$LEDGER" list --status accepted
checkout "why by id shows rationale" "relational" "$LEDGER" why 0002
checkout "why by term matches" "0002" "$LEDGER" why database
check    "reindex rebuilds cleanly" "$LEDGER" reindex
checkout "INDEX contains new row" "0002" cat INDEX.md
check    "audit passes" "$LEDGER" audit

echo "supersede"
check    "supersede creates new + flips old" "$LEDGER" supersede 0002 "Move to DynamoDB" --why "p99 latency now binding"
checkout "old 0002 now superseded" "superseded" "$LEDGER" why 0002
checkout "new 0003 supersedes 0002" "supersedes 0002" "$LEDGER" why 0003
check    "audit still passes after supersede" "$LEDGER" audit

echo "time-travel"
# All test commits share one timestamp (now), so 'as-of today' should reconstruct the current
# records (0001 among them); a past date correctly shows none.
checkout "as-of (today) reconstructs records" "0001-" "$LEDGER" as-of "$(date +%F)"
checkout "as-of (past) shows none" "no decisions recorded yet" "$LEDGER" as-of "1990-01-01"

echo "append-only hook"
# tamper with an accepted record's Decision body and try to commit → must be blocked
cp "$SEED/0001-adopt-decision-ledger.md" 0001-adopt-decision-ledger.md
perl -0pi -e 's/## Decision\n(.*)/## Decision\nTOTALLY DIFFERENT DECISION/s' 0001-adopt-decision-ledger.md
git add 0001-adopt-decision-ledger.md
refute  "hook blocks rewriting an accepted decision" git commit -q -m "sneaky rewrite"
git checkout -- 0001-adopt-decision-ledger.md 2>/dev/null || git reset -q HEAD 0001-adopt-decision-ledger.md

echo
echo "----------------------------------------"
printf 'passed: %s   failed: %s\n' "$pass" "$fail"
[ "$fail" -eq 0 ] && { echo "ALL GREEN"; exit 0; } || { echo "FAILURES"; exit 1; }
