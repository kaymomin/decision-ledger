#!/usr/bin/env bash
# ledger.sh — the Decision Ledger CLI. Pure git underneath; fully inspectable.
#
# WRITE
#   ledger.sh new "<title>" [--why .] [--context .] [--status accepted|proposed]
#                           [--tags a,b] [--deciders x,y] [--confidence low|medium|high]
#                           [--review YYYY-MM-DD] [--no-commit]
#   ledger.sh supersede <id> "<new title>" [--why .] [--context .] [same flags as new]
#
# READ
#   ledger.sh list [--status S] [--tag T] [--json]   List decisions (alias: ls)
#   ledger.sh why <id|term> [--as-of YYYY-MM-DD]     Reasoning + history / time-travel
#   ledger.sh as-of <YYYY-MM-DD>                      Ledger state on a past date
#   ledger.sh timeline                               Every ledger commit, newest first
#   ledger.sh blame <id>                             Line-by-line authorship
#   ledger.sh open <id>                              Print path (and $EDITOR it if interactive)
#
# MAINTAIN
#   ledger.sh reindex                                Rebuild INDEX.md from records
#   ledger.sh audit                                  Integrity scan
#   ledger.sh next-id                                Next zero-padded id
#   ledger.sh help                                   This help
#
# Env: NO_COLOR=1 disables color. EDITOR controls `open`/`new --edit`.

set -euo pipefail

# ---- pretty -----------------------------------------------------------------
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  BOLD=$'\033[1m'; DIM=$'\033[2m'; RED=$'\033[31m'; GRN=$'\033[32m'
  YEL=$'\033[33m'; BLU=$'\033[34m'; CYA=$'\033[36m'; RST=$'\033[0m'
else BOLD=""; DIM=""; RED=""; GRN=""; YEL=""; BLU=""; CYA=""; RST=""; fi
say()  { printf '%s\n' "$*"; }
ok()   { printf '%s✓%s %s\n' "$GRN" "$RST" "$*"; }
err()  { printf '%s✗ %s%s\n' "$RED" "$*" "$RST" >&2; }
die()  { err "$*"; exit 1; }
hdr()  { printf '%s%s%s\n' "$BOLD" "$*" "$RST"; }

status_color() { case "$1" in
  accepted) printf '%s' "$GRN";; proposed) printf '%s' "$YEL";;
  superseded) printf '%s' "$DIM";; rejected|deprecated) printf '%s' "$RED";;
  *) printf '%s' "$RST";; esac; }

# ---- locate the ledger ------------------------------------------------------
resolve_dir() {
  if [ -d "knowledge/decisions" ]; then cd "$(cd knowledge/decisions && pwd -P)"
  elif [ -f "_template.md" ] || ls [0-9][0-9][0-9][0-9]-*.md >/dev/null 2>&1; then :
  else die "can't find knowledge/decisions/ (run from HQ root or inside the ledger repo)"; fi
}
require_git() { git rev-parse --is-inside-work-tree >/dev/null 2>&1 \
  || die "ledger is not a git repo yet — run: git init && git add . && git commit -m 'init ledger'"; }

