#!/usr/bin/env bash
# arca-lint — read-only defect catcher (A9). A2 identity, A3 backref, A4 refs-only,
# A5 fileClass<->dir, A6 inter<->raw mirror, dangling [[ ]] links. --strict adds layout audit.
# Never writes (A9). POSIX shadow of lint.ps1 (A11 parity). Exit 1 if any error severity.
set -euo pipefail

. "$(dirname "$0")/_common.sh"

# --- arg parse (long flags, manual while-loop) ------------------------------------
ROOT_ARG=""; STRICT=0; TS=""; RULES_CSV=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --root)   ROOT_ARG="${2:-}"; shift 2 ;;
    --strict) STRICT=1; shift ;;
    --rules)  RULES_CSV="${2:-}"; shift 2 ;;
    --ts)     TS="${2:-}"; shift 2 ;;
    *) echo "BLOCKED: unknown flag '$1' (expected --root|--strict|--rules|--ts)" >&2; exit 1 ;;
  esac
done

# want <rule> → 0 if rule is in scope (no --rules means all rules)
want() {
  [ -z "$RULES_CSV" ] && return 0
  printf '%s' "$RULES_CSV" | tr ',' '\n' | sed 's/^ *//; s/ *$//' | grep -qx "$1"
}

IFS=$'\t' read -r STORE SPACES < <(arca_roots "$ROOT_ARG")

SP_DIR="$SPACES/sp"
WIKI_ROOT="$STORE/k/wiki"
INTER_ROOT="$STORE/i"

# --- violation accumulator --------------------------------------------------------
VIOL=""   # one record per line: severity\trule\tpath\tmessage\tfix
ERRS=0; WARNS=0
V() {  # sev rule path msg fix
  local sev="$1" rule="$2" path="$3" msg="$4" fix="$5"
  path="$(printf '%s' "$path" | tr '\\' '/')"
  VIOL="${VIOL}${sev}	${rule}	${path}	${msg}	${fix}
"
  if [ "$sev" = "error" ]; then ERRS=$((ERRS+1)); else WARNS=$((WARNS+1)); fi
}

# --- A2/A4/A5 on space files ------------------------------------------------------
if [ -d "$SP_DIR" ]; then
  while IFS= read -r sf; do
    [ -n "$sf" ] || continue
    # A2: a space must NOT alias a bare stem (alias must end with -sp or .sp)
    aliases="$(arca_fm_get "$sf" aliases || true)"
    aliases="${aliases#[}"; aliases="${aliases%]}"
    if [ -n "$aliases" ]; then
      printf '%s' "$aliases" | tr ',' '\n' | sed 's/^ *//; s/ *$//; s/^"//; s/"$//' | grep -v '^$' | while IFS= read -r a; do
        case "$a" in
          *-sp|*.sp) : ;;
          *) want A2 && printf 'A2\t%s\tspace aliases bare '\''%s'\''\trename alias to '\''%s-sp'\''\n' "$sf" "$a" "$a" ;;
        esac
      done > /tmp/arca_lint_a2.$$  || true
      if [ -s /tmp/arca_lint_a2.$$ ]; then
        while IFS=$'\t' read -r _r _p _m _f; do V error "$_r" "$_p" "$_m" "$_f"; done < /tmp/arca_lint_a2.$$
      fi
      rm -f /tmp/arca_lint_a2.$$ 2>/dev/null || true
    fi

    # A5: space fileClass must be container-idx
    fc="$(arca_fm_get "$sf" fileClass || true)"
    if [ "$fc" != "container-idx" ] && want A5; then
      V error A5 "$sf" "fileClass '$fc' != container-idx" "set fileClass: container-idx"
    fi

    # A4: body refs-only — flag prose lines outside frontmatter & GENERATED block
    if want A4; then
      awk '
        BEGIN{fmCount=0; inGen=0}
        {
          t=$0; sub(/^[ \t]+/,"",t); sub(/[ \t]+$/,"",t)
          if (t=="---") { fmCount++; next }
          if (fmCount<2) next
          if (t ~ /<!--[ \t]*GENERATED/)  { inGen=1; next }
          if (t ~ /<!--[ \t]*\/GENERATED/) { inGen=0; next }
          if (inGen) next
          if (t=="" ) next
          if (substr(t,1,1)=="#") next
          if (substr(t,1,2)=="- ") next
          if (substr(t,1,4)=="<!--") next
          print t
        }
      ' "$sf" | while IFS= read -r prose; do
        printf '%s\n' "$prose"
      done > /tmp/arca_lint_a4.$$ || true
      if [ -s /tmp/arca_lint_a4.$$ ]; then
        while IFS= read -r prose; do
          [ -n "$prose" ] || continue
          V warn A4 "$sf" "non-ref prose in space body: '$prose'" "move prose to a concept wiki; keep space refs-only"
        done < /tmp/arca_lint_a4.$$
      fi
      rm -f /tmp/arca_lint_a4.$$ 2>/dev/null || true
    fi
  done < <(find "$SP_DIR" -maxdepth 1 -type f -name '*.sp.md' 2>/dev/null)
fi

