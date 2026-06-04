#!/usr/bin/env bash
# arca-auto — orchestrator. INIT->CLASSIFY->EVIDENCE->ROUTE->EXECUTE->VERIFY->REPORT.
# Stops on ambiguity (HUMAN_DECISION_REQUIRED) or missing artifact (BLOCKED). Delegates to arca-* scripts.
# POSIX shadow of auto.ps1 (A11: pwsh primary, this is the faithful best-effort port).
set -euo pipefail

. "$(dirname "$0")/_common.sh"

# --- arg parse (mirror auto.ps1 params) -------------------------------------------
INTENT=""
UNTIL="user-intervention"   # next-write | space-routed | user-intervention
ROOT_ARG=""
TS=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --intent) INTENT="${2:-}"; shift 2 ;;
    --until)  UNTIL="${2:-}";  shift 2 ;;
    --root)   ROOT_ARG="${2:-}"; shift 2 ;;
    --ts)     TS="${2:-}";     shift 2 ;;
    *) echo "BLOCKED: unknown flag '$1' (expected --intent|--until|--root|--ts)" >&2; exit 2 ;;
  esac
done

# --until validation (parity with PS ValidateSet)
case "$UNTIL" in
  next-write|space-routed|user-intervention) : ;;
  *) echo "BLOCKED: --until must be one of next-write|space-routed|user-intervention" >&2; exit 2 ;;
esac

# locate the skills dir so we can dispatch into sibling skills: .../skills/<name>/scripts/<verb>.sh
SCRIPTS_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILLS_DIR="$(dirname "$(dirname "$SCRIPTS_DIR")")"   # .../skills
skill() { printf '%s/%s/scripts/%s.sh' "$SKILLS_DIR" "$1" "$2"; }

# build common pass-through flags for delegated skills
delegate_flags=()
[ -n "$ROOT_ARG" ] && delegate_flags+=(--root "$ROOT_ARG")

# INIT
echo "== arca-auto =="
echo "Intent: $INTENT"

# CLASSIFY — run route (read-only). Best-effort: ignore non-zero so we still report.
route_sh="$(skill arca-route route)"
if [ -f "$route_sh" ]; then
  bash "$route_sh" "${delegate_flags[@]}" 2>&1 || true
else
  echo "(arca-route shadow not present; skipping CLASSIFY read)"
fi

# ROUTE — arca-auto does NOT guess the artifact to write. It classifies from intent keywords
# and stops for a human decision when ambiguous (A12 / stop-on-ambiguity).
branch="STOP"
lc="$(printf '%s' "$INTENT" | tr '[:upper:]' '[:lower:]')"
if   printf '%s' "$lc" | grep -qE 'new space|make a space|create space'; then branch="A"
elif printf '%s' "$lc" | grep -qE 'verify|lint|check|audit';            then branch="G"
elif printf '%s' "$lc" | grep -qE 'regen|rollup|rebuild';               then branch="F"
elif printf '%s' "$lc" | grep -qE 'rewrite|redesign|scrap|merge spaces'; then branch="STOP-SCOPE"
fi

case "$branch" in
  F)
    regen_sh="$(skill arca-regen regen)"
    if [ -f "$regen_sh" ]; then bash "$regen_sh" "${delegate_flags[@]}" 2>&1 || true
    else echo "(arca-regen shadow not present)"; fi
    ;;
  G)
    lint_sh="$(skill arca-lint lint)"
    if [ -f "$lint_sh" ]; then bash "$lint_sh" "${delegate_flags[@]}" --strict 2>&1 || true
    else echo "(arca-lint shadow not present)"; fi
    ;;
  STOP-SCOPE)
    echo "HUMAN_DECISION_REQUIRED intent contains scope-changing words"
    arca_contract \
      "Run mode=auto" \
      "Classification=STOP-SCOPE" \
      "Human decisions required=scope/redesign needs a human call"
    exit 0
    ;;
  *)
    echo "HUMAN_DECISION_REQUIRED arca-auto will not infer which artifact to create."
    echo "  Provide an explicit op: arca-space-new / arca-wiki-new / arca-inter-new / arca-space-route."
    arca_contract \
      "Run mode=auto" \
      "Classification=STOP" \
      "Human decisions required=which artifact? (space|wiki|inter|route) — run that skill directly" \
      "Next safe action=invoke the specific arca-* write skill with explicit --name"
    exit 0
    ;;
esac

# auto only safely auto-runs read/regen/lint branches; all writes need explicit skill invocation.
if [ "$branch" = "F" ]; then chain="arca-route -> arca-regen"; else chain="arca-route -> arca-lint"; fi
arca_contract \
  "Run mode=auto" \
  "Classification=$branch" \
  "Skill chain=$chain" \
  "Next safe action=review output; invoke a write skill explicitly if a new artifact is needed"
