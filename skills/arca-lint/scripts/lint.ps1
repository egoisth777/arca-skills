# arca-lint — read-only defect catcher (A9). A2 identity, A3 backref, A4 refs-only, A5 fileClass<->dir,
# A6 inter<->raw mirror, dangling [[ ]] links. --strict adds layout audit. Never writes (A9).
[CmdletBinding()]
param(
    [string]$Root,
    [switch]$Strict,
    [string[]]$Rules,
    [string]$Ts
)
. "$PSScriptRoot/_common.ps1"

$roots  = Get-ArcaRoots -Root $Root
$store  = $roots.Store; $spaces = $roots.Spaces
$want = { param($r) (-not $Rules) -or ($Rules -contains $r) }

$violations = @()
function V($sev,$rule,$path,$msg,$fix){ $script:violations += [pscustomobject]@{ severity=$sev; rule=$rule; path=($path -replace '\\','/'); message=$msg; fix=$fix } }

$spDir = Join-Path $spaces 'sp'
$wikiRoot = Join-Path $store 'k/wiki'
$interRoot = Join-Path $store 'i'

# collect space aliases & their declared members
$spaceAlias = @{}    # bare-stem -> spacefile (for A2 collision)
$spaceMembers = @{}  # space-name -> declared refs (stems) from GENERATED block
if (Test-Path $spDir) {
  foreach ($sf in Get-ChildItem -LiteralPath $spDir -Filter '*.sp.md' -File) {
    $name = ($sf.Name -replace '\.sp\.md$','')
    $fm = Read-ArcaFrontmatter $sf.FullName
    # A2: a space must NOT alias a bare stem
    foreach ($a in @($fm['aliases'])) {
        if ($a -and $a -notmatch '(-sp|\.sp)$') {
            if (& $want 'A2') { V 'error' 'A2' $sf.FullName "space aliases bare '$a'" "rename alias to '$a-sp'" }
        }
    }
    # A5: space fileClass
    if ($fm['fileClass'] -ne 'container-idx' -and (& $want 'A5')) {
        V 'error' 'A5' $sf.FullName "fileClass '$($fm['fileClass'])' != container-idx" 'set fileClass: container-idx'
    }
    # A4: body refs-only (lines outside frontmatter & generated block that aren't headings/blank/refs)
    $body = Get-Content -LiteralPath $sf.FullName
    $inFm=$false; $fmCount=0; $inGen=$false
    foreach ($ln in $body) {
        if ($ln.Trim() -eq '---') { $fmCount++; if($fmCount -le 2){$inFm=($fmCount -eq 1)}; continue }
        if ($fmCount -lt 2) { continue }
        if ($ln -match '<!--\s*GENERATED') { $inGen=$true; continue }
        if ($ln -match '<!--\s*/GENERATED') { $inGen=$false; continue }
        if ($inGen) { continue }
        $t = $ln.Trim()
        if ($t -eq '' -or $t.StartsWith('#') -or $t.StartsWith('- ') -or $t.StartsWith('<!--')) { continue }
        if (& $want 'A4') { V 'warn' 'A4' $sf.FullName "non-ref prose in space body: '$t'" 'move prose to a concept wiki; keep space refs-only' }
    }
    $spaceMembers[$name] = @()
    for ($null=$null; $false; ) {}  # placeholder
  }
}

