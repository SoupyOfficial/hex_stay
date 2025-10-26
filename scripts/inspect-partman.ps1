Param(
  [string]$Service = 'postgres',
  [string]$User = 'hexstay',
  [string]$Db = 'hexstay'
)

${parent} = Join-Path $PSScriptRoot '..'
${opsDir} = Join-Path ${parent} 'ops'
Push-Location ${opsDir}
try {
  Write-Host '== pg_partman version =='
  $sql1 = "SELECT extversion FROM pg_extension WHERE extname='pg_partman';"
  docker compose exec -T $Service psql -U $User -d $Db -c "$sql1"

  Write-Host "`n== partman.create_parent signatures =="
  $sql2 = @"
SELECT proname,
       oidvectortypes(proargtypes) AS argtypes,
       p.proargnames
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname='partman' AND proname='create_parent';
"@
  docker compose exec -T $Service psql -U $User -d $Db -c "$sql2"

  Write-Host "`n== partman.part_config columns =="
  docker compose exec -T $Service psql -U $User -d $Db -c "\d+ partman.part_config"
  
    Write-Host "`n== Test: create_parent monthly range (no-op if exists) =="
    $sql3 = "SELECT partman.create_parent('public.booking_nights','stay_date','1 month','range');"
    docker compose exec -T $Service psql -U $User -d $Db -c "$sql3"
  
    Write-Host "`n== partman.part_config row for booking_nights =="
    $sql4 = "SELECT parent_table, control, partition_interval, partition_type, premake, epoch FROM partman.part_config WHERE parent_table='public.booking_nights';"
    docker compose exec -T $Service psql -U $User -d $Db -c "$sql4"
  
    Write-Host "`n== Run maintenance and check current partition =="
    docker compose exec -T $Service psql -U $User -d $Db -c "SELECT partman.run_maintenance();"
    docker compose exec -T $Service psql -U $User -d $Db -c "SELECT to_regclass('public.booking_nights_p' || to_char(date_trunc(''month'', current_date), 'YYYYMMDD'));"

} finally {
  Pop-Location
}
