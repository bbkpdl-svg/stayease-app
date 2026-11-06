# One-time setup for the Flutter app. Run from this folder:  .\setup.ps1
$ErrorActionPreference = 'Stop'
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) { throw 'Flutter was not found on PATH.' }

# `flutter create .` adds the web/ and windows/ platform folders. Back up our files first so nothing is overwritten.
$bak = Join-Path $env:TEMP 'stayease_bak'
Remove-Item $bak -Recurse -Force -ErrorAction SilentlyContinue
New-Item $bak -ItemType Directory | Out-Null
Copy-Item lib $bak -Recurse
Copy-Item pubspec.yaml $bak

flutter create . --project-name stayease --org com.stayease --platforms=web,windows

Remove-Item lib -Recurse -Force
Copy-Item (Join-Path $bak 'lib') . -Recurse
Copy-Item (Join-Path $bak 'pubspec.yaml') . -Force
Remove-Item test\widget_test.dart -ErrorAction SilentlyContinue

flutter pub get
Write-Host "`nSetup done. 1) .\start-backend.ps1   2) flutter run -d edge" -ForegroundColor Green
