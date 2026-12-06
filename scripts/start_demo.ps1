# One-Click Hybrid Local Launcher for Laptop Demo & Viva (Windows)
# Starts PostgreSQL 16 in Docker + FastAPI (Real AI Models) natively in backend\.venv + Flutter Web in Chrome!
#
# Usage:
#   .\scripts\start_demo.ps1              # Starts DB + FastAPI + opens Flutter Web in Chrome
#   .\scripts\start_demo.ps1 -BackendOnly # Starts DB + FastAPI only (skip launching Chrome)

param(
    [switch]$BackendOnly
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepoRoot

Write-Host "=== CattleWeight Hybrid Local Demo Launcher ===" -ForegroundColor Cyan

# 1. Ensure .env exists
if (-not (Test-Path ".env")) {
    Copy-Item ".env.example" ".env"
}

# 2. Auto-fix Chrome-renamed .zip PyTorch checkpoints in models/
Add-Type -AssemblyName System.IO.Compression.FileSystem
Get-ChildItem -Path "models" -Filter "*.zip" -ErrorAction SilentlyContinue | ForEach-Object {
    $zipPath = $_.FullName
    $entries = [System.IO.Compression.ZipFile]::OpenRead($zipPath).Entries | Select-Object -ExpandProperty FullName
    $isPytorchPt = ($entries | Where-Object { $_ -match "data\.pkl$" -or $_ -match "byteorder$" }).Count -gt 0
    if ($isPytorchPt) {
        $ptTarget = [System.IO.Path]::ChangeExtension($zipPath, ".pt")
        Move-Item -Force $zipPath $ptTarget
        Write-Host "[OK] Renamed $($_.Name) -> $(Split-Path -Leaf $ptTarget)" -ForegroundColor Green
    } else {
        Expand-Archive -Path $zipPath -DestinationPath "models" -Force
    }
}

# 3. Database: Use PostgreSQL 16 in Docker if Docker Desktop is running; otherwise fall back cleanly to local SQLite!
$UploadsDir = Join-Path $RepoRoot "uploads"
New-Item -ItemType Directory -Force -Path $UploadsDir | Out-Null

$DockerReady = $false
docker info 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) {
    $DockerReady = $true
}

if ($DockerReady) {
    Write-Host "[1/3] Starting PostgreSQL 16 container on localhost:5432..." -ForegroundColor Cyan
    docker compose stop backend 2>$null | Out-Null
    docker compose up -d db
    $DbUrl = "postgresql+psycopg://cattle:cattle_dev_password@localhost:5432/cattle_weight"
} else {
    $SqliteFile = (Join-Path $UploadsDir "cattle_weight_local.db") -replace "\\", "/"
    $DbUrl = "sqlite:///$SqliteFile"
    Write-Host "[1/3] Docker Desktop is not running — using persistent local SQLite DB ($SqliteFile)" -ForegroundColor Yellow
}

# 4. Ensure Python venv + dependencies exist
$VenvPython = Join-Path $RepoRoot "backend\.venv\Scripts\python.exe"
if (-not (Test-Path $VenvPython)) {
    Write-Host "Creating Python virtual environment in backend\.venv..." -ForegroundColor Cyan
    python -m venv "backend\.venv"
}

$HasTorch = & $VenvPython -c "import importlib.util; print(bool(importlib.util.find_spec('ultralytics') and importlib.util.find_spec('transformers')))" 2>$null
if ($HasTorch -ne "True") {
    Write-Host "Installing backend + CPU ML packages into backend\.venv (one-time setup)..." -ForegroundColor Cyan
    & $VenvPython -m pip install -q -r "backend\requirements.txt"
    & $VenvPython -m pip install -q torch torchvision --index-url https://download.pytorch.org/whl/cpu
    & $VenvPython -m pip install -q ultralytics transformers accelerate
    & $VenvPython -m pip install -q --no-deps -e "backend"
}

# 5. Launch native FastAPI server in a new PowerShell window (listens on 0.0.0.0:8000 for Web + Phone Wi-Fi)
$ModelsDir = Join-Path $RepoRoot "models"
$SamplesDir = Join-Path $RepoRoot "sample_images"

$BackendCmd = @"
`$env:DATABASE_URL = '$DbUrl'
`$env:MODELS_DIR = '$ModelsDir'
`$env:UPLOAD_DIR = '$UploadsDir'
`$env:SAMPLES_DIR = '$SamplesDir'
Set-Location '$RepoRoot'
Write-Host 'Starting FastAPI Backend on http://localhost:8000 (loading YOLOv8 + Depth Pro if models present)...' -ForegroundColor Green
& '$VenvPython' -m uvicorn cattle_weight.api.main:app --host 0.0.0.0 --port 8000
"@

Write-Host "[2/3] Launching FastAPI Backend window on http://localhost:8000..." -ForegroundColor Cyan
Start-Process powershell -ArgumentList "-NoExit", "-Command", $BackendCmd

# Print Wi-Fi LAN IP for optional Android phone testing on same Wi-Fi
$LanIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -match 'Wi-Fi' -and $_.IPAddress -notmatch '^169\.254\.' } | Select-Object -First 1).IPAddress
if (-not $LanIp) {
    $LanIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notmatch '^(127\.|169\.254\.|172\.(1[6-9]|2[0-9]|3[0-1])\.)' -and $_.PrefixOrigin -ne 'WellKnown' } | Select-Object -First 1).IPAddress
}
Write-Host "`n[INFO] Laptop Web URL:   http://localhost:8000" -ForegroundColor Green
if ($LanIp) {
    Write-Host "[INFO] Android Wi-Fi URL: http://${LanIp}:8000  (enter this in App Settings on phone)" -ForegroundColor Green
}

if (-not $BackendOnly) {
    Write-Host "`n[3/3] Launching Apple HIG Flutter Web App in Chrome..." -ForegroundColor Cyan
    Set-Location (Join-Path $RepoRoot "app")
    flutter run -d chrome
}
