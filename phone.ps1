# Rebuilds StayEase against the online API and installs it on a USB-connected Android phone.
# Usage:  .\phone.ps1          (online backend on Render - works anywhere)
#         .\phone.ps1 -Local   (laptop backend through the USB cable - for testing backend changes)
param([switch]$Local)
$ErrorActionPreference = 'Stop'
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
$onlineApi = 'https://stayease-api-l2v8.onrender.com/api'

if ((& $adb get-state 2>$null) -ne 'device') {
  Write-Host 'Phone not found. Plug it in, unlock it, choose "File transfer" and allow USB debugging.' -ForegroundColor Yellow
  exit 1
}

Set-Location $PSScriptRoot
if ($Local) {
  try { Invoke-WebRequest http://localhost:3000/api/hotels -UseBasicParsing -TimeoutSec 3 | Out-Null }
  catch { Write-Host 'Local backend is not running. Start it with .\start-backend.ps1 first.' -ForegroundColor Yellow; exit 1 }
  $api = 'http://127.0.0.1:3000/api'
  & $adb reverse tcp:3000 tcp:3000 | Out-Null   # phone's 127.0.0.1:3000 -> laptop over USB
} else {
  $api = $onlineApi
}

flutter build apk --release --dart-define=API_URL=$api
& $adb install -r build\app\outputs\flutter-apk\app-release.apk
& $adb shell am force-stop com.stayease.stayease
& $adb shell am start -n com.stayease.stayease/.MainActivity | Out-Null
Write-Host "StayEase installed and opened (API: $api)." -ForegroundColor Green
