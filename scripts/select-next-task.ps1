<#
.SYNOPSIS
  Selects the next task to work on from docs/tasks.yaml using the SOP scoring formula and optionally generates a plan file.

.PARAMETER TasksPath
  Path to tasks YAML/JSON (default: ../docs/tasks.yaml)

.PARAMETER Top
  How many top candidates to print (default: 3)

.PARAMETER CreatePlan
  If set, generates docs/plans/{id}.md from the template when missing.

.EXAMPLE
  pwsh ./scripts/select-next-task.ps1 -Top 5 -CreatePlan
#>
[CmdletBinding()]
param(
  [string]$TasksPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'docs' 'tasks.yaml'),
  [int]$Top = 3,
  [switch]$CreatePlan
)

function Read-Tasks {
  param([string]$Path)
  if (-not (Test-Path -LiteralPath $Path)) {
    throw "Tasks file not found: $Path"
  }
  $raw = Get-Content -LiteralPath $Path -Raw
  $tasks = $null
  # Try JSON first (our YAML is JSON-compatible)
  try {
    $tasks = $raw | ConvertFrom-Json -ErrorAction Stop
  } catch {
    # Fallback to ConvertFrom-Yaml if available (PowerShell 7+)
    $yamlCmd = Get-Command -Name ConvertFrom-Yaml -ErrorAction SilentlyContinue
    if ($yamlCmd) {
      $tasks = $raw | ConvertFrom-Yaml
    } else {
      throw "Neither JSON parsing nor ConvertFrom-Yaml is available. Ensure tasks are JSON-compatible or install PowerShell 7 with ConvertFrom-Yaml."
    }
  }
  if ($null -eq $tasks) {
    throw "Failed to parse tasks from $Path"
  }
  if ($tasks -isnot [System.Collections.IEnumerable]) { $tasks = @($tasks) }
  return $tasks
}

function Get-Score {
  param($Task)
  $impact = if ($null -ne $Task.impact) { [double]$Task.impact } else { 1.0 }
  $urgency = if ($null -ne $Task.urgency) { [double]$Task.urgency } else { 1.0 }
  $risk = if ($null -ne $Task.risk) { [double]$Task.risk } else { 3.0 }
  $effort = if ($null -ne $Task.effort) { [double]$Task.effort } else { 3.0 }
  $bonus = if ($Task.type -in @('security','perf')) { 1.0 } else { 0.0 }
  $score = 0.4*$impact + 0.2*$urgency - 0.2*$risk - 0.1*$effort + 0.1*$bonus
  return [math]::Round($score, 3)
}

function Test-DepsDone {
  param($Task, $StatusMap)
  if ($null -eq $Task.deps -or $Task.deps.Count -eq 0) { return $true }
  foreach ($dep in $Task.deps) {
    if (-not $StatusMap.ContainsKey($dep)) { return $false }
    if ($StatusMap[$dep] -ne 'done') { return $false }
  }
  return $true
}

function Ensure-Plan {
  param($Task)
  $repoRoot = Split-Path -Parent $PSScriptRoot
  $plansDir = Join-Path $repoRoot 'docs' 'plans'
  if (-not (Test-Path -LiteralPath $plansDir)) {
    New-Item -Path $plansDir -ItemType Directory | Out-Null
  }
  $planPath = Join-Path $plansDir ("{0}.md" -f $Task.id)
  if (Test-Path -LiteralPath $planPath) {
    Write-Host "Plan already exists: $planPath" -ForegroundColor Yellow
    return $planPath
  }
  $templatePath = Join-Path $plansDir '_template.md'
  $template = if (Test-Path -LiteralPath $templatePath) {
    Get-Content -LiteralPath $templatePath -Raw
  } else {
    @"
# Plan: {{id}} — {{title}}

- Area: {{area}}
- Date: {{date}}
- Status: planned
- Owner: <owner>

## Context

## Contract deltas

## Risks and rollback

## Test plan

## Observability

## Definition of Done

## Implementation notes
"@
  }
  $today = (Get-Date).ToString('yyyy-MM-dd')
  # Use literal replacements to avoid regex escaping in output
  $filled = $template.Replace('{{id}}', [string]$Task.id)
  $filled = $filled.Replace('{{title}}', [string]$Task.title)
  $filled = $filled.Replace('{{area}}', [string]$Task.area)
  $filled = $filled.Replace('{{date}}', [string]$today)
  Set-Content -LiteralPath $planPath -Value $filled -NoNewline
  Write-Host "Created plan: $planPath" -ForegroundColor Green
  return $planPath
}

try {
  $tasks = Read-Tasks -Path $TasksPath
} catch {
  Write-Error $_
  exit 1
}

$statusMap = @{}
foreach ($t in $tasks) { if ($t.id) { $statusMap[$t.id] = $t.status } }

$candidates = @()
foreach ($t in $tasks) {
  if ($t.status -eq 'todo') { $candidates += $t; continue }
  if ($t.status -eq 'blocked' -and (Test-DepsDone -Task $t -StatusMap $statusMap)) { $candidates += $t }
}

if ($candidates.Count -eq 0) {
  Write-Host "No eligible candidates found in $TasksPath" -ForegroundColor Yellow
  exit 0
}

# Attach score property
foreach ($t in $candidates) { $t | Add-Member -NotePropertyName score -NotePropertyValue (Get-Score -Task $t) -Force }

$ordered = $candidates | Sort-Object @{Expression='score';Descending=$true}, @{Expression='effort';Ascending=$true}
$topCandidates = $ordered | Select-Object -First $Top

Write-Host "Top $($topCandidates.Count) candidate(s):" -ForegroundColor Cyan
$topCandidates | Select-Object @{Name='score';Expression={$_.score}}, id, title, type, impact, urgency, risk, effort, status | Format-Table -AutoSize

$pick = $ordered | Select-Object -First 1
Write-Host "\nPick: $($pick.id) — $($pick.title) (score $($pick.score))" -ForegroundColor Magenta

if ($CreatePlan) {
  Ensure-Plan -Task $pick | Out-Null
}
