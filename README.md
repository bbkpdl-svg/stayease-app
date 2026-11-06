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

No backend? The app still runs in "Offline demo mode" with built-in sample data.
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

## Known limits
- Payment is mocked (the chosen method is only recorded) and images are placeholder photos.
- The login token uses `shared_preferences`; use `flutter_secure_storage` for production.
