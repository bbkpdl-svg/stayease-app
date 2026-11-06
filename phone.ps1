# Connects the StayEase app on a USB-connected Android phone to the backend on this laptop.
# Usage:  .\phone.ps1            (forward port + open the app)
#         .\phone.ps1 -Install   (also rebuild and reinstall the app first)
param([switch]$Install)
$ErrorActionPreference = 'Stop'
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'

$state = (& $adb get-state 2>$null)
if ($state -ne 'device') {
  Write-Host 'Phone not found. Plug it in, unlock it, choose "File transfer" and allow USB debugging.' -ForegroundColor Yellow
  exit 1
}

try { Invoke-WebRequest http://localhost:3000/api/hotels -UseBasicParsing -TimeoutSec 3 | Out-Null }
catch { Write-Host 'Backend is not running. Start it first with .\start-backend.ps1 (in another window).' -ForegroundColor Yellow; exit 1 }

if ($Install) {
  Set-Location $PSScriptRoot
  flutter build apk --release --dart-define=API_URL=http://127.0.0.1:3000/api
  & $adb install -r build\app\outputs\flutter-apk\app-release.apk
}

# The phone's 127.0.0.1:3000 now goes through the USB cable to this laptop's backend.
& $adb reverse tcp:3000 tcp:3000 | Out-Null
& $adb shell am force-stop com.stayease.stayease
& $adb shell am start -n com.stayease.stayease/.MainActivity | Out-Null
Write-Host 'StayEase is open on your phone and connected to the laptop.' -ForegroundColor Green
