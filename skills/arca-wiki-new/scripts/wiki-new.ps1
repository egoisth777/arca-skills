# arca-wiki-new — scaffold store/k/wiki/<type>/<name>.md (wiki-<type>, concept owns bare name A2).
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Name,
    [Parameter(Mandatory)][ValidateSet('what','how','synth','why','comp','prob','instance')][string]$Type,
    [string]$Title,
    [string]$Space,
    [string]$Root,
    [string]$Ts,
    [switch]$Force
)
. "$PSScriptRoot/_common.ps1"

$roots = Get-ArcaRoots -Root $Root
$store = $roots.Store; $spaces = $roots.Spaces
$stamp = Get-ArcaStamp $Ts
$id    = Get-ArcaId $Ts
if (-not $Title) { $Title = "TODO: define $Name" }

$dir  = Join-Path $store "k/wiki/$Type"
$dest = Join-Path $dir "$Name.md"

if (-not (Test-Path $dir)) {
    Write-Output "BLOCKED target dir absent: $dir (layout drift, A5)"
    Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Blocked items'=$dir }); exit 2
}
if ((Test-Path $dest) -and -not $Force) {
    Write-Output "BLOCKED wiki '$Name' already exists at $dest (use -Force)"
    Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Blocked items'=$dest }); exit 2
}

# A2: bare name must not be claimed by a space alias
$spDir = Join-Path $spaces 'sp'
if (Test-Path $spDir) {
    foreach ($f in Get-ChildItem -LiteralPath $spDir -Filter '*.sp.md' -File) {
        $al = (Read-ArcaFrontmatter $f.FullName)['aliases']
        if ($al -and (@($al) -contains $Name)) {
            Write-Output "BLOCKED A2 identity: space $($f.Name) aliases bare '$Name'"
            Write-Output (Write-ArcaContract @{ 'Run mode'='single'; 'Blocked items'="A2 collision '$Name'" }); exit 2
        }
    }
}

$tplDir = Get-ArcaTemplateDir
$content = Expand-ArcaTemplate -Path (Join-Path $tplDir "$Type.md.tpl") -Vars @{
    ID=$id; NAME=$Name; STAMP=$stamp; SPACE=$Space; TITLE=$Title
}
Set-Content -LiteralPath $dest -Value $content -Encoding UTF8
$touched = @($dest -replace '\\','/')

# route into space (sets backref both ways) if -Space given
$routeScript = Join-Path (Split-Path $PSScriptRoot -Parent) '..' 'arca-space-route/scripts/space-route.ps1'
if ($Space -and (Test-Path $routeScript)) {
    & pwsh -NoProfile -File $routeScript -Space $Space -Op '+' -Target $Name -Root $Root -Ts $Ts | Out-Null
}

Write-Output "created: $dest  (fileClass wiki-$Type, alias '$Name')"
Write-Output (Write-ArcaContract @{
    'Run mode'='single'; 'Target'=$Name; 'Spaces touched'=$(if($Space){$Space}else{'—'})
    'Files touched'=($touched -join ', ')
    'Skill chain'='arca-wiki-new' + $(if($Space){' -> arca-space-route'}else{''})
    'Next safe action'='author # def/# flow body; arca-lint'
})