# ---- helpers ----------------------------------------------------------------
file_for_id() { local f; f=$(ls "$1"-*.md 2>/dev/null | head -n1 || true); [ -n "$f" ] || die "no record with id $1"; printf '%s\n' "$f"; }
fm() { awk -v k="$2" '/^---[[:space:]]*$/{n++;next} n==1{l=$0; if(l ~ "^"k":"){sub("^"k":[[:space:]]*","",l); gsub(/^"|"$/,"",l); print l; exit}}' "$1"; }
slugify() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+|-+$//g' | cut -c1-50; }
next_id() { local m=0 n; for f in $(ls [0-9][0-9][0-9][0-9]-*.md 2>/dev/null); do n=$((10#${f%%-*})); [ "$n" -gt "$m" ] && m=$n; done; printf '%04d' $((m+1)); }
today() { date +%Y-%m-%d; }
# section <file> <heading>  -> body lines under "## heading" up to next "## "
section() { awk -v h="$2" 'BEGIN{f=0} /^## /{ if(f)exit; if($0 ~ "^## "h){f=1; next} } f{print}' "$1"; }

# ---- INDEX rebuild (idempotent, between markers) ----------------------------
build_index() {
  local idx="INDEX.md"; [ -f "$idx" ] || return 0
  local rows="" f
  for f in $(ls [0-9][0-9][0-9][0-9]-*.md 2>/dev/null | sort); do
    rows+="| [$(fm "$f" id)](./$f) | $(fm "$f" title) | $(fm "$f" status) | $(fm "$f" date) | $(fm "$f" deciders) |"$'\n'
  done
  awk -v rows="$rows" '
    /<!-- BEGIN RECORDS -->/{print; print "| ID | Title | Status | Date | Deciders |"; print "|----|-------|--------|------|----------|"; printf "%s", rows; skip=1; next}
    /<!-- END RECORDS -->/{skip=0}
    !skip{print}
  ' "$idx" > "$idx.tmp" && mv "$idx.tmp" "$idx"
}

# ---- write a record from flags ----------------------------------------------
# args: id title status why context tags deciders confidence review supersedes
write_record() {
  local id="$1" title="$2" status="$3" why="$4" context="$5" tags="$6" deciders="$7" conf="$8" review="$9" supersedes="${10}"
  local slug; slug=$(slugify "$title"); local file="${id}-${slug}.md"
  : "${why:=}"; : "${context:=}"
  [ -z "$why" ] && why="_rationale not captured at decision time_"
  [ -z "$context" ] && context="_not recorded_"
  {
    echo "---"
    echo "id: \"$id\""
    echo "title: \"$title\""
    echo "status: $status"
    echo "date: \"$(today)\""
    echo "deciders: [${deciders}]"
    echo "confidence: ${conf:-medium}"
    echo "supersedes: ${supersedes:-null}"
    echo "superseded_by: null"
    echo "review_on: ${review:-null}"
    echo "tags: [${tags}]"
    echo "---"
    echo
    echo "## Context"
    echo "$context"
    echo
    echo "## Decision"
    echo "$title"
    echo
    echo "## Rationale (why)"
    echo "$why"
    echo
    echo "## Consequences"
    echo "_to be filled_"
    echo
    echo "## Revisit triggers"
    echo "_to be filled_"
  } > "$file"
  printf '%s' "$file"
}

# ---- arg parsing for new/supersede ------------------------------------------
P_WHY=""; P_CTX=""; P_STATUS="accepted"; P_TAGS=""; P_DECIDERS=""; P_CONF="medium"; P_REVIEW=""; P_COMMIT=1; P_EDIT=0
parse_flags() {
  while [ $# -gt 0 ]; do case "$1" in
    --why) P_WHY="$2"; shift 2;; --context) P_CTX="$2"; shift 2;;
    --status) P_STATUS="$2"; shift 2;; --tags) P_TAGS="$2"; shift 2;;
    --deciders) P_DECIDERS="$2"; shift 2;; --confidence) P_CONF="$2"; shift 2;;
    --review) P_REVIEW="$2"; shift 2;; --no-commit) P_COMMIT=0; shift;;
    --edit) P_EDIT=1; shift;;
    *) die "unknown flag: $1";; esac; done
}

cmd_new() {
  local title="${1:-}"; [ -n "$title" ] || die "usage: ledger.sh new \"<title>\" [--why .] [--tags .] ..."
  shift; parse_flags "$@"
  local id; id=$(next_id)
  local file; file=$(write_record "$id" "$title" "$P_STATUS" "$P_WHY" "$P_CTX" "$P_TAGS" "$P_DECIDERS" "$P_CONF" "$P_REVIEW" "null")
  build_index
  [ "$P_EDIT" -eq 1 ] && [ -t 0 ] && "${EDITOR:-vi}" "$file"
  if [ "$P_COMMIT" -eq 1 ]; then
    git add "$file" INDEX.md && git commit -q -m "decision(${id}): ${title}"
    ok "recorded ${BOLD}${id}${RST} — ${title}  ${DIM}(committed)${RST}"
  else ok "recorded ${id} — ${title} ${DIM}(staged, not committed)${RST}"; fi
  [ -z "$P_WHY" ] && say "${YEL}heads up:${RST} no --why given. Edit ${file} to capture the reasoning."
  say "${DIM}next: ledger.sh why ${id}${RST}"
}

