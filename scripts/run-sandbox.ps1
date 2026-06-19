# Chạy app với RevenueCat sandbox keys từ revenuecat.keys.json (local, không commit).
# Copy revenuecat.keys.example.json -> revenuecat.keys.json và điền API keys.

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$keysFile = Join-Path $root "revenuecat.keys.json"

if (-not (Test-Path $keysFile)) {
    Write-Host "Thiếu revenuecat.keys.json" -ForegroundColor Red
    Write-Host "Copy: cp revenuecat.keys.example.json revenuecat.keys.json"
    exit 1
}

$keys = Get-Content $keysFile -Raw | ConvertFrom-Json
$androidKey = $keys.REVENUECAT_ANDROID_KEY
$iosKey = $keys.REVENUECAT_IOS_KEY

if ([string]::IsNullOrWhiteSpace($androidKey) -or $androidKey -like "*REPLACE*") {
    Write-Host "REVENUECAT_ANDROID_KEY chưa được điền trong revenuecat.keys.json" -ForegroundColor Yellow
}

Set-Location $root
fvm flutter run `
    --dart-define=REVENUECAT_ANDROID_KEY=$androidKey `
    --dart-define=REVENUECAT_IOS_KEY=$iosKey `
    @args
