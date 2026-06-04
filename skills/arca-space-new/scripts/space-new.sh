#!/usr/bin/env bash
# arca-space-new (POSIX shadow of space-new.ps1) — scaffold spaces/sp/<name>.sp.md
# as a container-idx, refs-only manifest. Aliases <name>-sp + <name>.sp ONLY,
# never bare <name> (A2). Sets space: [<name>]. Optionally seeds -Refs via
# arca-space-route. Calls arca-lint on success. pwsh is primary (A11); this is a
# faithful best-effort port. DO NOT diverge from space-new.ps1 behavior.
set -euo pipefail

. "$(dirname "$0")/_common.sh"

# --- arg parse (long flags mirror the .ps1 param block) ---------------------------
NAME=""; DESCRIPTION=""; REFS=""; ROOT_ARG=""; TS_ARG=""; FORCE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --name)        NAME="${2:-}"; shift 2 ;;
    --description) DESCRIPTION="${2:-}"; shift 2 ;;
    --refs)        REFS="${2:-}"; shift 2 ;;        # comma-separated bare names / store-rel paths
    --root)        ROOT_ARG="${2:-}"; shift 2 ;;
    --ts)          TS_ARG="${2:-}"; shift 2 ;;
    --force)       FORCE=1; shift ;;
    *) echo "BLOCKED unknown flag: $1" >&2
       arca_contract 'Run mode=single' "Blocked items=unknown flag $1"; exit 2 ;;
  esac
done

if [ -z "$NAME" ] || [ -z "$DESCRIPTION" ]; then
  echo "BLOCKED --name and --description are required" >&2
  arca_contract 'Run mode=single' 'Blocked items=missing --name/--description'; exit 2
fi

# --- resolve roots + stamps -------------------------------------------------------
IFS=$'\t' read -r STORE SPACES < <(arca_roots "$ROOT_ARG")
STAMP="$(arca_stamp "$TS_ARG")"
ID="$(arca_id "$TS_ARG")"

DEST="$SPACES/sp/$NAME.sp.md"

# --- stop: space file exists (no --force) -> BLOCKED ------------------------------
if [ -e "$DEST" ] && [ "$FORCE" -eq 0 ]; then
  echo "BLOCKED space '$NAME' already exists at $DEST (use --force)"
  arca_contract 'Run mode=single' "Blocked items=$DEST"; exit 2
fi

# --- stop: A2 identity — a space already aliases bare <name> -> BLOCKED ------------
# Scan every spaces/sp/*.sp.md; if any aliases the bare stem we'd be stealing it.
COLLISION=0
SP_DIR="$SPACES/sp"
if [ -d "$SP_DIR" ]; then
  for f in "$SP_DIR"/*.sp.md; do
    [ -e "$f" ] || continue
    # read the block `aliases:` list, one entry per `- value` line, until next key.
    while IFS= read -r al; do
      if [ "$al" = "$NAME" ]; then COLLISION=1; break; fi
    done < <(awk '
      NR==1 && $0=="---"{infm=1; next}
      infm && $0=="---"{exit}
      infm && /^aliases:/{inal=1; next}
      infm && inal && /^[[:space:]]*-[[:space:]]*/{ s=$0; sub(/^[[:space:]]*-[[:space:]]*/,"",s); sub(/[[:space:]]*$/,"",s); gsub(/^"|"$/,"",s); print s; next }
      infm && inal && /^[A-Za-z0-9_-]+:/{inal=0}
    ' "$f")
    [ "$COLLISION" -eq 1 ] && break
  done
fi
if [ "$COLLISION" -eq 1 ]; then
  echo "BLOCKED A2 identity: a space already aliases bare '$NAME'"
  arca_contract 'Run mode=single' "Blocked items=A2 alias collision on '$NAME'"; exit 2
fi

# --- scaffold from template (refs block seeded empty; route delegates backrefs) ---
REFS_BLOCK=""
TOUCHED=""
mkdir -p "$(dirname "$DEST")"
TPL_DIR="$(arca_tpl_dir "$0")"
arca_expand "$TPL_DIR/space.sp.md.tpl" \
  "ID=$ID" "NAME=$NAME" "STAMP=$STAMP" "DESCRIPTION=$DESCRIPTION" "REFS=$REFS_BLOCK" > "$DEST"
TOUCHED="$DEST"

# --- seed refs via arca-space-route if --refs given -------------------------------
CHAIN="arca-space-new"
ROUTE_SH="$(dirname "$(dirname "$(dirname "$0")")")/arca-space-route/scripts/space-route.sh"
if [ -n "$REFS" ]; then
  CHAIN="arca-space-new -> arca-space-route"
  if [ -f "$ROUTE_SH" ]; then
    OLDIFS="$IFS"; IFS=','
    for r in $REFS; do
      r="$(printf '%s' "$r" | sed 's/^ *//; s/ *$//')"
      [ -z "$r" ] && continue
      bash "$ROUTE_SH" --space "$NAME" --op '+' --target "$r" \
        ${ROOT_ARG:+--root "$ROOT_ARG"} ${TS_ARG:+--ts "$TS_ARG"} >/dev/null 2>&1 || true
    done
    IFS="$OLDIFS"
  fi
fi

# --- success: report + uniform contract (A12) -------------------------------------
echo "created: $DEST"
echo "aliases: $NAME-sp, $NAME.sp  (bare '$NAME' reserved for concept — A2)"
arca_contract \
  'Run mode=single' \
  "Spaces touched=$NAME" \
  "Target=$NAME" \
  "Files touched=$TOUCHED" \
  "Skill chain=$CHAIN" \
  'Next safe action=route concepts in via arca-space-route; then arca-lint'
