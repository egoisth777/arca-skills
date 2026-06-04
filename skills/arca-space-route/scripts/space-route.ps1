# arca-space-route — add/remove a ref in a space + maintain bidirectional backref (A3).
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Space,
    [Parameter(Mandatory)][ValidateSet('+','-')][string]$Op,
    [Parameter(Mandatory)][string[]]$Target,   # concept/inter bare names or store-rel paths
    [string]$Section = 'refs',
    [string]$Root,
    [string]$Ts,
    [switch]$Force
)
. "$PSScriptRoot/_common.ps1"

$roots  = Get-ArcaRoots -Root $Root
$store  = $roots.Store; $spaces = $roots.Spaces
$stamp  = Get-ArcaStamp $Ts

$spaceFile = Join-Path $spaces "sp/$Space.sp.md"
if (-not (Test-Path $spaceFile)) {
    Write-Output "BLOCKED space '$Space' not found at $spaceFile"
    Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Blocked items'=$spaceFile }); exit 2
}

# locate target file by bare name across store/k/wiki and store/i, or accept a store-rel path
function Resolve-Target($t) {
    $t = $t -replace '\\','/'
    if ($t -match '^/?store/') {
        $p = Join-Path (Split-Path $store -Parent) ($t -replace '^/','')
        if (Test-Path $p) { return (Resolve-Path $p).Path }
    }
    $stem = ($t -split '/')[-1] -replace '\.md$',''
    $hit = Get-ChildItem -LiteralPath $store -Recurse -Filter "$stem.md" -File -ErrorAction SilentlyContinue |
           Where-Object { $_.FullName -match '[\\/](k[\\/]wiki|i)[\\/]' } | Select-Object -First 1
    if ($hit) { return $hit.FullName }
    return $null
}

$touched = @($spaceFile -replace '\\','/')
$backrefDiffs = @()
$blocked = @()

foreach ($t in $Target) {
    $tf = Resolve-Target $t
    if (-not $tf) {
        if ($Op -eq '+') { $blocked += "target '$t' not found"; continue }
        else { $tf = $null }   # removal tolerates missing file (just clean the ref)
    }
    $stem = ($t -split '/')[-1] -replace '\.md$',''

    # 1. maintain backref on target (A3)
    if ($tf) {
        if ($Op -eq '+') {
            $added = Add-ArcaSpaceBackref -Path $tf -Space $Space -Ts $stamp
            $backrefDiffs += "${stem}: space += $Space ($([bool]$added))"
            $touched += ($tf -replace '\\','/')
        } else {
            $rm = Remove-ArcaSpaceBackref -Path $tf -Space $Space -Ts $stamp
            $backrefDiffs += "${stem}: space -= $Space ($([bool]$rm))"
            $touched += ($tf -replace '\\','/')
        }
    }

    # 2. maintain ref line inside the space's GENERATED block
    $link = if ($tf) { Get-ArcaWikilink -AbsPath $tf -Roots $roots -Display $stem } else { "[[$stem]]" }
    $refLine = "- $link"
    $lines = [System.Collections.ArrayList]@(Get-Content -LiteralPath $spaceFile)
    $g0 = -1; $g1 = -1
    for ($i=0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '<!--\s*GENERATED: arca refs\s*-->') { $g0 = $i }
        elseif ($lines[$i] -match '<!--\s*/GENERATED\s*-->' -and $g0 -ge 0 -and $g1 -lt 0) { $g1 = $i }
    }
    if ($g0 -lt 0) {
        # no generated block — append one (keeps body refs-only, A4)
        [void]$lines.Add('')
        [void]$lines.Add('<!-- GENERATED: arca refs -->')
        $g0 = $lines.Count - 1
        [void]$lines.Add('<!-- /GENERATED -->')
        $g1 = $lines.Count - 1
    }
    $exists = $false
    for ($i=$g0+1; $i -lt $g1; $i++) { if ($lines[$i].Trim() -eq $refLine) { $exists = $true; break } }
    if ($Op -eq '+' -and -not $exists) { $lines.Insert($g1, $refLine) }
    elseif ($Op -eq '-') {
        for ($i=$g1-1; $i -gt $g0; $i--) { if ($lines[$i].Trim() -eq $refLine) { $lines.RemoveAt($i) } }
    }
    Set-Content -LiteralPath $spaceFile -Value $lines -Encoding UTF8
}

# bump space time-modified
Set-ArcaFrontmatterValue -Path $spaceFile -Key 'time-modified' -Value $stamp -Ts $stamp

if ($blocked.Count -gt 0 -and -not $Force) {
    Write-Output ("BLOCKED " + ($blocked -join '; '))
    Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Spaces touched'=$Space; 'Blocked items'=($blocked -join '; ') }); exit 2
}

Write-Output "space '$Space' $Op refs: $($Target -join ', ')"
$backrefDiffs | ForEach-Object { Write-Output "  backref $_" }
Write-Output (Write-ArcaContract @{
    'Run mode'='single'; 'Spaces touched'=$Space; 'Target'=($Target -join ', ')
    'Files touched'=(($touched | Select-Object -Unique) -join ', ')
    'Skill chain'='arca-space-route -> arca-regen -> arca-lint'
    'Next safe action'='arca-regen to normalize rollup; arca-lint to verify bidirectional (A3)'
})
