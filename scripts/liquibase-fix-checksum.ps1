Param(
    [string]$Id = '0001-core',
    [string]$Author = 'hexstay',
    [string]$NewChecksum = '9:4fefa0327f9893ea952295d0866a0f14'
)

$ErrorActionPreference = 'Stop'

function Invoke-PsqlCommand {
    param(
        [Parameter(Mandatory)][string]$Sql
    )
    docker compose exec -T postgres psql -U hexstay -d hexstay -v ON_ERROR_STOP=1 -c "$Sql"
}

Push-Location "$PSScriptRoot\..\ops"
try {
    Write-Host "Querying current checksum for id='$Id', author='$Author'..." -ForegroundColor Cyan
    $select = @"
SELECT id, author, filename, md5sum, checksum
FROM databasechangelog
WHERE id = '$Id' AND author = '$Author';
"@
    Invoke-PsqlCommand -Sql $select

    Write-Host "Updating md5sum to '$NewChecksum'..." -ForegroundColor Yellow
    $update = @"
UPDATE databasechangelog
SET md5sum = '$NewChecksum'
WHERE id = '$Id' AND author = '$Author';
"@
    Invoke-PsqlCommand -Sql $update

    Write-Host "Verifying updated checksum..." -ForegroundColor Cyan
    Invoke-PsqlCommand -Sql $select
}
finally {
    Pop-Location
}

Write-Host "Done." -ForegroundColor Green
 
