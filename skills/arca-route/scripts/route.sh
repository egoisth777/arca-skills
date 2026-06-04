#!/usr/bin/env bash
# arca-route — read-only discovery of knowledge land. "where am I?"
# POSIX shadow of route.ps1 (A11 parity). Windows pwsh is primary; this is a faithful port.
set -euo pipefail

. "$(dirname "$0")/_common.sh"

# --- parse flags ------------------------------------------------------------------
ROOT_ARG=""
TS_ARG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root)  ROOT_ARG="${2:-}"; shift 2 ;;
    --ts)    TS_ARG="${2:-}";   shift 2 ;;
    --root=*) ROOT_ARG="${1#*=}"; shift ;;
    --ts=*)   TS_ARG="${1#*=}";   shift ;;
    *) echo "BLOCKED unknown flag: $1" >&2; exit 2 ;;
  esac
done

# --- resolve roots (stop-rule: store/spaces root missing -> BLOCKED) --------------
# arca_roots already BLOCKs+exits non-zero if it cannot resolve; mirror route.ps1's
# explicit existence guard so the contract block still prints on a missing tree.
if ! IFS=$'\t' read -r STORE SPACES < <(arca_roots "$ROOT_ARG"); then
  echo "BLOCKED store/spaces root missing"
  arca_contract \
    'Run mode=single' \
    "Blocked items=store=? spaces=? (unresolved root)"
  exit 2
fi

if [ ! -d "$STORE" ] || [ ! -d "$SPACES" ]; then
  echo "BLOCKED store/spaces root missing"
  arca_contract \
    'Run mode=single' \
    "Blocked items=store=$STORE spaces=$SPACES"
  exit 2
fi

# --- spaces (ls = the index, AQ5/a) -----------------------------------------------
SP_DIR="$SPACES/sp"
space_names=""
if [ -d "$SP_DIR" ]; then
  # sort by name; strip the .sp.md suffix; comma-join
  space_names="$(
    find "$SP_DIR" -maxdepth 1 -type f -name '*.sp.md' 2>/dev/null \
      | sed 's#.*/##; s/\.sp\.md$//' \
      | LC_ALL=C sort \
      | paste -sd', ' - || true
  )"
fi

# --- recent writes (by mtime, newest first, top N) --------------------------------
recent() {  # arg1: base dir, arg2: count → abspaths, one per line
  local base="$1" n="$2"
  [ -d "$base" ] || return 0
  # newest-first by mtime; portable-ish: prefer find -printf, fall back to stat
  if find "$base" -maxdepth 0 -printf '' >/dev/null 2>&1; then
    find "$base" -type f -name '*.md' -printf '%T@\t%p\n' 2>/dev/null \
      | LC_ALL=C sort -rn \
      | head -n "$n" \
      | cut -f2-
  else
    # BSD/macOS find: no -printf; use stat -f
    find "$base" -type f -name '*.md' 2>/dev/null \
      | while IFS= read -r f; do printf '%s\t%s\n' "$(stat -f '%m' "$f" 2>/dev/null || echo 0)" "$f"; done \
      | LC_ALL=C sort -rn \
      | head -n "$n" \
      | cut -f2-
  fi
}

recent_wiki="$(recent "$STORE/k/wiki" 5 || true)"
recent_inter="$(recent "$STORE/i" 5 || true)"

# --- emit discovery report --------------------------------------------------------
echo "Spaces: [$space_names]"
echo "Recent concept writes:"
[ -n "$recent_wiki" ]  && printf '%s\n' "$recent_wiki"  | sed 's#^#  #'
echo "Recent inter writes:"
[ -n "$recent_inter" ] && printf '%s\n' "$recent_inter" | sed 's#^#  #'
echo ""
echo "Suggested next-action mode: new-concept | new-raw-inter | route-into-space | new-space"
echo ""

arca_contract \
  'Run mode=single' \
  "Spaces touched=$space_names" \
  'Files touched=— (read-only)' \
  'Lint result=not-run' \
  'Next safe action=pick a mode; invoke the matching arca-* skill'
