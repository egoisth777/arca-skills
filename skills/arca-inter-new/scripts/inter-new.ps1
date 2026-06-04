# arca-inter-new — scaffold store/i/<ext>/<name>[.<flavor>].md mirroring a raw 1:1 (A6).
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Raw,     # path under store/r/ (e.g. r/doc/foo.pdf or doc/foo.pdf)
    [string]$Flavor,
    [string]$Title,
    [string]$Space,
    [string]$Root,
    [string]$Ts,
    [switch]$Force
)
. "$PSScriptRoot/_common.ps1"

$roots = Get-ArcaRoots -Root $Root
$store = $roots.Store
$stamp = Get-ArcaStamp $Ts
$id    = Get-ArcaId $Ts

# normalize raw path → relative-under-r and absolute
$rawRel = $Raw -replace '\\','/'
$rawRel = $rawRel -replace '^/?store/',''      # strip leading store/
$rawRel = $rawRel -replace '^r/',''            # strip leading r/
$rawAbs = Join-Path $store ("r/$rawRel")

# bucket = first path segment under r/  (the <ext> grouping, file-type bucket I5)
$bucket = ($rawRel -split '/')[0]

# AQ7 seam: ingest owns these buckets
$ingestOwned = @('exchg','account','secret','task','people')
if ($ingestOwned -contains $bucket) {
    Write-Output "BLOCKED '$bucket' inters are owned by the ingest skill (AQ7). Use the ingest skill, not arca-inter-new."
    Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Blocked items'="ingest-owned bucket '$bucket'" }); exit 2
}

# map bucket → inter-<kind> + sticker (knowledge inters)
$kindMap = @{ doc='doc'; paper='paper'; book='book'; media='media'; img='media'; video='media';
              repo='repo'; api='api'; course='course' }
$stickerMap = @{ doc='LiFileText'; paper='LiFileText'; book='LiBook'; media='LiFileVideo';
                 repo='LiGitBranch'; api='LiPlug'; course='LiGraduationCap' }
$kind = $kindMap[$bucket]
if (-not $kind) { $kind = 'doc' }   # default generic digest
$sticker = $stickerMap[$kind]; if (-not $sticker) { $sticker = 'LiFileText' }

# A6: raw must exist
if (-not (Test-Path $rawAbs) -and -not $Force) {
    Write-Output "BLOCKED raw missing at store/r/$rawRel — land it via the ingest skill first (AQ6/c)"
    Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Blocked items'="raw store/r/$rawRel" }); exit 2
}

# inter name = raw stem (+ optional flavor); inter dir mirrors bucket
$stem = [System.IO.Path]::GetFileNameWithoutExtension(($rawRel -split '/')[-1])
$interName = if ($Flavor) { "$stem.$Flavor" } else { $stem }
$interDir  = Join-Path $store "i/$bucket"
$dest      = Join-Path $interDir "$interName.md"

if ((Test-Path $dest) -and -not $Force) {
    Write-Output "BLOCKED inter already exists: $dest (use -Force or a -Flavor)"
    Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Blocked items'=$dest }); exit 2
}

if (-not $Title) { $Title = "TODO: digest of $stem" }
$rawLink = "r/$rawRel"
New-ArcaParentDir $dest
$tplDir = Get-ArcaTemplateDir
$content = Expand-ArcaTemplate -Path (Join-Path $tplDir 'inter.md.tpl') -Vars @{
    KIND=$kind; ID=$id; NAME=$interName; STICKER=$sticker; STAMP=$stamp
    SPACE=$Space; RAWLINK=$rawLink; TITLE=$Title; RAWREL="r/$rawRel"
}
Set-Content -LiteralPath $dest -Value $content -Encoding UTF8
$touched = @($dest -replace '\\','/')

$routeScript = Join-Path (Split-Path $PSScriptRoot -Parent) '..' 'arca-space-route/scripts/space-route.ps1'
if ($Space -and (Test-Path $routeScript)) {
    & pwsh -NoProfile -File $routeScript -Space $Space -Op '+' -Target $interName -Root $Root -Ts $Ts | Out-Null
}

Write-Output "created: $dest  (fileClass inter-$kind, mirrors r/$rawRel)"
Write-Output (Write-ArcaContract @{
    'Run mode'='single'; 'Target'=$interName; 'Spaces touched'=$(if($Space){$Space}else{'—'})
    'Files touched'=($touched -join ', ')
    'Skill chain'='arca-inter-new' + $(if($Space){' -> arca-space-route'}else{''})
    'Next safe action'='author # digest body; arca-lint'
})