cmd_supersede() {
  local old="${1:-}" title="${2:-}"; { [ -n "$old" ] && [ -n "$title" ]; } || die "usage: ledger.sh supersede <id> \"<new title>\" [--why .] ..."
  shift 2; parse_flags "$@"
  local oldf; oldf=$(file_for_id "$old")
  local oldstatus; oldstatus=$(fm "$oldf" status)
  if [ "$oldstatus" = "superseded" ]; then
    local chain; chain=$(fm "$oldf" superseded_by); [ -n "$chain" ] && [ "$chain" != "null" ] \
      && { say "${YEL}$old is already superseded by $chain — superseding the live one instead.${RST}"; old="$chain"; oldf=$(file_for_id "$old"); }
  fi
  local id; id=$(next_id)
  [ -z "$P_CTX" ] && P_CTX="Supersedes ${old} ($(fm "$oldf" title)). What changed: ${P_WHY:-<describe what forced a new decision>}"
  local newf; newf=$(write_record "$id" "$title" "accepted" "$P_WHY" "$P_CTX" "$P_TAGS" "$P_DECIDERS" "$P_CONF" "$P_REVIEW" "\"$old\"")
  # flip old record's frontmatter only
  sed -i.bak -E "s/^status: .*/status: superseded/; s/^superseded_by: .*/superseded_by: \"$id\"/" "$oldf" && rm -f "$oldf.bak"
  build_index
  if [ "$P_COMMIT" -eq 1 ]; then
    git add "$oldf" "$newf" INDEX.md && git commit -q -m "supersede(${old}→${id}): ${title}"
    ok "superseded ${DIM}${old}${RST} → ${BOLD}${id}${RST} — ${title}  ${DIM}(committed)${RST}"
  else ok "superseded ${old} → ${id} ${DIM}(staged)${RST}"; fi
}

# ---- read commands ----------------------------------------------------------
cmd_list() {
  local fstatus="" ftag="" json=0
  while [ $# -gt 0 ]; do case "$1" in
    --status) fstatus="$2"; shift 2;; --tag) ftag="$2"; shift 2;; --json) json=1; shift;;
    *) die "unknown flag: $1";; esac; done
  local f count=0
  [ "$json" -eq 1 ] && printf '['
  for f in $(ls [0-9][0-9][0-9][0-9]-*.md 2>/dev/null | sort); do
    local s; s=$(fm "$f" status); local t; t=$(fm "$f" tags)
    [ -n "$fstatus" ] && [ "$s" != "$fstatus" ] && continue
    [ -n "$ftag" ] && ! printf '%s' "$t" | grep -qiw "$ftag" && continue
    if [ "$json" -eq 1 ]; then
      [ "$count" -gt 0 ] && printf ','
      printf '{"id":"%s","title":"%s","status":"%s","date":"%s"}' "$(fm "$f" id)" "$(fm "$f" title)" "$s" "$(fm "$f" date)"
    else
      printf '%s%s%s  %s%-10s%s  %s\n' "$BOLD" "$(fm "$f" id)" "$RST" "$(status_color "$s")" "$s" "$RST" "$(fm "$f" title)"
    fi
    count=$((count+1))
  done
  [ "$json" -eq 1 ] && { printf ']\n'; return 0; }
  [ "$count" -eq 0 ] && say "${DIM}(no decisions match — try: ledger.sh list, or ledger.sh new \"...\")${RST}"
  return 0
}

cmd_why() {
  local arg="${1:?usage: ledger.sh why <id|term> [--as-of DATE]}"
  if [ "${2:-}" = "--as-of" ]; then cmd_as_of "$3"; return; fi
  if printf '%s' "$arg" | grep -qE '^[0-9]{4}$'; then
    local f; f=$(file_for_id "$arg")
    hdr "DECISION ${arg}: $(fm "$f" title)"
    local s; s=$(fm "$f" status)
    printf '  status: %s%s%s   date: %s   confidence: %s\n' "$(status_color "$s")" "$s" "$RST" "$(fm "$f" date)" "$(fm "$f" confidence)"
    local sp sb; sp=$(fm "$f" supersedes); sb=$(fm "$f" superseded_by)
    [ "${sp:-null}" != "null" ] && [ -n "${sp:-}" ] && say "  ${DIM}supersedes ${sp}${RST}"
    [ "${sb:-null}" != "null" ] && [ -n "${sb:-}" ] && say "  ${YEL}superseded_by ${sb} — no longer live${RST}"
    echo; hdr "Rationale (why)"; section "$f" "Rationale"
    echo; hdr "Revisit triggers"; section "$f" "Revisit triggers"
    echo; hdr "How the reasoning changed (git history)"
    git log -p --follow --date=short --format="${CYA}### %h — %ad — %an${RST}%n%s%n" -- "$f"
  else
    hdr "Decisions matching: ${arg}"; local hit=0 f
    for f in $(ls [0-9][0-9][0-9][0-9]-*.md 2>/dev/null); do
      grep -iqE "$arg" "$f" && { hit=1; printf '%s%s%s  [%s]  %s\n' "$BOLD" "$(fm "$f" id)" "$RST" "$(fm "$f" status)" "$(fm "$f" title)"; }
    done
    [ "$hit" -eq 1 ] || say "${DIM}(no matches — nothing to fabricate)${RST}"
  fi
}

