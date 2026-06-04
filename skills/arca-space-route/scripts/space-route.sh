#!/usr/bin/env bash
# arca-space-route (POSIX shadow of space-route.ps1) — add/remove a ref in a space
# + maintain the bidirectional space: backref on each target (A3). pwsh is primary (A11).
set -euo pipefail

. "$(dirname "$0")/_common.sh"

# --- parse flags ------------------------------------------------------------------
SPACE=""; OP=""; TARGET_CSV=""; SECTION="refs"; ROOT_ARG=""; TS_ARG=""; FORCE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --space)   SPACE="${2:-}"; shift 2 ;;
    --op)      OP="${2:-}"; shift 2 ;;
    --target)  TARGET_CSV="${2:-}"; shift 2 ;;
    --section) SECTION="${2:-}"; shift 2 ;;
    --root)    ROOT_ARG="${2:-}"; shift 2 ;;
    --ts)      TS_ARG="${2:-}"; shift 2 ;;
    --force)   FORCE=1; shift ;;
    *) echo "BLOCKED unknown flag '$1'" >&2; exit 2 ;;
  esac
done

if [ -z "$SPACE" ] || [ -z "$OP" ] || [ -z "$TARGET_CSV" ]; then
  echo "BLOCKED missing required flag: --space, --op (+|-), and --target are mandatory" >&2
  exit 2
fi
if [ "$OP" != "+" ] && [ "$OP" != "-" ]; then
  echo "BLOCKED --op must be '+' or '-' (got '$OP')" >&2
  exit 2
fi

IFS=$'\t' read -r STORE SPACES < <(arca_roots "$ROOT_ARG")
STAMP="$(arca_stamp "$TS_ARG")"

SPACE_FILE="$SPACES/sp/$SPACE.sp.md"
if [ ! -f "$SPACE_FILE" ]; then
  echo "BLOCKED space '$SPACE' not found at $SPACE_FILE"
  arca_contract 'Run mode=single' "Blocked items=$SPACE_FILE"
  exit 2
fi

# --- resolve a target by bare name across store/k/wiki + store/i, or a store-rel path
resolve_target() {  # arg1: target token → echoes abs path on hit, empty on miss
  local t="$1"
  t="${t//\\//}"
  case "$t" in
    /store/*|store/*)
      local rel="${t#/}"                      # store/...
      local p; p="$(dirname "$STORE")/$rel"
      if [ -f "$p" ]; then printf '%s' "$p"; return 0; fi
      ;;
  esac
  local stem; stem="${t##*/}"; stem="${stem%.md}"
  # first match under store whose path contains /k/wiki/ or /i/
  local hit
  hit="$(find "$STORE" -type f -name "$stem.md" 2>/dev/null \
         | grep -E '/(k/wiki|i)/' | head -n1 || true)"
  [ -n "$hit" ] && printf '%s' "$hit"
  return 0
}

# --- split CSV into args ----------------------------------------------------------
OLD_IFS="$IFS"; IFS=','; set -- $TARGET_CSV; IFS="$OLD_IFS"
TARGETS=("$@")

TOUCHED=("${SPACE_FILE//\\//}")
BACKREF_DIFFS=()
BLOCKED=()

# --- edit the GENERATED refs block of the space (add/remove one ref line) ----------
edit_space_ref() {  # arg1: ref line text (without trailing newline)
  local refline="$1"
  awk -v op="$OP" -v refline="$refline" '
    BEGIN { g0=0; inserted=0 }
    {
      line[NR]=$0
    }
    END {
      # locate generated block
      g_open=-1; g_close=-1
      for (i=1; i<=NR; i++) {
        if (line[i] ~ /<!--[ \t]*GENERATED: arca refs[ \t]*-->/ && g_open<0) g_open=i
        else if (line[i] ~ /<!--[ \t]*\/GENERATED[ \t]*-->/ && g_open>0 && g_close<0) g_close=i
      }
      # no block: synthesize one at the end
      if (g_open<0) {
        for (i=1; i<=NR; i++) print line[i]
        print ""
        print "<!-- GENERATED: arca refs -->"
        if (op=="+") print refline
        print "<!-- /GENERATED -->"
        exit
      }
      # check existence inside block
      exists=0
      for (i=g_open+1; i<g_close; i++) {
        t=line[i]; gsub(/^[ \t]+|[ \t]+$/,"",t)
        if (t==refline) exists=1
      }
      for (i=1; i<=NR; i++) {
        if (i==g_close) {
          if (op=="+" && !exists) print refline
          # for removal, skip matching lines below
        }
        if (op=="-" && i>g_open && i<g_close) {
          t=line[i]; gsub(/^[ \t]+|[ \t]+$/,"",t)
          if (t==refline) continue
        }
        print line[i]
      }
    }
  ' "$SPACE_FILE" > "$SPACE_FILE.tmp" && mv "$SPACE_FILE.tmp" "$SPACE_FILE"
}

for t in "${TARGETS[@]}"; do
  [ -z "$t" ] && continue
  tf="$(resolve_target "$t")"
  if [ -z "$tf" ]; then
    if [ "$OP" = "+" ]; then BLOCKED+=("target '$t' not found"); continue; fi
    # removal tolerates a missing target file (just clean the ref)
  fi
  stem="${t##*/}"; stem="${stem%.md}"

  # 1. maintain backref on target (A3)
  if [ -n "$tf" ]; then
    if [ "$OP" = "+" ]; then
      if arca_backref_add "$tf" "$SPACE" "$STAMP"; then added=true; else added=false; fi
      BACKREF_DIFFS+=("${stem}: space += $SPACE ($added)")
    else
      if arca_backref_remove "$tf" "$SPACE" "$STAMP"; then rm=true; else rm=false; fi
      BACKREF_DIFFS+=("${stem}: space -= $SPACE ($rm)")
    fi
    TOUCHED+=("${tf//\\//}")
  fi

  # 2. maintain ref line inside the space's GENERATED block
  if [ -n "$tf" ]; then
    link="$(arca_wikilink "$tf" "$STORE" "$SPACES" "$stem")"
  else
    link="[[$stem]]"
  fi
  edit_space_ref "- $link"
done

# bump space time-modified
arca_fm_set "$SPACE_FILE" time-modified "$STAMP" "$STAMP"

if [ "${#BLOCKED[@]}" -gt 0 ] && [ "$FORCE" -eq 0 ]; then
  blocked_join="$(printf '%s; ' "${BLOCKED[@]}")"; blocked_join="${blocked_join%; }"
  echo "BLOCKED $blocked_join"
  arca_contract 'Run mode=single' "Spaces touched=$SPACE" "Blocked items=$blocked_join"
  exit 2
fi

target_join="$(printf '%s, ' "${TARGETS[@]}")"; target_join="${target_join%, }"
echo "space '$SPACE' $OP refs: $target_join"
for d in "${BACKREF_DIFFS[@]}"; do echo "  backref $d"; done

# unique touched list
touched_join="$(printf '%s\n' "${TOUCHED[@]}" | awk '!seen[$0]++' | paste -sd', ' -)"

arca_contract \
  'Run mode=single' \
  "Spaces touched=$SPACE" \
  "Target=$target_join" \
  "Files touched=$touched_join" \
  'Skill chain=arca-space-route -> arca-regen -> arca-lint' \
  'Next safe action=arca-regen to normalize rollup; arca-lint to verify bidirectional (A3)'
