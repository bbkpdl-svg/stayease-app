# StayEase – Flutter hotel booking app + backend

```
stayease/
  pubspec.yaml, lib/     Flutter app
  backend/               Express + PostgreSQL API (details in backend/README.md)
  setup.ps1              one-time Flutter setup
  start-backend.ps1      installs, seeds and starts the API
```

## Quick start (Windows / PowerShell)

Prerequisites: Flutter, Node 18+, PostgreSQL, and an empty database: `createdb -U postgres stayease`.

```powershell
cd stayease
.\setup.ps1                  # once: adds web/windows platforms, fetches packages
.\start-backend.ps1          # terminal 1: API on http://localhost:3000
flutter run -d edge          # terminal 2: the app
```

No backend? The app still runs in "Offline mode" with built-in sample data.
If a stray `backend\node_modules` folder came with the download, delete it first.

Other targets:
- Android emulator: `flutter run --dart-define=API_URL=http://10.0.2.2:3000/api`
- Real phone: `--dart-define=API_URL=http://<your-PC-LAN-IP>:3000/api`

Seeded admin login (change it in `backend\.env`): `admin@stayease.test` / `ChangeMe123!`

## What the app does
- Home, Explore (search, type chips, filters, date availability), Nearby, Settings.
- Room detail with photos, amenities and reviews summary, then Book Now: dates and guests, guest details, confirmation.
- Booking needs an account. The server checks availability, prices the stay and prevents double booking.
- Favorites and bookings sync to your account; login is remembered between launches.
- The login token is kept in encrypted storage (`flutter_secure_storage`), and users can delete their account and data from Settings.
- The booking screen shows the server's price quote; settings switches are saved on the device.

## Live server
The API runs on Render (free plan) at `https://stayease-api-l2v8.onrender.com/api`, deployed from `main` by `render.yaml`.
The free server sleeps when idle, so the first request can take about a minute. Build the app against it with:

```powershell
flutter build apk --release --dart-define=API_URL=https://stayease-api-l2v8.onrender.com/api
```

The free database expires 30 days after it is created; the current one lasts until 2 January 2027.
The start command rebuilds the schema and seed data, so a new database only needs `DATABASE_URL` updating.

## Tests and CI
```powershell
flutter analyze; flutter test             # app: layout, booking status, accessibility, settings, UK date
cd backend; npm test                      # API unit tests (no database needed)
npm run smoke                             # API end-to-end checks (API must be running)
```

GitHub Actions (`.github/workflows/ci.yml`) runs all of these on every pull request and every push to `main`,
with the end-to-end checks against a temporary PostgreSQL database.

## Known limits
- Payment is mocked: the chosen method is only recorded.
- Room photos come from Unsplash and are matched to each room tier; hotel names are real brands used for a demo only.
- "Today" means the UK date (Europe/London) in both the app and the API, so the app is built for UK use.
- No admin screens in the app yet; administrators use the API directly.
