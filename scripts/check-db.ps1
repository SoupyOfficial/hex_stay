Param(
  [string]$ComposeDir = "$PSScriptRoot/../ops",
  [string]$DbService = "postgres",
  [string]$DbUser = "hexstay",
  [string]$DbName = "hexstay"
)

# Normalize ComposeDir to full path
$ComposeDir = [System.IO.Path]::GetFullPath($ComposeDir)

Write-Host "Compose directory: $ComposeDir"
if (-not (Test-Path $ComposeDir)) {
  Write-Error "Compose directory not found: $ComposeDir"
  exit 1
}

Push-Location $ComposeDir
try {
  Write-Host "Checking docker compose project status..." -ForegroundColor Cyan
  docker compose ps | Out-Host

  $Q1 = "SELECT extname FROM pg_extension WHERE extname IN ('btree_gist','citext','pg_partman') ORDER BY 1;"
  $Q2 = "SELECT parent_table, control, partition_type, premake FROM partman.part_config WHERE parent_table = 'public.booking_nights';"
  $Q3 = "SELECT to_regclass('public.booking_nights_p' || to_char(date_trunc('month', current_date), 'YYYYMMDD')) AS current_partition;"

  $queries = @(
    @{ title = 'Extensions present'; sql = $Q1 },
    @{ title = 'pg_partman parent configuration'; sql = $Q2 },
    @{ title = 'Current month partition exists'; sql = $Q3 }
  )

  foreach ($q in $queries) {
    Write-Host "`n==> $($q.title)" -ForegroundColor Green
    Write-Host "SQL: $($q.sql)" -ForegroundColor DarkGray
    docker compose exec -T $DbService psql -U $DbUser -d $DbName -c $q.sql | Out-Host
  }
}
finally {
  Pop-Location
}
