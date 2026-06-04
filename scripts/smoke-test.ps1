# smoke-test.ps1 — end-to-end on a throwaway store+spaces tree. Asserts A2/A3/A5 + regen idempotence.
[CmdletBinding()] param([switch]$KeepTemp)
$ErrorActionPreference = 'Stop'
$skills = Join-Path $PSScriptRoot '../skills'
function Skill($n,$v){ (Resolve-Path (Join-Path $skills "$n/scripts/$v.ps1")).Path }

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("arca-smoke-" + (Get-Date -Format 'yyyyMMddHHmmss'))
$store = Join-Path $tmp 'store'; $spaces = Join-Path $tmp 'spaces'
foreach ($d in @('k/wiki/what','k/wiki/how','i/doc','r/doc')) { New-Item -ItemType Directory -Force -Path (Join-Path $store $d) | Out-Null }
New-Item -ItemType Directory -Force -Path (Join-Path $spaces 'sp') | Out-Null
Set-Content -LiteralPath (Join-Path $store 'r/doc/blob-smoke.txt') -Value 'raw' -Encoding UTF8

$env:ARCA_STORE_ROOT  = $store
$env:ARCA_SPACES_ROOT = $spaces
$fail = @()
function Check($cond,$msg){ if ($cond){ Write-Output "  PASS $msg" } else { Write-Output "  FAIL $msg"; $script:fail += $msg } }

Write-Output "smoke tree: $tmp"

# 1. space-new
& pwsh -NoProfile -File (Skill 'arca-space-new' 'space-new') -Name 'smoke' -Description 'smoke space' -Ts '2026-06-03-00:00:00' | Out-Null
$spFile = Join-Path $spaces 'sp/smoke.sp.md'
Check (Test-Path $spFile) 'space file created'
$spText = Get-Content -LiteralPath $spFile -Raw
Check ($spText -match 'smoke-sp') 'space aliases smoke-sp (A2)'
Check ($spText -notmatch '(?m)^\s*-\s*smoke\s*$') 'space does NOT alias bare smoke (A2)'

# 2. wiki-new + auto-route into space
& pwsh -NoProfile -File (Skill 'arca-wiki-new' 'wiki-new') -Name 'c-smoke' -Type what -Title 'c-smoke def' -Space 'smoke' -Ts '2026-06-03-00:00:01' | Out-Null
$wf = Join-Path $store 'k/wiki/what/c-smoke.md'
Check (Test-Path $wf) 'wiki file created'
$wtext = Get-Content -LiteralPath $wf -Raw
Check ($wtext -match 'fileClass: wiki-what') 'wiki fileClass correct (A5)'
Check ($wtext -match 'aliases:[\s\S]*c-smoke') 'wiki aliases bare name (A2)'
Check ($wtext -match 'space: \[smoke\]') 'wiki has space backref (A3)'

# 3. inter-new
& pwsh -NoProfile -File (Skill 'arca-inter-new' 'inter-new') -Raw 'r/doc/blob-smoke.txt' -Title 'digest' -Ts '2026-06-03-00:00:02' | Out-Null
$inf = Join-Path $store 'i/doc/blob-smoke.md'
Check (Test-Path $inf) 'inter file created (mirrors raw, A6)'

# 4. space-route already ran via wiki-new; verify ref in space body
$spText2 = Get-Content -LiteralPath $spFile -Raw
Check ($spText2 -match 'c-smoke') 'space body lists c-smoke ref (A3 bidirectional)'

# 5. regen idempotence (A10): run twice, second must report hash-stable
$r1 = & pwsh -NoProfile -File (Skill 'arca-regen' 'regen') -Ts '2026-06-03-00:00:03' | Out-String
$r2 = & pwsh -NoProfile -File (Skill 'arca-regen' 'regen') -Ts '2026-06-03-00:00:04' | Out-String
Check ($r2 -match 'hash-stable') 'regen idempotent on 2nd run (A10)'

# 6. inter-new refuses ingest-owned bucket (AQ7)
New-Item -ItemType Directory -Force -Path (Join-Path $store 'r/exchg') | Out-Null
Set-Content -LiteralPath (Join-Path $store 'r/exchg/dm.txt') -Value 'x' -Encoding UTF8
$ex = & pwsh -NoProfile -File (Skill 'arca-inter-new' 'inter-new') -Raw 'r/exchg/dm.txt' -Ts '2026-06-03-00:00:05' 2>&1 | Out-String
Check ($ex -match 'owned by the ingest skill') 'inter-new refuses exchg bucket (AQ7)'

# 7. lint passes (no errors) on the clean tree
$lintOut = & pwsh -NoProfile -File (Skill 'arca-lint' 'lint') -Strict 2>&1 | Out-String
$lintExit = $LASTEXITCODE
Check ($lintExit -eq 0) "lint reports no errors (exit $lintExit)"

Write-Output ""
if ($fail.Count -eq 0) { Write-Output "SMOKE OK — all assertions passed" }
else { Write-Output "SMOKE FAILED — $($fail.Count) assertion(s): $($fail -join '; ')" }

if (-not $KeepTemp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
else { Write-Output "kept: $tmp" }
Remove-Item Env:ARCA_STORE_ROOT, Env:ARCA_SPACES_ROOT -ErrorAction SilentlyContinue
exit $(if ($fail.Count -eq 0) { 0 } else { 1 })
