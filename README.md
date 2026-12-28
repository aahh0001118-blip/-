# قِطعة | QITAA — Android Saudi Marketplace

Package ID target: `com.qitaa.marketplace`
Launch market: Saudi Arabia only.
International marketplace: excluded from this release.
Delivery policy: show only offers with a supplied delivery estimate of 14 days or less.

## Included
- Flutter Arabic RTL Android app source.
- Node.js / Express REST API starter.
- PostgreSQL schema for vehicles, sellers, products, offers, fitment and orders.
- Saudi-only verified-seller search filter.
- Supplier integration contract documentation.

## Build requirements
Flutter stable, Android SDK, JDK supported by the installed Flutter/Android Gradle Plugin, and PostgreSQL 15+.

## Build the Android APK
From this folder:
```bash
flutter create --platforms=android --org com.qitaa .
```
The Android package ID, generated `MainActivity` package/path, and manifest launcher class are aligned by the GitHub Actions workflow. Keep all of them at `com.qitaa.marketplace`; a mismatch makes Android unable to launch the app. The workflow verifies the compiled launcher class in the APK before uploading it. For a local build, also set the manifest label to `قِطعة | QITAA` and add the Android `INTERNET` permission.

Then:
```bash
flutter pub get
flutter build apk --release --dart-define=API_BASE_URL=https://your-api-host.example
```
The APK is generated at:
`build/app/outputs/flutter-apk/app-release.apk`

For GitHub Actions builds, the workflow embeds the configured API URL in the APK. To use a different server, configure the repository secret `QITAA_API_BASE_URL` with its HTTPS base URL (without a trailing slash).

The root `render.yaml` defines the `qitaa-api` web service and PostgreSQL database on Render. The mobile app defaults to `https://qitaa-api.onrender.com`; confirm that this service has been deployed and both `/health` and `/health/ready` respond before distributing the APK. Apply `database/schema.sql` to the provisioned PostgreSQL database, then run `database/migrations/001_seller_owner.sql` before using salvage-yard registration. `/health` checks the API process; `/health/ready` checks its database connection, not schema or migration completeness.

## Run backend
```bash
cd backend
cp .env.example .env
npm install
npm run dev
```
Run `database/schema.sql` against PostgreSQL, then run `database/migrations/001_seller_owner.sql` before deploying seller registration. The migration requires the `app_users` table and is safe to run more than once.
`GET /health` checks that the API process is running, and `GET /health/ready` also checks the PostgreSQL connection.

## Important — starter app, not a production marketplace
The Android APK can be built through the GitHub Actions workflow using the configured API URL. The package is not yet a production-ready marketplace: real salvage yards and stores must onboard, inventory feeds must be connected, seller verification and payment/shipping integrations must be completed, and the app must pass device testing.

No live supplier inventory, payment gateway, carrier tracking, VIN decoding service, or guaranteed delivery SLA is connected by this starter. Never present estimated delivery as guaranteed unless a contracted carrier/supplier backs it.


## City-based salvage yard directory
- The app has a city selector and city-filtered salvage yard directory.
- Seeded starter cities cover key Saudi cities across all 13 administrative regions; this is an extensible starter directory, not a claim that every municipality has been exhaustively listed.
- `GET /api/v1/cities` returns the configured city directory.
- `GET /api/v1/salvage-yards?city=جدة` lists verified Saudi salvage-yard accounts in that city.
- `GET /api/v1/offers?city=جدة&q=دينمو` filters offers by city and query.
- No real salvage yards have been automatically connected or populated. Each yard must register or be onboarded, submit its commercial details and location, and pass verification before appearing as a verified seller.

## Messaging module
- Added PostgreSQL tables for app users, conversations, participants and messages.
- Added basic password registration/login and JWT-protected conversation APIs.
- Added an initial in-app messaging entry screen.
- This is not a finished real-time chat client: OTP verification, chat composer/history UI, image attachments, push notifications, reporting/blocking, rate limiting and production security review remain required.
