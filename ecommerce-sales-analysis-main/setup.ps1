# setup.ps1 - unzips the Olist dataset, creates the "olist" database, builds the tables and loads the data.
# Run it from this folder:  powershell -ExecutionPolicy Bypass -File .\setup.ps1
# Your PostgreSQL password is asked for once, kept only in this window's memory, and cleared at the end.

$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

# 1. Find psql (the PostgreSQL command-line tool)
$psql = Get-ChildItem 'C:\Program Files\PostgreSQL\*\bin\psql.exe' -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
if (-not $psql) { throw 'psql.exe not found. Is PostgreSQL installed?' }
Write-Host "Using $psql"

# 2. Unzip the Kaggle download into data\raw (skipped if the CSVs are already there)
if (-not (Test-Path 'data\raw\olist_orders_dataset.csv')) {
    $zip = Get-ChildItem "$env:USERPROFILE\Downloads" -Filter '*.zip' |
           Where-Object { $_.Name -match 'brazilian|olist|archive' } |
           Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $zip) { throw 'Dataset zip not found in Downloads. Download it from Kaggle first.' }
    Write-Host "Unzipping $($zip.Name)..."
    Expand-Archive -Path $zip.FullName -DestinationPath 'data\raw' -Force
}
$csvs = (Get-ChildItem 'data\raw' -Filter '*.csv').Count
Write-Host "$csvs CSV files in data\raw"
if ($csvs -lt 9) { throw "Expected 9 CSV files, found $csvs." }

# 3. Ask for the password you chose in the installer
$secure = Read-Host 'PostgreSQL password for user "postgres"' -AsSecureString
$env:PGPASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
    [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
$env:PGCLIENTENCODING = 'UTF8'
$common = @('-U', 'postgres', '-h', 'localhost', '-v', 'ON_ERROR_STOP=1')

try {
    # 4. Create the database (only if it doesn't exist yet)
    $exists = & $psql @common -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname = 'olist'"
    if ($LASTEXITCODE -ne 0) { throw 'Could not connect. Check the password and that PostgreSQL is running.' }
    if ($exists -ne '1') { & $psql @common -d postgres -c 'CREATE DATABASE olist' | Out-Null; Write-Host 'Created database olist' }

    # 5. Build tables, load data, check counts
    foreach ($f in 'sql\01_create_tables.sql', 'sql\02_load_data.sql', 'sql\03_check_counts.sql') {
        Write-Host "`n=== $f ==="
        & $psql @common -d olist -f $f
        if ($LASTEXITCODE -ne 0) { throw "$f failed" }
    }
    Write-Host "`nDone. The olist database is ready."
}
finally {
    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
}
