#!/usr/bin/env bash
# arca-inter-new — scaffold store/i/<bucket>/<name>[.<flavor>].md mirroring a raw 1:1 (A6).
# POSIX shadow of inter-new.ps1 (A11: pwsh primary, this is the faithful best-effort port).
# Owns generic knowledge inters only; REFUSES ingest-owned buckets (AQ7).
set -euo pipefail

. "$(dirname "$0")/_common.sh"

# --- parse flags ------------------------------------------------------------------
RAW=""
FLAVOR=""
TITLE=""
SPACE=""
ROOT_ARG=""
TS=""
FORCE=0

while [ $# -gt 0 ]; do
  case "$1" in
    --raw)    RAW="${2:-}"; shift 2 ;;
    --flavor) FLAVOR="${2:-}"; shift 2 ;;
    --title)  TITLE="${2:-}"; shift 2 ;;
    --space)  SPACE="${2:-}"; shift 2 ;;
    --root)   ROOT_ARG="${2:-}"; shift 2 ;;
    --ts)     TS="${2:-}"; shift 2 ;;
    --force)  FORCE=1; shift ;;
    *) echo "BLOCKED unknown flag: $1" >&2; exit 2 ;;
  esac
done

if [ -z "$RAW" ]; then
  echo "BLOCKED --raw <path-under-store/r> is required" >&2
  arca_contract 'Run mode=single' "Blocked items=missing --raw"
  exit 2
fi

# --- resolve roots + stamps -------------------------------------------------------
IFS=$'\t' read -r STORE SPACES < <(arca_roots "$ROOT_ARG")
STAMP="$(arca_stamp "$TS")"
ID="$(arca_id "$TS")"

# --- normalize raw path → relative-under-r and absolute ---------------------------
rawRel="$(printf '%s' "$RAW" | tr '\\' '/')"
rawRel="${rawRel#/}"                 # drop a single leading slash
rawRel="${rawRel#store/}"            # strip leading store/
rawRel="${rawRel#r/}"                # strip leading r/
rawAbs="$STORE/r/$rawRel"

# bucket = first path segment under r/ (the <ext> file-type bucket, I5)
bucket="${rawRel%%/*}"

# --- AQ7 seam: ingest owns these buckets ------------------------------------------
case "$bucket" in
  exchg|account|secret|task|people)
    echo "BLOCKED '$bucket' inters are owned by the ingest skill (AQ7). Use the ingest skill, not arca-inter-new."
    arca_contract 'Run mode=single' "Blocked items=ingest-owned bucket '$bucket'"
    exit 2
    ;;
esac

# --- map bucket → inter-<kind> + sticker (knowledge inters) ------------------------
case "$bucket" in
  doc)    kind=doc ;;
  paper)  kind=paper ;;
  book)   kind=book ;;
  media)  kind=media ;;
  img)    kind=media ;;
  video)  kind=media ;;
  repo)   kind=repo ;;
  api)    kind=api ;;
  course) kind=course ;;
  *)      kind=doc ;;   # default generic digest
esac
case "$kind" in
  doc)    sticker=LiFileText ;;
  paper)  sticker=LiFileText ;;
  book)   sticker=LiBook ;;
  media)  sticker=LiFileVideo ;;
  repo)   sticker=LiGitBranch ;;
  api)    sticker=LiPlug ;;
  course) sticker=LiGraduationCap ;;
  *)      sticker=LiFileText ;;
esac

# --- A6: raw must exist (land via ingest first, AQ6/c) ----------------------------
if [ ! -e "$rawAbs" ] && [ "$FORCE" -ne 1 ]; then
  echo "BLOCKED raw missing at store/r/$rawRel — land it via the ingest skill first (AQ6/c)"
  arca_contract 'Run mode=single' "Blocked items=raw store/r/$rawRel"
  exit 2
fi

# --- inter name = raw stem (+ optional flavor); inter dir mirrors bucket ----------
leaf="${rawRel##*/}"
stem="${leaf%.*}"               # strip extension
if [ -n "$FLAVOR" ]; then
  interName="$stem.$FLAVOR"
else
  interName="$stem"
fi
interDir="$STORE/i/$bucket"
dest="$interDir/$interName.md"

if [ -e "$dest" ] && [ "$FORCE" -ne 1 ]; then
  echo "BLOCKED inter already exists: $dest (use --force or a --flavor)"
  arca_contract 'Run mode=single' "Blocked items=$dest"
  exit 2
fi

if [ -z "$TITLE" ]; then TITLE="TODO: digest of $stem"; fi
rawLink="r/$rawRel"

# --- write the inter from the shared template -------------------------------------
mkdir -p "$interDir"
tplDir="$(dirname "$(dirname "$0")")/templates"
content="$(arca_expand "$tplDir/inter.md.tpl" \
  "KIND=$kind" "ID=$ID" "NAME=$interName" "STICKER=$sticker" "STAMP=$STAMP" \
  "SPACE=$SPACE" "RAWLINK=$rawLink" "TITLE=$TITLE" "RAWREL=r/$rawRel")"
printf '%s' "$content" > "$dest"
touched="$dest"

# --- optional: route into a space (delegates to arca-space-route, sets A3 backref) -
routeScript="$(dirname "$(dirname "$(dirname "$0")")")/arca-space-route/scripts/space-route.sh"
if [ -n "$SPACE" ] && [ -f "$routeScript" ]; then
  bash "$routeScript" --space "$SPACE" --op '+' --target "$interName" \
    ${ROOT_ARG:+--root "$ROOT_ARG"} ${TS:+--ts "$TS"} >/dev/null 2>&1 || true
fi

# --- contract ---------------------------------------------------------------------
echo "created: $dest  (fileClass inter-$kind, mirrors r/$rawRel)"
chain='arca-inter-new'
if [ -n "$SPACE" ]; then chain="$chain -> arca-space-route"; fi
arca_contract \
  'Run mode=single' \
  "Target=$interName" \
  "Spaces touched=${SPACE:-—}" \
  "Files touched=$touched" \
  "Skill chain=$chain" \
  'Next safe action=author # digest body; arca-lint'
