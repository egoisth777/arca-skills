# arca-space-new — scaffold spaces/sp/<name>.sp.md (container-idx, refs-only, -sp alias only, A2/A4).
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Name,
    [Parameter(Mandatory)][string]$Description,
    [string[]]$Refs,
    [string]$Root,
    [string]$Ts,
    [switch]$Force
)
. "$PSScriptRoot/_common.ps1"

$roots  = Get-ArcaRoots -Root $Root
$spaces = $roots.Spaces; $store = $roots.Store
$stamp  = Get-ArcaStamp $Ts
$id     = Get-ArcaId $Ts

$dest = Join-Path $spaces "sp/$Name.sp.md"

# stop: space file exists
if ((Test-Path $dest) -and -not $Force) {
    Write-Output "BLOCKED space '$Name' already exists at $dest (use -Force)"
    Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Blocked items'=$dest }); exit 2
}

# stop: A2 identity — does any wiki/inter own bare <name>? a SPACE may not steal it,
# but if a space file already claims bare alias, that's the very violation we prevent.
$collision = $false
$spDir = Join-Path $spaces 'sp'
if (Test-Path $spDir) {
    foreach ($f in Get-ChildItem -LiteralPath $spDir -Filter '*.sp.md' -File) {
        $al = (Read-ArcaFrontmatter $f.FullName)['aliases']
        if ($al -and (@($al) -contains $Name)) { $collision = $true; break }
    }
}
if ($collision) {
    Write-Output "BLOCKED A2 identity: a space already aliases bare '$Name'"
    Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Blocked items'="A2 alias collision on '$Name'" }); exit 2
}

# build refs block (delegates backref to arca-space-route after creation)
$refsBlock = ''
$touched = @()
New-ArcaParentDir $dest
$tplDir = Get-ArcaTemplateDir
$content = Expand-ArcaTemplate -Path (Join-Path $tplDir 'space.sp.md.tpl') -Vars @{
    ID = $id; NAME = $Name; STAMP = $stamp; DESCRIPTION = $Description; REFS = $refsBlock
}
Set-Content -LiteralPath $dest -Value $content -Encoding UTF8
$touched += ($dest -replace '\\','/')

# seed refs via space-route if given
$routeScript = Join-Path (Split-Path $PSScriptRoot -Parent) '..' 'arca-space-route/scripts/space-route.ps1'
if ($Refs -and (Test-Path $routeScript)) {
    foreach ($r in $Refs) {
        & pwsh -NoProfile -File $routeScript -Space $Name -Op '+' -Target $r -Root $Root -Ts $Ts | Out-Null
    }
}

Write-Output "created: $dest"
Write-Output "aliases: $Name-sp, $Name.sp  (bare '$Name' reserved for concept — A2)"
Write-Output (Write-ArcaContract @{
    'Run mode'='single'; 'Spaces touched'=$Name; 'Target'=$Name
    'Files touched'=($touched -join ', ')
    'Skill chain'='arca-space-new' + $(if($Refs){' -> arca-space-route'}else{''})
    'Next safe action'='route concepts in via arca-space-route; then arca-lint'
})
