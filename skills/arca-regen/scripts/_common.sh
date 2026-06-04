#!/usr/bin/env bash
# _common.sh — POSIX shadow engine for arca-* skills (A11 parity). Source it:
#   . "$(dirname "$0")/_common.sh"
# Pure bash + coreutils. No external deps.

set -euo pipefail

# --- root resolution --------------------------------------------------------------
arca_roots() {  # arg1: optional explicit root. Echoes "STORE\tSPACES".
  local root="${1:-}"
  if [ -n "$root" ] && [ -d "$root/store" ] && [ -d "$root/spaces" ]; then
    printf '%s\t%s\n' "$root/store" "$root/spaces"; return 0
  fi
  if [ -n "${ARCA_STORE_ROOT:-}" ] && [ -n "${ARCA_SPACES_ROOT:-}" ]; then
    printf '%s\t%s\n' "$ARCA_STORE_ROOT" "$ARCA_SPACES_ROOT"; return 0
  fi
  if [ -n "${ARCA_BRAIN_ROOT:-}" ]; then
    printf '%s\t%s\n' "$ARCA_BRAIN_ROOT/store" "$ARCA_BRAIN_ROOT/spaces"; return 0
  fi
  local dir; dir="$(pwd)"
  while [ -n "$dir" ]; do
    if [ -d "$dir/store" ] && [ -d "$dir/spaces" ]; then
      printf '%s\t%s\n' "$dir/store" "$dir/spaces"; return 0
    fi
    local parent; parent="$(dirname "$dir")"
    [ "$parent" = "$dir" ] && break
    dir="$parent"
  done
  echo "BLOCKED: cannot resolve store+spaces roots. Set arg1=<brain>, or ARCA_STORE_ROOT+ARCA_SPACES_ROOT, or run inside a brain tree." >&2
  return 1
}

# --- timestamps -------------------------------------------------------------------
arca_stamp() { if [ -n "${1:-}" ]; then printf '%s' "$1"; else date '+%Y-%m-%d-%H:%M:%S'; fi; }
arca_id() {
  local ts="${1:-}"
  if [ -n "$ts" ]; then
    if printf '%s' "$ts" | grep -qE '^[0-9]{14}$'; then printf '%s' "$ts"; return; fi
    local d; d="$(printf '%s' "$ts" | tr -cd '0-9')"
    if [ "${#d}" -ge 14 ]; then printf '%s' "${d:0:14}"; return; fi
  fi
  date '+%Y%m%d%H%M%S'
}

# --- template expansion {{KEY}} ---------------------------------------------------
arca_expand() {  # arg1: template path; remaining: KEY=VALUE pairs
  local tpl="$1"; shift
  local text; text="$(cat "$tpl")"
  local pair k v
  for pair in "$@"; do
    k="${pair%%=*}"; v="${pair#*=}"
    text="${text//\{\{$k\}\}/$v}"
  done
  printf '%s' "$text"
}

# --- frontmatter scalar read (single key) -----------------------------------------
arca_fm_get() {  # arg1: file, arg2: key → echoes raw value (strips quotes, [] for inline)
  local f="$1" key="$2"
  awk -v k="$key" '
    NR==1 && $0=="---" {infm=1; next}
    infm && $0=="---" {exit}
    infm && $0 ~ "^"k":" { sub("^"k": *",""); print; exit }
  ' "$f" | sed 's/^"//; s/"$//'
}

# --- bidirectional space: backref maintenance -------------------------------------
arca_space_get() {  # file → space list members, one per line
  local f="$1" raw; raw="$(arca_fm_get "$f" space)"
  raw="${raw#[}"; raw="${raw%]}"
  printf '%s' "$raw" | tr ',' '\n' | sed 's/^ *//; s/ *$//' | grep -v '^$' || true
}
arca_fm_set() {  # file, key, value, [ts] — set scalar, bump time-modified
  local f="$1" key="$2" val="$3" ts; ts="$(arca_stamp "${4:-}")"
  awk -v k="$key" -v v="$val" -v tm="$ts" '
    BEGIN{infm=0; done=0; tmdone=0}
    NR==1 && $0=="---" {infm=1; print; next}
    infm && $0=="---" && !closing {
      if(!done){ print k": "v; done=1 }
      closing=1; print; next
    }
    infm && !closing && $0 ~ "^"k":" { print k": "v; done=1; next }
    infm && !closing && $0 ~ "^time-modified:" { print "time-modified: "tm; tmdone=1; next }
    {print}
  ' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
}
arca_space_set() {  # file, ts, members... → write inline space: [a, b]
  local f="$1" ts="$2"; shift 2
  local uniq; uniq="$(printf '%s\n' "$@" | grep -v '^$' | awk '!seen[$0]++' | paste -sd', ' -)"
  arca_fm_set "$f" space "[$uniq]" "$ts"
}
arca_backref_add() {  # file, space, [ts] → returns 0 if added, 1 if already present
  local f="$1" sp="$2" ts="${3:-}"
  local cur; cur="$(arca_space_get "$f")"
  if printf '%s\n' "$cur" | grep -qx "$sp"; then return 1; fi
  # shellcheck disable=SC2046
  arca_space_set "$f" "$ts" $cur "$sp"; return 0
}
arca_backref_remove() {  # file, space, [ts]
  local f="$1" sp="$2" ts="${3:-}"
  local cur; cur="$(arca_space_get "$f")"
  if ! printf '%s\n' "$cur" | grep -qx "$sp"; then return 1; fi
  local kept; kept="$(printf '%s\n' "$cur" | grep -vx "$sp" || true)"
  # shellcheck disable=SC2086
  arca_space_set "$f" "$ts" $kept; return 0
}

# --- store-relative wikilink ------------------------------------------------------
arca_wikilink() {  # abspath, store, spaces, [display]
  local p="$1" store="$2" spaces="$3" disp="${4:-}"
  local rel="$p"
  case "$p" in
    "$store"/*)  rel="/store${p#"$store"}" ;;
    "$spaces"/*) rel="/spaces${p#"$spaces"}" ;;
  esac
  rel="${rel%.md}"
  if [ -n "$disp" ]; then printf '[[%s|%s]]' "$rel" "$disp"; else printf '[[%s]]' "$rel"; fi
}

# --- uniform contract -------------------------------------------------------------
arca_contract() {  # KEY=VALUE pairs → fenced contract block
  echo '```contract'
  local pair
  for pair in "$@"; do printf '%s: %s\n' "${pair%%=*}" "${pair#*=}"; done
  echo '```'
}

arca_tpl_dir() { echo "$(dirname "$(dirname "$1")")/templates"; }  # arg1: script path
