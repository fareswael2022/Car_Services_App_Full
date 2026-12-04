# GarageOS Demo Backend

Zero-dependency local mock of the NestJS Core API so both **Android** and **iOS (SwiftUI)** apps work end-to-end without Supabase secrets.

## Start
```bash
node Demo_Backend/Demo_Server.mjs
```
Runs on `http://127.0.0.1:3000/v1` (Android emulator reaches it at `http://10.0.2.2:3000/v1`, iOS Simulator at `http://127.0.0.1:3000/v1`).

## Demo credentials
- **Station codes:** `ALNOUR`, `SPEEDFIX`, `DELTA1`
- **Password for all users:** `Demo@1234`
- **Users:**
  - `owner` — Full owner dashboard, finance, team, setup, settings
  - `karim.adel` — Worker home, check-in, plate scan, orders, checkout
  - `accountant` — Finance dashboard, payments, cash drawer, exports
  - `new.worker` — Triggers the S2 first-sign-in password + 2FA setup wizard
