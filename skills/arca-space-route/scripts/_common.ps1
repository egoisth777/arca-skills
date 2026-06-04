# _common.ps1 — shared engine for all arca-* skills (canonical copy; mirrored into each skill dir).
# pwsh primary (A11). Dot-source from a skill script:  . "$PSScriptRoot/_common.ps1"
# No external modules. All functions prefixed Arca- / *-Arca* to avoid collision.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# --- root resolution (AQ5/a: filesystem is the index; no INDEX.md) ----------------
# Precedence: explicit -Root arg → env ARCA_STORE_ROOT/ARCA_SPACES_ROOT → ARCA_BRAIN_ROOT
#             → cwd ancestor walk for a dir containing BOTH store/ and spaces/.
function Get-ArcaRoots {
    param([string]$Root)

    if ($Root) {
        $r = (Resolve-Path -LiteralPath $Root).Path
        # $Root may be a brain root (has store/+spaces/) or be ignored if env set below.
        if ((Test-Path (Join-Path $r 'store')) -and (Test-Path (Join-Path $r 'spaces'))) {
            return @{ Store = (Join-Path $r 'store'); Spaces = (Join-Path $r 'spaces') }
        }
    }

    $store  = $env:ARCA_STORE_ROOT
    $spaces = $env:ARCA_SPACES_ROOT
    if ($store -and $spaces) {
        return @{ Store = (Resolve-Path -LiteralPath $store).Path; Spaces = (Resolve-Path -LiteralPath $spaces).Path }
    }

    if ($env:ARCA_BRAIN_ROOT) {
        $b = (Resolve-Path -LiteralPath $env:ARCA_BRAIN_ROOT).Path
        return @{ Store = (Join-Path $b 'store'); Spaces = (Join-Path $b 'spaces') }
    }

    # cwd ancestor walk
    $dir = (Get-Location).Path
    while ($dir) {
        if ((Test-Path (Join-Path $dir 'store')) -and (Test-Path (Join-Path $dir 'spaces'))) {
            return @{ Store = (Join-Path $dir 'store'); Spaces = (Join-Path $dir 'spaces') }
        }
        $parent = Split-Path $dir -Parent
        if ($parent -eq $dir) { break }
        $dir = $parent
    }
    throw "BLOCKED: cannot resolve store+spaces roots. Set -Root <brain>, or ARCA_STORE_ROOT + ARCA_SPACES_ROOT, or run from inside a brain tree."
}

# --- timestamps (RQ3 pattern: -Ts override else Get-Date) -------------------------
function Get-ArcaStamp {
    param([string]$Ts)
    if ($Ts) { return $Ts }
    return (Get-Date -Format 'yyyy-MM-dd-HH:mm:ss')
}
function Get-ArcaId {
    param([string]$Ts)
    if ($Ts) {
        # accept either an ISO stamp 'yyyy-MM-dd-HH:mm:ss' or a raw 14-digit id
        if ($Ts -match '^\d{14}$') { return $Ts }
        $digits = ($Ts -replace '[^0-9]', '')
        if ($digits.Length -ge 14) { return $digits.Substring(0, 14) }
    }
    return (Get-Date -Format 'yyyyMMddHHmmss')
}

# --- template expansion ({{KEY}} → value) -----------------------------------------
function Expand-ArcaTemplate {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][hashtable]$Vars
    )
    $text = Get-Content -LiteralPath $Path -Raw
    foreach ($k in $Vars.Keys) {
        $text = $text -replace [regex]::Escape("{{$k}}"), [string]$Vars[$k]
    }
    return $text
}

# --- frontmatter read (minimal YAML: scalars, inline [a,b] lists, block lists) -----
function Read-ArcaFrontmatter {
    param([Parameter(Mandatory)][string]$Path)
    $lines = Get-Content -LiteralPath $Path
    if ($lines.Count -lt 1 -or $lines[0].Trim() -ne '---') { return @{} }
    $fm = @{}
    $i = 1
    $curKey = $null
    while ($i -lt $lines.Count -and $lines[$i].Trim() -ne '---') {
        $line = $lines[$i]
        if ($line -match '^\s+-\s+(.*)$' -and $curKey) {
            if ($fm[$curKey] -isnot [System.Collections.ArrayList]) { $fm[$curKey] = [System.Collections.ArrayList]::new() }
            [void]$fm[$curKey].Add($Matches[1].Trim().Trim('"'))
        }
        elseif ($line -match '^([A-Za-z0-9_-]+):\s*(.*)$') {
            $curKey = $Matches[1]
            $val = $Matches[2].Trim()
            if ($val -eq '') { $fm[$curKey] = '' }
            elseif ($val -match '^\[(.*)\]$') {
                $items = $Matches[1].Split(',') | ForEach-Object { $_.Trim().Trim('"') } | Where-Object { $_ -ne '' }
                $fm[$curKey] = @($items)
            }
            else { $fm[$curKey] = $val.Trim('"') }
        }
        $i++
    }
    return $fm
}

