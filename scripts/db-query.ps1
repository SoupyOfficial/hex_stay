Param(
  [Parameter(Mandatory)][string]$Sql,
  [string]$Service = 'postgres',
  [string]$Username = 'hexstay',
  [string]$Database = 'hexstay'
)

$ErrorActionPreference = 'Stop'

${opsDir} = Join-Path (Join-Path $PSScriptRoot '..') 'ops'
Push-Location ${opsDir}
try {
  docker compose exec -T $Service psql -U $Username -d $Database -v ON_ERROR_STOP=1 -c "$Sql"
}
finally {
  Pop-Location
}
