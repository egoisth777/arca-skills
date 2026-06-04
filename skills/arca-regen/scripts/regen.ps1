# arca-regen — rebuild GENERATED space ref rollups from target space: backrefs (A8, A10 idempotent).
[CmdletBinding()]
param(
    [string]$Root,
    [ValidateSet('all','space','backref')][string]$Scope = 'all',
    [string]$Ts
)
. "$PSScriptRoot/_common.ps1"

$roots  = Get-ArcaRoots -Root $Root
$store  = $roots.Store; $spaces = $roots.Spaces
$stamp  = Get-ArcaStamp $Ts

$spDir = Join-Path $spaces 'sp'
if (-not (Test-Path $spDir)) {
    Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Regen result'='no spaces dir'; }); exit 0
}

# index: space-name -> [ list of target abs paths whose space: contains it ]
$members = @{}
foreach ($f in Get-ChildItem -LiteralPath $store -Recurse -Filter '*.md' -File -ErrorAction SilentlyContinue |
               Where-Object { $_.FullName -match '[\\/](k[\\/]wiki|i)[\\/]' }) {
    foreach ($sp in (Get-ArcaSpaceField $f.FullName)) {
        if (-not $members.ContainsKey($sp)) { $members[$sp] = @() }
        $members[$sp] += $f.FullName
    }
}

$generated = @()
$rebuilt = 0
foreach ($sf in Get-ChildItem -LiteralPath $spDir -Filter '*.sp.md' -File) {
    $name = ($sf.Name -replace '\.sp\.md$','')
    $targets = @($members[$name]) | Where-Object { $_ } | Sort-Object
    # build deterministic ref block
    $refLines = @()
    foreach ($t in $targets) {
        $stem = [System.IO.Path]::GetFileNameWithoutExtension($t)
        $refLines += "- " + (Get-ArcaWikilink -AbsPath $t -Roots $roots -Display $stem)
    }
    $lines = [System.Collections.ArrayList]@(Get-Content -LiteralPath $sf.FullName)
    $g0=-1;$g1=-1
    for ($i=0;$i -lt $lines.Count;$i++){
        if ($lines[$i] -match '<!--\s*GENERATED: arca refs\s*-->'){$g0=$i}
        elseif ($lines[$i] -match '<!--\s*/GENERATED\s*-->' -and $g0 -ge 0 -and $g1 -lt 0){$g1=$i}
    }
    if ($g0 -lt 0) {
        [void]$lines.Add(''); [void]$lines.Add('<!-- GENERATED: arca refs -->'); $g0=$lines.Count-1
        [void]$lines.Add('<!-- /GENERATED -->'); $g1=$lines.Count-1
    }
    # capture old region for hash-diff
    $old = @(); for($i=$g0+1;$i -lt $g1;$i++){ $old += $lines[$i] }
    # replace region
    for($i=$g1-1;$i -gt $g0;$i--){ $lines.RemoveAt($i) }
    $ins = $g0+1
    foreach ($rl in $refLines) { $lines.Insert($ins, $rl); $ins++ }
    $new = $refLines
    $changed = (($old -join "`n") -ne ($new -join "`n"))
    if ($changed) {
        Set-Content -LiteralPath $sf.FullName -Value $lines -Encoding UTF8
        Set-ArcaFrontmatterValue -Path $sf.FullName -Key 'time-modified' -Value $stamp -Ts $stamp
        $rebuilt++
        $generated += ($sf.FullName -replace '\\','/')
    }
}

Write-Output "regen: $rebuilt space rollup(s) rebuilt"
Write-Output (Write-ArcaContract @{
    'Run mode'='single'
    'Files generated'=($generated -join ', ')
    'Regen result'=$(if($rebuilt -eq 0){'hash-stable (no drift)'}else{"$rebuilt regions rebuilt"})
    'Next safe action'='arca-lint to verify'
})