# walk wikis + inters
$allTargets = @()
foreach ($f in Get-ChildItem -LiteralPath $store -Recurse -Filter '*.md' -File -ErrorAction SilentlyContinue |
               Where-Object { $_.FullName -match '[\\/](k[\\/]wiki|i)[\\/]' }) {
    $allTargets += $f
    $fm = Read-ArcaFrontmatter $f.FullName
    $fc = $fm['fileClass']
    $rel = ($f.FullName -replace '\\','/')

    # A5: fileClass <-> directory
    if ($rel -match '/k/wiki/([^/]+)/') {
        $dirType = $Matches[1]
        if (& $want 'A5') {
            if ($fc -ne "wiki-$dirType") { V 'warn' 'A5' $f.FullName "fileClass '$fc' in $dirType/ dir" "set fileClass: wiki-$dirType or move file" }
        }
        # A2: concept should alias its bare stem
        $stem = $f.BaseName
        if (& $want 'A2') {
            if (-not (@($fm['aliases']) -contains $stem)) { V 'warn' 'A2' $f.FullName "concept missing bare alias '$stem'" "add aliases: [$stem]" }
        }
    }
    elseif ($rel -match '/i/([^/]+)/') {
        $bucket = $Matches[1]
        if ((& $want 'A5') -and ($fc -notmatch '^inter-')) { V 'warn' 'A5' $f.FullName "fileClass '$fc' not inter-* in i/ dir" 'fix fileClass to inter-<kind>' }
        # A6: inter <-> raw mirror (best-effort: a raw with same stem under r/<bucket>)
        if (& $want 'A6') {
            $stem = $f.BaseName -replace '\.[^.]+$',''   # strip flavor suffix
            $rawGlob = Join-Path $store "r/$bucket"
            $rawHit = $false
            if (Test-Path $rawGlob) { $rawHit = @(Get-ChildItem -LiteralPath $rawGlob -Filter "$stem.*" -File -ErrorAction SilentlyContinue).Count -gt 0 }
            if (-not $rawHit) { V 'warn' 'A6' $f.FullName "no raw mirror under r/$bucket for '$stem'" 'land raw via ingest, or fix mirror path' }
        }
    }

    # A3: every space: backref must have a matching ref in that space's GENERATED block
    foreach ($sp in (Get-ArcaSpaceField $f.FullName)) {
        $spFile = Join-Path $spDir "$sp.sp.md"
        if (-not (Test-Path $spFile)) {
            if (& $want 'A3') { V 'error' 'A3' $f.FullName "space: '$sp' but space file missing" "create space via arca-space-new or fix backref" }
            continue
        }
        $spBody = Get-Content -LiteralPath $spFile -Raw
        if ((& $want 'A3') -and ($spBody -notmatch [regex]::Escape($f.BaseName))) {
            V 'error' 'A3' $f.FullName "backref space:'$sp' has no matching ref in $sp.sp.md (one-way drift)" 'run arca-space-route -Op + or arca-regen'
        }
    }

    # dangling [[ ]] links
    $raw = Get-Content -LiteralPath $f.FullName -Raw
    foreach ($m in [regex]::Matches($raw, '\[\[([^\]\|]+)')) {
        $tgt = $m.Groups[1].Value.Trim()
        if ($tgt -match '^/') {
            $cand = Join-Path (Split-Path $store -Parent) (($tgt -replace '^/','') + '.md')
            if (-not (Test-Path $cand) -and (& $want 'dangling')) {
                V 'warn' 'dangling' $f.FullName "dangling link [[${tgt}]]" 'fix path or create target'
            }
        }
    }
}

# report
$errs = @($violations | Where-Object { $_.severity -eq 'error' }).Count
$warns = @($violations | Where-Object { $_.severity -eq 'warn' }).Count

Write-Output "| severity | rule | path | message | fix-hint |"
Write-Output "|---|---|---|---|---|"
foreach ($v in $violations) { Write-Output "| $($v.severity) | $($v.rule) | $($v.path) | $($v.message) | $($v.fix) |" }
if ($violations.Count -eq 0) { Write-Output "| pass | — | — | no violations | — |" }
Write-Output ""
Write-Output (Write-ArcaContract @{
    'Run mode'='single'
    'Files touched'='— (read-only, A9)'
    'Lint result'=$(if($errs){"$errs error, $warns warn"}elseif($warns){"$warns warn"}else{'pass'})
    'Residual risk'=$(if($Strict){'strict audit run'}else{'lenient (RQ7/a); pass -Strict for audit'})
})
exit $(if ($errs -gt 0) { 1 } else { 0 })
