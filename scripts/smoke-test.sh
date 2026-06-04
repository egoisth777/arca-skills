#!/usr/bin/env bash
# smoke-test.sh — POSIX-shadow end-to-end smoke. Mirrors smoke-test.ps1 assertions.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SK="$HERE/../skills"
TS='2026-06-03-00:00:00'
fail=0
chk(){ if [ "$1" = "1" ]; then echo "  PASS $2"; else echo "  FAIL $2"; fail=$((fail+1)); fi; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/store/k/wiki/what" "$tmp/store/i/doc" "$tmp/store/r/doc" "$tmp/spaces/sp"
printf 'raw\n' > "$tmp/store/r/doc/blob.txt"
export ARCA_STORE_ROOT="$tmp/store" ARCA_SPACES_ROOT="$tmp/spaces"
echo "sh smoke tree: $tmp"

bash "$SK/arca-space-new/scripts/space-new.sh" --name shsmoke --description "sh smoke" --ts "$TS" >/dev/null 2>&1
sp="$tmp/spaces/sp/shsmoke.sp.md"
[ -f "$sp" ] && chk 1 "space file created" || chk 0 "space file created"
grep -q 'shsmoke-sp' "$sp" 2>/dev/null && chk 1 "space aliases shsmoke-sp (A2)" || chk 0 "space aliases shsmoke-sp (A2)"
grep -Eq '^[[:space:]]*-[[:space:]]*shsmoke[[:space:]]*$' "$sp" 2>/dev/null && chk 0 "space must NOT alias bare (A2)" || chk 1 "space does NOT alias bare shsmoke (A2)"

bash "$SK/arca-wiki-new/scripts/wiki-new.sh" --name c-sh --type what --title "c-sh def" --space shsmoke --ts "$TS" >/dev/null 2>&1
wf="$tmp/store/k/wiki/what/c-sh.md"
[ -f "$wf" ] && chk 1 "wiki file created" || chk 0 "wiki file created"
grep -q 'fileClass: wiki-what' "$wf" 2>/dev/null && chk 1 "wiki fileClass (A5)" || chk 0 "wiki fileClass (A5)"
grep -q 'space: \[shsmoke\]' "$wf" 2>/dev/null && chk 1 "wiki backref (A3)" || chk 0 "wiki backref (A3)"
grep -q 'c-sh' "$sp" 2>/dev/null && chk 1 "space lists c-sh ref (A3 bidirectional)" || chk 0 "space lists c-sh ref (A3 bidirectional)"

bash "$SK/arca-inter-new/scripts/inter-new.sh" --raw r/doc/blob.txt --title digest --ts "$TS" >/dev/null 2>&1
[ -f "$tmp/store/i/doc/blob.md" ] && chk 1 "inter created (mirrors raw A6)" || chk 0 "inter created (mirrors raw A6)"

mkdir -p "$tmp/store/r/exchg"; printf 'x\n' > "$tmp/store/r/exchg/dm.txt"
ex="$(bash "$SK/arca-inter-new/scripts/inter-new.sh" --raw r/exchg/dm.txt --ts "$TS" 2>&1)"
printf '%s' "$ex" | grep -q 'ingest skill' && chk 1 "inter refuses exchg (AQ7)" || chk 0 "inter refuses exchg (AQ7)"

bash "$SK/arca-regen/scripts/regen.sh" --ts "$TS" >/dev/null 2>&1
r2="$(bash "$SK/arca-regen/scripts/regen.sh" --ts "$TS" 2>&1)"
printf '%s' "$r2" | grep -qi 'stable' && chk 1 "regen idempotent (A10)" || chk 0 "regen idempotent (A10)"

bash "$SK/arca-lint/scripts/lint.sh" --strict >/dev/null 2>&1
chk "$([ $? -eq 0 ] && echo 1 || echo 0)" "lint no errors"

echo
if [ "$fail" -eq 0 ]; then echo "SH SMOKE OK — all assertions passed"; else echo "SH SMOKE FAILED — $fail assertion(s)"; fi
exit "$fail"
