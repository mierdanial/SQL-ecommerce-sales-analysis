# run.ps1 - runs one SQL file against the olist database and saves the output.
# Usage:  powershell -ExecutionPolicy Bypass -File .\run.ps1 sql\04_data_quality_checks.sql
# Asks for your PostgreSQL password each time; it is never saved to disk.
param([Parameter(Mandatory)][string]$SqlFile)

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$psql = Get-ChildItem 'C:\Program Files\PostgreSQL\*\bin\psql.exe' |
        Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName

$secure = Read-Host 'PostgreSQL password for user "postgres"' -AsSecureString
$env:PGPASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
$env:PGCLIENTENCODING = 'UTF8'

New-Item -ItemType Directory -Force 'output' | Out-Null
$log = Join-Path 'output' ([IO.Path]::GetFileNameWithoutExtension($SqlFile) + '.txt')
try {
    $out = & $psql -U postgres -h localhost -d olist -v ON_ERROR_STOP=1 -f $SqlFile 2>&1
    $code = $LASTEXITCODE
    $out | ForEach-Object { "$_" } | Out-File -FilePath $log -Encoding utf8   # UTF-8 so it reads normally on GitHub
    $out | ForEach-Object { "$_" }
    if ($code -ne 0) { throw "$SqlFile failed" }
    Write-Host "`nSaved output to $log"
}
finally {
    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
}