cmd_as_of() {
  local d="${1:?usage: ledger.sh as-of <YYYY-MM-DD>}"
  hdr "LEDGER STATE AS OF ${d}"; say "${DIM}(reconstructed from git)${RST}"
  local tree; tree=$(git log -1 --until="${d} 23:59:59" --format=%H 2>/dev/null || true)
  if [ -z "$tree" ]; then say "  (no decisions recorded yet on ${d})"; else
    git ls-tree -r --name-only "$tree" -- . 2>/dev/null | grep -E '^[0-9]{4}-.*\.md$' | while read -r f; do
      local title; title=$(git show "${tree}:${f}" 2>/dev/null | awk -F': ' '/^title:/{gsub(/^"|"$/,"",$2);print $2;exit}')
      printf '  %s — %s\n' "${f%.md}" "$title"; done
  fi
  echo; hdr "Changed since ${d}"
  local changes; changes=$(git log --since="${d} 23:59:59" --date=short --format='  %ad  %s  (%an)' -- . | sed '/^$/d' || true)
  [ -n "$changes" ] && say "$changes" || say "  ${DIM}(nothing changed since)${RST}"
}

cmd_timeline() { hdr "DECISION TIMELINE (newest first)"; git log --date=short --format="  %ad  ${CYA}%h${RST}  %s  ${DIM}(%an)${RST}" -- .; }
cmd_blame()    { git blame --date=short "$(file_for_id "${1:?usage: ledger.sh blame <id>}")"; }
cmd_open()     { local f; f=$(file_for_id "${1:?usage: ledger.sh open <id>}"); printf '%s\n' "$(pwd)/$f"; [ -t 0 ] && [ -n "${EDITOR:-}" ] && "$EDITOR" "$f" || true; }

cmd_audit() {
  hdr "LEDGER INTEGRITY AUDIT"; local p=0 f
  for f in $(ls [0-9][0-9][0-9][0-9]-*.md 2>/dev/null); do
    local fid yid; fid="${f%%-*}"; yid=$(fm "$f" id)
    [ "$fid" = "$yid" ] || { err "${f}: frontmatter id '$yid' != filename '$fid'"; p=1; }
    local sb sp; sb=$(fm "$f" superseded_by); sp=$(fm "$f" supersedes)
    [ "${sb:-null}" != "null" ] && [ -n "${sb:-}" ] && ! ls "${sb}"-*.md >/dev/null 2>&1 && { err "${f}: superseded_by '$sb' missing"; p=1; }
    [ "${sp:-null}" != "null" ] && [ -n "${sp:-}" ] && ! ls "${sp}"-*.md >/dev/null 2>&1 && { err "${f}: supersedes '$sp' missing"; p=1; }
  done
  [ "$p" -eq 0 ] && ok "all records valid, all supersede links resolve"
  return $p
}

cmd_help() { sed -n '2,40p' "$0" | sed 's/^# \{0,1\}//'; }

main() {
  local cmd="${1:-help}"; shift || true
  case "$cmd" in
    new|record)  resolve_dir; require_git; cmd_new "$@";;
    supersede)   resolve_dir; require_git; cmd_supersede "$@";;
    list|ls)     resolve_dir; cmd_list "$@";;
    why)         resolve_dir; require_git; cmd_why "$@";;
    as-of)       resolve_dir; require_git; cmd_as_of "$@";;
    timeline)    resolve_dir; require_git; cmd_timeline "$@";;
    blame)       resolve_dir; require_git; cmd_blame "$@";;
    open)        resolve_dir; cmd_open "$@";;
    reindex)     resolve_dir; build_index && ok "INDEX.md rebuilt";;
    audit)       resolve_dir; cmd_audit "$@";;
    next-id)     resolve_dir; next_id; echo;;
    help|-h|--help) cmd_help;;
    *) die "unknown command: $cmd  (try: ledger.sh help)";;
  esac
}
main "$@"
