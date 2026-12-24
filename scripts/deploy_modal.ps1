<#
.SYNOPSIS
    Deploy your own free serverless KiloMoo backend on Modal (T4 GPU, $30/mo free credits).

.DESCRIPTION
    Creates your Modal secret (`kilomoo-secrets`) with a fresh random JWT signing key,
    configures either SQLite inside your persistent Modal Volume (default: only 1 cloud account
    needed!) or an optional PostgreSQL DATABASE_URL (e.g. Neon), deploys deploy/modal_app.py,
    and prints your ready-to-paste KiloMoo pairing URL.

.PARAMETER DatabaseUrl
    Optional PostgreSQL connection string (e.g. Neon). Leave empty to use built-in SQLite on
    your persistent Modal Volume (`sqlite:////app/uploads/kilomoo.db`).

.PARAMETER AppName
    Optional Modal app name (default: kilomoo-api).

.PARAMETER Gpu
    Optional Modal GPU tier (default: T4).

.EXAMPLE
    .\scripts\deploy_modal.ps1

.EXAMPLE
    .\scripts\deploy_modal.ps1 -DatabaseUrl "postgresql://user:pass@host/neondb?sslmode=require"
#>
param(
    [string]$DatabaseUrl = "",
    [string]$AppName = "kilomoo-api",
    [string]$SecretName = "kilomoo-secrets",
    [string]$Gpu = "T4"
)

$ErrorActionPreference = "Stop"

$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
Push-Location $RepoRoot

try {
    Write-Host "`n=== KiloMoo: Bring Your Own Free Modal Server ===" -ForegroundColor Cyan

    # 1. Check Python & install modal CLI if missing
    $ModalExe = $null
    if (Test-Path "backend\.venv\Scripts\modal.exe") {
        $ModalExe = (Resolve-Path "backend\.venv\Scripts\modal.exe").Path
    } elseif (Get-Command modal -ErrorAction SilentlyContinue) {
        $ModalExe = (Get-Command modal).Source
    } else {
        Write-Host "Installing Modal CLI..." -ForegroundColor Yellow
        python -m pip install --upgrade modal
        if ($LASTEXITCODE -ne 0) { throw "Failed to install Modal CLI." }
        $ModalExe = (Get-Command modal).Source
    }

    # 2. Ensure user is authenticated with Modal
    Write-Host "`n[1/4] Checking Modal login..." -ForegroundColor Cyan
    $profileCheck = & $ModalExe profile current 2>&1
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($profileCheck)) {
        Write-Host "Opening browser to sign in to Modal..." -ForegroundColor Yellow
        & $ModalExe setup
        if ($LASTEXITCODE -ne 0) { throw "Modal setup failed." }
    } else {
        Write-Host "Signed in as Modal workspace: $profileCheck" -ForegroundColor Green
    }

    # 3. Check model weights notice
    if (-not (Test-Path "models\seg_best.pt") -or -not (Test-Path "models\pose_best.pt")) {
        Write-Host "`n[Note] Trained weights not found in models/. Backend will deploy in stub mode until you place seg_best.pt, pose_best.pt, and regression_bundle.joblib in models/ and re-run this script." -ForegroundColor Yellow
    }

    # 4. Choose DB mode & create Modal secret safely with a fresh random JWT key
    $UseSqlite = [string]::IsNullOrWhiteSpace($DatabaseUrl)
    if ($UseSqlite) {
        $DatabaseUrl = "sqlite:////app/uploads/kilomoo.db"
        $env:KILOMOO_DB_MODE = "sqlite"
        Write-Host "`n[2/4] Database mode: SQLite on persistent Modal Volume (1-account setup)." -ForegroundColor Green
    } else {
        $env:KILOMOO_DB_MODE = "postgres"
        Write-Host "`n[2/4] Database mode: External PostgreSQL (Neon / custom)." -ForegroundColor Green
    }

    $rngBytes = New-Object byte[] 32
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($rngBytes)
    $JwtSecret = [Convert]::ToBase64String($rngBytes)

    Write-Host "Creating/updating Modal secret '$SecretName'..." -ForegroundColor Cyan
    & $ModalExe secret create $SecretName --force "DATABASE_URL=$DatabaseUrl" "JWT_SECRET_KEY=$JwtSecret"
    if ($LASTEXITCODE -ne 0) { throw "Failed to create Modal secret '$SecretName'." }

    # 5. Deploy FastAPI T4 GPU backend
    $env:KILOMOO_MODAL_APP_NAME = $AppName
    $env:KILOMOO_MODAL_SECRET_NAME = $SecretName
    $env:KILOMOO_MODAL_GPU = $Gpu

    Write-Host "`n[3/4] Deploying '$AppName' to Modal ($Gpu GPU)..." -ForegroundColor Cyan
    $deployOut = & $ModalExe deploy deploy/modal_app.py 2>&1 | Tee-Object -Variable deployLines
    if ($LASTEXITCODE -ne 0) { throw "Modal deployment failed. Check output above." }

    # 6. Extract live URL & print pairing instructions
    $match = ($deployLines | Out-String) | Select-String -Pattern "https://[a-zA-Z0-9\-\.]+\.modal\.run"
    if ($match) {
        $LiveUrl = $match.Matches[0].Value
        $Encoded = [Uri]::EscapeDataString($LiveUrl)
        $PairUrl = "https://kilomoo.vercel.app/?server=$Encoded"

        Write-Host "`n[4/4] Deployment Complete!" -ForegroundColor Green
        Write-Host "--------------------------------------------------------------"
        Write-Host "Your Modal API URL:    $LiveUrl" -ForegroundColor Cyan
        Write-Host "Health Check URL:      $LiveUrl/api/v1/health" -ForegroundColor Cyan
        Write-Host "1-Click Web Pairing:   $PairUrl" -ForegroundColor Green
        Write-Host "--------------------------------------------------------------"
        Write-Host "On Android APK: Open Settings -> Advanced Server & AI Memory -> Server URL,"
        Write-Host "paste your Modal API URL above, then tap Save & Test Connection."
    } else {
        Write-Host "`n[4/4] Deployed! Copy the https://*.modal.run URL printed above and paste it into KiloMoo Settings -> Advanced Server & AI Memory." -ForegroundColor Green
    }
} finally {
    Pop-Location
}