# --- frontmatter scalar set (bumps time-modified; in-place line rewrite) -----------
function Set-ArcaFrontmatterValue {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$Value,
        [string]$Ts
    )
    $lines = [System.Collections.ArrayList]@(Get-Content -LiteralPath $Path)
    $stamp = Get-ArcaStamp $Ts
    $inFm = $false; $fmEnd = -1; $keyIdx = -1; $tmIdx = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i].Trim() -eq '---') {
            if (-not $inFm) { $inFm = $true; continue }
            else { $fmEnd = $i; break }
        }
        if ($inFm -and $lines[$i] -match "^$([regex]::Escape($Key)):") { $keyIdx = $i }
        if ($inFm -and $lines[$i] -match '^time-modified:') { $tmIdx = $i }
    }
    if ($keyIdx -ge 0) { $lines[$keyIdx] = "${Key}: $Value" }
    elseif ($fmEnd -ge 0) { $lines.Insert($fmEnd, "${Key}: $Value") ; if ($tmIdx -ge $fmEnd) { $tmIdx++ } }
    if ($tmIdx -ge 0) { $lines[$tmIdx] = "time-modified: $stamp" }
    Set-Content -LiteralPath $Path -Value $lines -Encoding UTF8
}

# --- bidirectional backref (A3): maintain space: [ ... ] inline list on a target ----
function Get-ArcaSpaceField {
    param([Parameter(Mandatory)][string]$Path)
    $fm = Read-ArcaFrontmatter $Path
    if (-not $fm.ContainsKey('space')) { return @() }
    $v = $fm['space']
    if ($v -is [string]) { if ($v -eq '') { return @() } else { return @($v) } }
    return @($v)
}
function Set-ArcaSpaceField {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string[]]$Values,
        [string]$Ts
    )
    $clean = @($Values | Where-Object { $_ -ne '' } | Select-Object -Unique)
    $inline = '[' + ($clean -join ', ') + ']'
    Set-ArcaFrontmatterValue -Path $Path -Key 'space' -Value $inline -Ts $Ts
}
function Add-ArcaSpaceBackref {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Space, [string]$Ts)
    $cur = Get-ArcaSpaceField $Path
    if ($cur -contains $Space) { return $false }   # already present, no drift
    Set-ArcaSpaceField -Path $Path -Values (@($cur) + $Space) -Ts $Ts
    return $true
}
function Remove-ArcaSpaceBackref {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Space, [string]$Ts)
    $cur = Get-ArcaSpaceField $Path
    if ($cur -notcontains $Space) { return $false }
    Set-ArcaSpaceField -Path $Path -Values (@($cur | Where-Object { $_ -ne $Space })) -Ts $Ts
    return $true
}

# --- store-relative wikilink target (no extension, leading slash) ------------------
function Get-ArcaWikilink {
    param([Parameter(Mandatory)][string]$AbsPath, [Parameter(Mandatory)][hashtable]$Roots, [string]$Display)
    $store  = $Roots.Store
    $spaces = $Roots.Spaces
    $abs = (Resolve-Path -LiteralPath $AbsPath -ErrorAction SilentlyContinue)
    $p = if ($abs) { $abs.Path } else { $AbsPath }
    $p = $p -replace '\\', '/'
    $rel = $null
    if ($p.StartsWith(($store -replace '\\','/'))) {
        $rel = '/store' + $p.Substring(($store -replace '\\','/').Length)
    } elseif ($p.StartsWith(($spaces -replace '\\','/'))) {
        $rel = '/spaces' + $p.Substring(($spaces -replace '\\','/').Length)
    } else { $rel = $p }
    $rel = $rel -replace '\.md$', ''
    if ($Display) { return "[[$rel|$Display]]" } else { return "[[$rel]]" }
}

# --- uniform output contract (A12) ------------------------------------------------
function Write-ArcaContract {
    param([hashtable]$Fields)
    $order = @('Run mode','Spaces touched','Target','Classification','Skill chain',
               'Files touched','Files generated','Lint result','Regen result',
               'Open questions','Human decisions required','Blocked items','Next safe action','Residual risk')
    $sb = [System.Text.StringBuilder]::new()
    [void]$sb.AppendLine('```contract')
    foreach ($k in $order) {
        if ($Fields.ContainsKey($k)) {
            $v = $Fields[$k]
            if ($v -is [array]) { $v = ($v -join ', ') }
            [void]$sb.AppendLine("${k}: $v")
        }
    }
    [void]$sb.AppendLine('```')
    return $sb.ToString()
}

# --- guard: ensure parent dir exists ----------------------------------------------
function New-ArcaParentDir {
    param([Parameter(Mandatory)][string]$Path)
    $parent = Split-Path -Parent $Path
    if ($parent -and -not (Test-Path $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
}

# --- resolve the dir for this skill's templates (../templates relative to scripts) --
function Get-ArcaTemplateDir {
    return (Join-Path (Split-Path -Parent $PSScriptRoot) 'templates')
}
