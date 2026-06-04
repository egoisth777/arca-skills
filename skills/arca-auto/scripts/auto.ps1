# arca-auto — orchestrator. INIT->CLASSIFY->EVIDENCE->ROUTE->EXECUTE->VERIFY->REPORT.
# Stops on ambiguity (HUMAN_DECISION_REQUIRED) or missing artifact (BLOCKED). Delegates to arca-* scripts.
[CmdletBinding()]
param(
    [string]$Intent,
    [ValidateSet('next-write','space-routed','user-intervention')][string]$Until = 'user-intervention',
    [string]$Root,
    [string]$Ts
)
. "$PSScriptRoot/_common.ps1"

$skills = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent   # .../skills
function Skill($name,$verb){ Join-Path $skills "$name/scripts/$verb.ps1" }

# INIT
Write-Output "== arca-auto =="
Write-Output "Intent: $Intent"

# CLASSIFY — run route (read-only)
$routeOut = & pwsh -NoProfile -File (Skill 'arca-route' 'route') -Root $Root 2>&1 | Out-String
Write-Output $routeOut

# ROUTE — arca-auto does NOT guess the artifact to write. It classifies from intent keywords
# and stops for a human decision when ambiguous (A12 / stop-on-ambiguity).
$branch = 'STOP'
$lc = ($Intent ?? '').ToLower()
if     ($lc -match 'new space|make a space|create space')      { $branch = 'A' }
elseif ($lc -match 'verify|lint|check|audit')                  { $branch = 'G' }
elseif ($lc -match 'regen|rollup|rebuild')                     { $branch = 'F' }
elseif ($lc -match 'rewrite|redesign|scrap|merge spaces')      { $branch = 'STOP-SCOPE' }

switch ($branch) {
    'F' { $o = & pwsh -NoProfile -File (Skill 'arca-regen' 'regen') -Root $Root 2>&1 | Out-String; Write-Output $o }
    'G' { $o = & pwsh -NoProfile -File (Skill 'arca-lint' 'lint') -Root $Root -Strict 2>&1 | Out-String; Write-Output $o }
    'STOP-SCOPE' {
        Write-Output "HUMAN_DECISION_REQUIRED intent contains scope-changing words"
        Write-Output (Write-ArcaContract @{ 'Run mode'='auto'; 'Classification'='STOP-SCOPE'; 'Human decisions required'='scope/redesign needs a human call' })
        exit 0
    }
    default {
        Write-Output "HUMAN_DECISION_REQUIRED arca-auto will not infer which artifact to create."
        Write-Output "  Provide an explicit op: arca-space-new / arca-wiki-new / arca-inter-new / arca-space-route."
        Write-Output (Write-ArcaContract @{
            'Run mode'='auto'; 'Classification'='STOP'
            'Human decisions required'='which artifact? (space|wiki|inter|route) — run that skill directly'
            'Next safe action'='invoke the specific arca-* write skill with explicit -Name'
        })
        exit 0
    }
}

# auto only safely auto-runs read/regen/lint branches; all writes need explicit skill invocation.
Write-Output (Write-ArcaContract @{
    'Run mode'='auto'; 'Classification'=$branch
    'Skill chain'="arca-route -> $(if($branch -eq 'F'){'arca-regen'}else{'arca-lint'})"
    'Next safe action'='review output; invoke a write skill explicitly if a new artifact is needed'
})
