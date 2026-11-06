# Installs, prepares the database and starts the API on http://localhost:3000
# Requires Node 18+ and PostgreSQL with a database named "stayease"  (createdb -U postgres stayease)
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot 'backend')

if (-not (Test-Path .env)) {
  Copy-Item .env.example .env
  $secret = -join ((1..48) | ForEach-Object { '{0:x}' -f (Get-Random -Maximum 16) })
  (Get-Content .env) -replace '^JWT_SECRET=.*', "JWT_SECRET=$secret" | Set-Content .env
  Write-Host 'Created backend\.env. If your Postgres password is not "postgres", edit DATABASE_URL there and re-run.' -ForegroundColor Yellow
}
if (-not (Test-Path node_modules)) { npm install }
npm run db:init
npm run db:seed
npm start
