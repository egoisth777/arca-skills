#!/usr/bin/env bash
# arca-regen — POSIX shadow of regen.ps1 (A11 parity; Windows is primary).
# Rebuild the GENERATED space ref rollups from each target's space: backref.
# Only <!-- GENERATED: arca refs --> regions are rewritten (A8); byte-stable on
# stable input so it doubles as a drift detector (A10).
set -euo pipefail

. "$(dirname "$0")/_common.sh"

# --- arg parse (long flags, manual while-loop) -----------------------------------
ROOT_ARG=""
SCOPE="all"
TS_ARG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root)  ROOT_ARG="${2:-}"; shift 2 ;;
    --scope) SCOPE="${2:-}"; shift 2 ;;
    --ts)    TS_ARG="${2:-}"; shift 2 ;;
    --root=*)  ROOT_ARG="${1#*=}"; shift ;;
    --scope=*) SCOPE="${1#*=}"; shift ;;
    --ts=*)    TS_ARG="${1#*=}"; shift ;;
    *) echo "BLOCKED: unknown arg '$1' (expected --root|--scope|--ts)" >&2; exit 2 ;;
  esac
done

case "$SCOPE" in
  all|space|backref) ;;
  *) echo "BLOCKED: --scope must be one of all|space|backref (got '$SCOPE')" >&2; exit 2 ;;
esac

# --- roots + stamp ---------------------------------------------------------------
IFS=$'\t' read -r STORE SPACES < <(arca_roots "$ROOT_ARG")
STAMP="$(arca_stamp "$TS_ARG")"

SP_DIR="$SPACES/sp"
if [ ! -d "$SP_DIR" ]; then
  arca_contract "Run mode=single" "Regen result=no spaces dir"
  exit 0
fi

# --- index: space-name -> newline list of target abs paths (space: contains it) --
# Scan every *.md under store/ whose path has a k/wiki/ or i/ segment (A1: concepts
# and inters only — never raws, never scheduler/code). Backrefs are the source of
# truth; the rollup is derived (A3).
IDX_DIR="$(mktemp -d)"
trap 'rm -rf "$IDX_DIR"' EXIT

while IFS= read -r f; do
  [ -n "$f" ] || continue
  case "$f" in
    */k/wiki/*|*/i/*) ;;   # keep
    *) continue ;;
  esac
  while IFS= read -r sp; do
    [ -n "$sp" ] || continue
    # member-file key uses a flat name; collisions across slashes are not possible
    # because space names are kebab tokens. Append the abs path, one per line.
    printf '%s\n' "$f" >> "$IDX_DIR/$sp"
  done <<EOF
$(arca_space_get "$f")
EOF
done < <(find "$STORE" -type f -name '*.md' 2>/dev/null || true)

# --- rebuild each space rollup ---------------------------------------------------
REBUILT=0
GENERATED=""

while IFS= read -r sf; do
  [ -n "$sf" ] || continue
  base="$(basename "$sf")"
  name="${base%.sp.md}"

  # sorted, de-duplicated target list for this space
  targets=""
  if [ -f "$IDX_DIR/$name" ]; then
    targets="$(sort -u "$IDX_DIR/$name")"
  fi

  # deterministic ref block: "- [[/store/.../stem|stem]]"
  newregion=""
  if [ -n "$targets" ]; then
    while IFS= read -r t; do
      [ -n "$t" ] || continue
      stem="$(basename "$t")"; stem="${stem%.md}"
      link="$(arca_wikilink "$t" "$STORE" "$SPACES" "$stem")"
      newregion="${newregion}- ${link}"$'\n'
    done <<EOF
$targets
EOF
  fi
  # strip trailing newline so old/new compare cleanly
  newregion="${newregion%$'\n'}"

  # locate the GENERATED region; capture old content between markers
  oldregion="$(awk '
    /<!--[[:space:]]*GENERATED: arca refs[[:space:]]*-->/ { ing=1; next }
    /<!--[[:space:]]*\/GENERATED[[:space:]]*-->/          { if (ing) { ing=0 } ; next }
    ing { print }
  ' "$sf")"
  oldregion="${oldregion%$'\n'}"

  has_region="$(grep -c '<!--[[:space:]]*GENERATED: arca refs[[:space:]]*-->' "$sf" || true)"

  # change detection (A10): identical region => no write, no time-modified bump
  if [ "$has_region" != "0" ] && [ "$oldregion" = "$newregion" ]; then
    continue
  fi

  # splice: rewrite only inside the markers (A8). Append a region if none exists.
  tmp="$sf.tmp"
  if [ "$has_region" = "0" ]; then
    {
      cat "$sf"
      printf '\n<!-- GENERATED: arca refs -->\n'
      [ -n "$newregion" ] && printf '%s\n' "$newregion"
      printf '<!-- /GENERATED -->\n'
    } > "$tmp"
  else
    awk -v repl="$newregion" '
      /<!--[[:space:]]*GENERATED: arca refs[[:space:]]*-->/ {
        print; inreg=1
        if (repl != "") print repl
        next
      }
      /<!--[[:space:]]*\/GENERATED[[:space:]]*-->/ {
        if (inreg) { inreg=0; print; next }
      }
      inreg { next }   # drop old region lines
      { print }
    ' "$sf" > "$tmp"
  fi
  mv "$tmp" "$sf"

  # bump time-modified on the file that actually changed
  arca_fm_set "$sf" time-modified "$STAMP" "$STAMP"

  REBUILT=$((REBUILT + 1))
  spath="/spaces${sf#"$SPACES"}"
  if [ -z "$GENERATED" ]; then GENERATED="$spath"; else GENERATED="$GENERATED, $spath"; fi
done < <(find "$SP_DIR" -maxdepth 1 -type f -name '*.sp.md' 2>/dev/null | sort)

# --- report + contract -----------------------------------------------------------
echo "regen: $REBUILT space rollup(s) rebuilt"

if [ "$REBUILT" -eq 0 ]; then
  RESULT="hash-stable (no drift)"
else
  RESULT="$REBUILT regions rebuilt"
fi

arca_contract \
  "Run mode=single" \
  "Files generated=$GENERATED" \
  "Regen result=$RESULT" \
  "Next safe action=arca-lint to verify"
