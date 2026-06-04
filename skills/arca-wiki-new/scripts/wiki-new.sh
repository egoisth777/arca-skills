#!/usr/bin/env bash
# arca-wiki-new — scaffold store/k/wiki/<type>/<name>.md (wiki-<type>, concept owns bare name A2).
# POSIX shadow of wiki-new.ps1 (A11: pwsh primary, this is the shadow at verb parity).
set -euo pipefail

. "$(dirname "$0")/_common.sh"

# --- arg parse (long flags, manual while-loop) ------------------------------------
NAME=""; TYPE=""; TITLE=""; SPACE=""; ROOT_ARG=""; TS=""; FORCE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --name)   NAME="${2:-}"; shift 2 ;;
    --type)   TYPE="${2:-}"; shift 2 ;;
    --title)  TITLE="${2:-}"; shift 2 ;;
    --space)  SPACE="${2:-}"; shift 2 ;;
    --root)   ROOT_ARG="${2:-}"; shift 2 ;;
    --ts)     TS="${2:-}"; shift 2 ;;
    --force)  FORCE=1; shift ;;
    *) echo "BLOCKED unknown flag: $1" >&2
       arca_contract 'Run mode=single' "Blocked items=unknown flag $1"; exit 2 ;;
  esac
done

# --- validate -Type against the 7 valid wiki types (BLOCKED on bad type) ----------
case "$TYPE" in
  what|how|synth|why|comp|prob|instance) ;;
  *) echo "BLOCKED invalid -Type '$TYPE' (want: what|how|synth|why|comp|prob|instance)"
     arca_contract 'Run mode=single' "Blocked items=bad type '$TYPE'"; exit 2 ;;
esac
if [ -z "$NAME" ]; then
  echo "BLOCKED -Name is required"
  arca_contract 'Run mode=single' 'Blocked items=missing -Name'; exit 2
fi

# --- resolve roots + stamps -------------------------------------------------------
IFS=$'\t' read -r STORE SPACES < <(arca_roots "$ROOT_ARG")
STAMP="$(arca_stamp "$TS")"
ID="$(arca_id "$TS")"
[ -n "$TITLE" ] || TITLE="TODO: define $NAME"

DIR="$STORE/k/wiki/$TYPE"
DEST="$DIR/$NAME.md"

# --- A5: target dir must exist (else layout drift) --------------------------------
if [ ! -d "$DIR" ]; then
  echo "BLOCKED target dir absent: $DIR (layout drift, A5)"
  arca_contract 'Run mode=single' "Blocked items=$DIR"; exit 2
fi
if [ -e "$DEST" ] && [ "$FORCE" -ne 1 ]; then
  echo "BLOCKED wiki '$NAME' already exists at $DEST (use --force)"
  arca_contract 'Run mode=single' "Blocked items=$DEST"; exit 2
fi

# --- A2: bare name must not be claimed by a space alias ---------------------------
SPDIR="$SPACES/sp"
if [ -d "$SPDIR" ]; then
  for f in "$SPDIR"/*.sp.md; do
    [ -e "$f" ] || continue
    # collect aliases: inline [a, b] form or YAML block list under aliases:
    al_inline="$(arca_fm_get "$f" aliases)"
    aliases=""
    if [ -n "$al_inline" ]; then
      case "$al_inline" in
        \[*\]) aliases="$(printf '%s' "${al_inline#[}" | sed 's/]$//' | tr ',' '\n' | sed 's/^ *//; s/ *$//; s/^"//; s/"$//')" ;;
        *)     aliases="$al_inline" ;;
      esac
    fi
    # block-list form: lines after 'aliases:' beginning with '- ' until next key/---/eof
    block="$(awk '
      NR==1 && $0=="---"{infm=1; next}
      infm && $0=="---"{exit}
      infm && $0 ~ /^aliases:[[:space:]]*$/ {inal=1; next}
      inal && $0 ~ /^[[:space:]]*-[[:space:]]/ { sub(/^[[:space:]]*-[[:space:]]*/,""); gsub(/^"|"$/,""); print; next }
      inal && $0 ~ /^[A-Za-z0-9_-]+:/ {inal=0}
    ' "$f")"
    if [ -n "$block" ]; then aliases="$(printf '%s\n%s' "$aliases" "$block")"; fi
    if printf '%s\n' "$aliases" | grep -qx "$NAME"; then
      echo "BLOCKED A2 identity: space $(basename "$f") aliases bare '$NAME'"
      arca_contract 'Run mode=single' "Blocked items=A2 collision '$NAME'"; exit 2
    fi
  done
fi

# --- write the wiki from its per-type template ------------------------------------
# templates live at <skill>/templates (sibling of scripts/), mirroring Get-ArcaTemplateDir.
TPLDIR="$(dirname "$(dirname "$0")")/templates"
CONTENT="$(arca_expand "$TPLDIR/$TYPE.md.tpl" "ID=$ID" "NAME=$NAME" "STAMP=$STAMP" "SPACE=$SPACE" "TITLE=$TITLE")"
printf '%s' "$CONTENT" > "$DEST"
TOUCHED="$DEST"

# --- route into space (bidirectional backref both ways) if --space given ----------
ROUTE_SCRIPT="$(dirname "$(dirname "$(dirname "$0")")")/arca-space-route/scripts/space-route.sh"
CHAIN="arca-wiki-new"
if [ -n "$SPACE" ] && [ -f "$ROUTE_SCRIPT" ]; then
  ROUTE_ARGS=(--space "$SPACE" --op '+' --target "$NAME")
  [ -n "$ROOT_ARG" ] && ROUTE_ARGS+=(--root "$ROOT_ARG")
  [ -n "$TS" ] && ROUTE_ARGS+=(--ts "$TS")
  bash "$ROUTE_SCRIPT" "${ROUTE_ARGS[@]}" >/dev/null 2>&1 || true
  CHAIN="arca-wiki-new -> arca-space-route"
fi

echo "created: $DEST  (fileClass wiki-$TYPE, alias '$NAME')"
arca_contract \
  'Run mode=single' \
  "Target=$NAME" \
  "Spaces touched=${SPACE:-—}" \
  "Files touched=$TOUCHED" \
  "Skill chain=$CHAIN" \
  'Next safe action=author # def/# flow body; arca-lint'