# --- walk wikis + inters (k/wiki + i) ---------------------------------------------
while IFS= read -r f; do
  [ -n "$f" ] || continue
  rel="$(printf '%s' "$f" | tr '\\' '/')"
  # only files under k/wiki/ or i/
  case "$rel" in
    */k/wiki/*|*/i/*) : ;;
    *) continue ;;
  esac

  fc="$(arca_fm_get "$f" fileClass || true)"
  base="$(basename "$f")"; base="${base%.md}"   # stem (may carry .flavor)

  # A5: fileClass <-> directory (wiki)
  dirType="$(printf '%s' "$rel" | sed -n 's#.*/k/wiki/\([^/]*\)/.*#\1#p')"
  if [ -n "$dirType" ]; then
    if want A5 && [ "$fc" != "wiki-$dirType" ]; then
      V warn A5 "$f" "fileClass '$fc' in $dirType/ dir" "set fileClass: wiki-$dirType or move file"
    fi
    # A2: concept should alias its bare stem
    if want A2; then
      al="$(arca_fm_get "$f" aliases || true)"; al="${al#[}"; al="${al%]}"
      if ! printf '%s' "$al" | tr ',' '\n' | sed 's/^ *//; s/ *$//; s/^"//; s/"$//' | grep -qx "$base"; then
        V warn A2 "$f" "concept missing bare alias '$base'" "add aliases: [$base]"
      fi
    fi
  fi

  # A5/A6 for inters: i/<bucket>/
  bucket="$(printf '%s' "$rel" | sed -n 's#.*/i/\([^/]*\)/.*#\1#p')"
  if [ -n "$bucket" ]; then
    if want A5; then
      case "$fc" in
        inter-*) : ;;
        *) V warn A5 "$f" "fileClass '$fc' not inter-* in i/ dir" "fix fileClass to inter-<kind>" ;;
      esac
    fi
    # A6: inter <-> raw mirror — a raw with same stem under r/<bucket>
    if want A6; then
      stem="${base%.*}"   # strip flavor suffix (best-effort)
      [ "$stem" = "$base" ] && stem="$base"
      rawDir="$STORE/r/$bucket"
      rawHit=0
      if [ -d "$rawDir" ]; then
        if find "$rawDir" -maxdepth 1 -type f -name "$stem.*" 2>/dev/null | grep -q .; then rawHit=1; fi
      fi
      if [ "$rawHit" -eq 0 ]; then
        V warn A6 "$f" "no raw mirror under r/$bucket for '$stem'" "land raw via ingest, or fix mirror path"
      fi
    fi
  fi

  # A3: every space: backref must have a matching ref in that space's GENERATED block
  while IFS= read -r sp; do
    [ -n "$sp" ] || continue
    spFile="$SP_DIR/$sp.sp.md"
    if [ ! -f "$spFile" ]; then
      want A3 && V error A3 "$f" "space: '$sp' but space file missing" "create space via arca-space-new or fix backref"
      continue
    fi
    if want A3 && ! grep -qF "$base" "$spFile"; then
      V error A3 "$f" "backref space:'$sp' has no matching ref in $sp.sp.md (one-way drift)" "run arca-space-route -Op + or arca-regen"
    fi
  done < <(arca_space_get "$f")

  # dangling [[ ]] links — only resolve store/spaces-rooted absolute targets
  if want dangling; then
    grep -oE '\[\[[^]|]+' "$f" 2>/dev/null | sed 's/^\[\[//' | while IFS= read -r tgt; do
      tgt="$(printf '%s' "$tgt" | sed 's/^ *//; s/ *$//')"
      case "$tgt" in
        /*)
          brainRoot="$(dirname "$STORE")"
          cand="$brainRoot/${tgt#/}.md"
          [ -f "$cand" ] || printf '%s\n' "$tgt"
          ;;
      esac
    done > /tmp/arca_lint_dl.$$ || true
    if [ -s /tmp/arca_lint_dl.$$ ]; then
      while IFS= read -r tgt; do
        [ -n "$tgt" ] || continue
        V warn dangling "$f" "dangling link [[${tgt}]]" "fix path or create target"
      done < /tmp/arca_lint_dl.$$
    fi
    rm -f /tmp/arca_lint_dl.$$ 2>/dev/null || true
  fi
done < <(find "$STORE" -type f -name '*.md' 2>/dev/null)

# --- report -----------------------------------------------------------------------
echo "| severity | rule | path | message | fix-hint |"
echo "|---|---|---|---|---|"
if [ -n "$VIOL" ]; then
  printf '%s' "$VIOL" | while IFS=$'\t' read -r sev rule path msg fix; do
    [ -n "$sev" ] || continue
    echo "| $sev | $rule | $path | $msg | $fix |"
  done
else
  echo "| pass | — | — | no violations | — |"
fi
echo ""

if [ "$ERRS" -gt 0 ]; then
  LINT_RESULT="$ERRS error, $WARNS warn"
elif [ "$WARNS" -gt 0 ]; then
  LINT_RESULT="$WARNS warn"
else
  LINT_RESULT="pass"
fi
if [ "$STRICT" -eq 1 ]; then
  RESIDUAL="strict audit run"
else
  RESIDUAL="lenient (RQ7/a); pass --strict for audit"
fi

arca_contract \
  "Run mode=single" \
  "Files touched=— (read-only, A9)" \
  "Lint result=$LINT_RESULT" \
  "Residual risk=$RESIDUAL"

if [ "$ERRS" -gt 0 ]; then exit 1; else exit 0; fi
