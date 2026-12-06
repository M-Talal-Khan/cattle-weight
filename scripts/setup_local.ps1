# PowerShell One-Command Local Setup & Launcher for CattleWeight (Windows)
# Usage:
#   .\scripts\setup_local.ps1            # Sets up .env, checks models/, starts Docker stack
#   .\scripts\setup_local.ps1 -RunWeb    # Also launches Flutter Web in Chrome for laptop demo

param(
    [switch]$RunWeb
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepoRoot

Write-Host "=== CattleWeight Local Environment Setup ===" -ForegroundColor Cyan

# 1. Ensure .env exists
if (-not (Test-Path ".env")) {
    Copy-Item ".env.example" ".env"
    Write-Host "[OK] Created .env from .env.example" -ForegroundColor Green
}

# 2. Smart handling for Kaggle/Chrome downloads in models/:
#    Chrome often renames PyTorch .pt checkpoints to .zip (internal best/data.pkl).
#    Rename those directly to .pt; only extract genuine outer wrapper zips (e.g. cattle_models.zip).
Add-Type -AssemblyName System.IO.Compression.FileSystem
Get-ChildItem -Path "models" -Filter "*.zip" -ErrorAction SilentlyContinue | ForEach-Object {
    $zipPath = $_.FullName
    $entries = [System.IO.Compression.ZipFile]::OpenRead($zipPath).Entries | Select-Object -ExpandProperty FullName
    $isPytorchPt = ($entries | Where-Object { $_ -match "data\.pkl$" -or $_ -match "byteorder$" }).Count -gt 0
    if ($isPytorchPt) {
        $ptTarget = [System.IO.Path]::ChangeExtension($zipPath, ".pt")
        Move-Item -Force $zipPath $ptTarget
        Write-Host "[OK] Renamed Chrome-downloaded PyTorch checkpoint $($_.Name) -> $(Split-Path -Leaf $ptTarget)" -ForegroundColor Green
    } else {
        Write-Host "[INFO] Extracting outer bundle $($_.Name) inside models/..." -ForegroundColor Cyan
        Expand-Archive -Path $zipPath -DestinationPath "models" -Force
    }
}
if ((Test-Path "models\runs\seg\weights\best.pt") -and -not (Test-Path "models\seg_best.pt")) {
    Copy-Item "models\runs\seg\weights\best.pt" "models\seg_best.pt"
}
if ((Test-Path "models\runs\pose\weights\best.pt") -and -not (Test-Path "models\pose_best.pt")) {
    Copy-Item "models\runs\pose\weights\best.pt" "models\pose_best.pt"
}

# 3. Check trained model artifacts in models/
$RequiredModels = @("seg_best.pt", "pose_best.pt", "regression_bundle.joblib")
$MissingModels = @()
foreach ($m in $RequiredModels) {
    if (-not (Test-Path (Join-Path "models" $m))) {
        $MissingModels += $m
    }
}

$InstallMl = "false"
if ($MissingModels.Count -eq 0) {
    $InstallMl = "true"
    Write-Host "[OK] All 3 trained artifacts found in models/ — Real AI Inference Mode enabled!" -ForegroundColor Green
} else {
    Write-Host "[INFO] Missing in models/: $($MissingModels -join ', ')" -ForegroundColor Yellow
    Write-Host "       Starting in fast Demo Stub Mode. Download the 3 files from Kaggle into models/ and re-run to activate full AI inference." -ForegroundColor Yellow
}

# Update INSTALL_ML in .env if needed
$EnvText = Get-Content ".env" -Raw
if ($EnvText -match "INSTALL_ML=") {
    $EnvText = $EnvText -replace "INSTALL_ML=\S+", "INSTALL_ML=$InstallMl"
} else {
    $EnvText = $EnvText.TrimEnd() + "`r`nINSTALL_ML=$InstallMl`r`n"
}
Set-Content ".env" $EnvText -NoNewline

# 3. Start PostgreSQL 16 + FastAPI via Docker Compose
Write-Host "`nStarting Docker Compose (PostgreSQL 16 + FastAPI on http://localhost:8000)..." -ForegroundColor Cyan
docker compose up --build -d
if ($LASTEXITCODE -ne 0) {
    throw "Docker Compose failed. Make sure Docker Desktop is running."
}

Write-Host "`n[READY] Backend API & Swagger Docs: http://localhost:8000/docs" -ForegroundColor Green
Write-Host "  • Run Laptop Web App (Chrome):  cd app; flutter run -d chrome" -ForegroundColor Cyan
Write-Host "  • Build Android APK:            cd app; flutter build apk --release" -ForegroundColor Cyan

if ($RunWeb) {
    Set-Location (Join-Path $RepoRoot "app")
    flutter pub get
    flutter run -d chrome
}
