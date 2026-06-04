# arca-route — read-only discovery of knowledge land. "where am I?"
[CmdletBinding()]
param(
    [string]$Root,
    [string]$Ts
)
. "$PSScriptRoot/_common.ps1"

$roots = Get-ArcaRoots -Root $Root
$store = $roots.Store; $spaces = $roots.Spaces

if (-not (Test-Path $store) -or -not (Test-Path $spaces)) {
    Write-Output "BLOCKED store/spaces root missing"
    Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Blocked items'="store=$store spaces=$spaces" })
    exit 2
}

# spaces (ls = the index, AQ5/a)
$spDir = Join-Path $spaces 'sp'
$spaceFiles = @()
if (Test-Path $spDir) { $spaceFiles = Get-ChildItem -LiteralPath $spDir -Filter '*.sp.md' -File | Sort-Object Name }
$spaceNames = $spaceFiles | ForEach-Object { ($_.Name -replace '\.sp\.md$','') }

# recent writes
function Recent($base, $n) {
    if (-not (Test-Path $base)) { return @() }
    Get-ChildItem -LiteralPath $base -Recurse -Filter '*.md' -File -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First $n |
        ForEach-Object { $_.FullName -replace '\\','/' }
}
$recentWiki  = Recent (Join-Path $store 'k/wiki') 5
$recentInter = Recent (Join-Path $store 'i') 5

Write-Output "Spaces: [$($spaceNames -join ', ')]"
Write-Output "Recent concept writes:"
$recentWiki  | ForEach-Object { Write-Output "  $_" }
Write-Output "Recent inter writes:"
$recentInter | ForEach-Object { Write-Output "  $_" }
Write-Output ""
Write-Output "Suggested next-action mode: new-concept | new-raw-inter | route-into-space | new-space"
Write-Output ""
Write-Output (Write-ArcaContract @{
    'Run mode'        = 'single'
    'Spaces touched'  = ($spaceNames -join ', ')
    'Files touched'   = '— (read-only)'
    'Lint result'     = 'not-run'
    'Next safe action'= 'pick a mode; invoke the matching arca-* skill'
})
