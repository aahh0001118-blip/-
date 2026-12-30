# قِطعة | QITAA — Android Saudi Marketplace

Package ID target: `com.qitaa.marketplace`
Launch market: Saudi Arabia only.
International marketplace: excluded from this release.
Catalog: Firebase-backed salvage yards and part listings; no delivery estimates are currently shown.

## Included
- Flutter Arabic RTL Android app source.
- Node.js / Express REST API starter.
- PostgreSQL schema for vehicles, sellers, products, offers, fitment and orders.
- Saudi-only verified-seller search filter.
- Supplier integration contract documentation.

## Build requirements
Flutter stable, Android SDK, JDK supported by the installed Flutter/Android Gradle Plugin, and a configured Firebase project.

## Build the Android APK
From this folder:
```bash
flutter create --platforms=android --org com.qitaa .
```
The Android package ID, generated `MainActivity` package/path, and manifest launcher class are aligned by the GitHub Actions workflow. Keep all of them at `com.qitaa.marketplace`; a mismatch makes Android unable to launch the app. The workflow verifies the compiled launcher class in the APK before uploading it. For a local build, also set the manifest label to `قِطعة | QITAA` and add the Android `INTERNET` permission.
The generated Android minimum SDK is set to API 23 for Firebase compatibility.

Then install dependencies and pass the five Firebase project values as `--dart-define` options (see **Firebase setup (Android)** below):
```bash
flutter pub get
flutter build apk --release \
  --dart-define=FIREBASE_API_KEY=... \
  --dart-define=FIREBASE_APP_ID=... \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=... \
  --dart-define=FIREBASE_PROJECT_ID=... \
  --dart-define=FIREBASE_STORAGE_BUCKET=...
```
The APK is generated at:
`build/app/outputs/flutter-apk/app-release.apk`

## Firebase setup (Android)
The app uses Firebase Authentication, Cloud Firestore and Firebase Storage for salvage-yard accounts, approved yard/part listings, and optional part photos. Offers from the former Render API are not used by this Firebase-backed catalog.

1. Create a Firebase project and register an Android app with application ID `com.qitaa.marketplace`.
2. Enable **Email/Password** under Firebase Authentication, create a Firestore database, and enable Firebase Storage.
3. Deploy `firestore.rules`, `storage.rules`, and `firestore.indexes.json` to the project. Keep new yards and parts `approved: false`; an administrator must review and approve them in Firebase Console before they become public.
4. In the GitHub repository Actions secrets, add `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID`, and `FIREBASE_STORAGE_BUCKET` from the Firebase Android app configuration. These are client configuration values, not server credentials; restrict the API key to the required Firebase APIs where supported.
5. Run the `Build QITAA Android APK` workflow. It refuses to build an APK if any Firebase configuration value is missing.

For a local build, pass the same values as `--dart-define` arguments for those five names. Without valid Firebase configuration the app displays a setup screen instead of crashing during startup.

## Run backend
```bash
cd backend
cp .env.example .env
npm install
npm run dev
```
The Node/Render API source remains in the repository for reference, but the Android app's yard and part catalog no longer calls it.

## Important — starter app, not a production marketplace
The Android APK can be built through the GitHub Actions workflow using the configured API URL. The package is not yet a production-ready marketplace: real salvage yards must onboard, listings must be reviewed, and the app must pass device testing.

No live supplier inventory, payment gateway, carrier tracking, VIN decoding service, or guaranteed delivery SLA is connected by this starter. Never present estimated delivery as guaranteed unless a contracted carrier/supplier backs it.


## Firebase-backed salvage yard directory
- Yard owners register using email/password; new yards are private to their owner and remain pending approval.
- Approved yards and parts appear in the catalog. Part images are optional and stored in Firebase Storage.
- No real salvage yards are automatically connected or populated. An administrator must verify each registration and approve listings.

## Messaging module
- Added PostgreSQL tables for app users, conversations, participants and messages.
- Added basic password registration/login and JWT-protected conversation APIs.
- Added an initial in-app messaging entry screen.
- This is not a finished real-time chat client: OTP verification, chat composer/history UI, image attachments, push notifications, reporting/blocking, rate limiting and production security review remain required.
