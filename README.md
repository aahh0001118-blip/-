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
The Android catalog uses Firebase Authentication, Cloud Firestore, and Firebase Storage. The Firebase project ID is `qitaa-89be1`; the Android application ID is `com.qitaa.marketplace`. `firebase-config.example.json` is a deliberately incomplete client-configuration template: obtain the four blank values from the Firebase Console; do not invent them. These values are Firebase client configuration, not service-account credentials.

### One-time Firebase Console setup
In the Firebase Console, open the existing `qitaa-89be1` project:

1. In **Project settings > General > Your apps**, add an Android app with package name exactly `com.qitaa.marketplace`. Register it. Download `google-services.json` for your records, copy `firebase-config.example.json` to the ignored `firebase-config.local.json`, and fill its `apiKey`, `appId`, `messagingSenderId`, `projectId`, and `storageBucket` fields from `google-services.json`: `client[0].api_key[0].current_key`, `client[0].client_info.mobilesdk_app_id`, `project_info.project_number`, `project_info.project_id`, and `project_info.storage_bucket`, respectively. The `projectId` must be `qitaa-89be1`. Do not commit the populated local file. The repository's Flutter options are read from build-time `--dart-define` values rather than from a checked-in `google-services.json`; that file is ignored by Git.
2. In **Authentication > Sign-in method**, enable **Email/Password**. This matches the current yard-registration/login UI; it is not phone-number authentication.
3. In **Firestore Database**, create a database in production mode and choose the region that suits your users and existing project resources. The app uses the `salvage_yards` and `salvage_parts` collections. Do not switch to open test rules.
4. In **Storage**, initialize the project's default bucket. Record the exact `storageBucket` shown in project configuration; do not guess its suffix.
5. Install Firebase CLI and authenticate with `firebase login` using an account authorized for this project. From the repository root run `firebase use qitaa-89be1` then `firebase deploy --only firestore:rules,firestore:indexes,storage`. The checked-in `.firebaserc` and `firebase.json` already select this project and these rules/indexes.
6. In **Firestore Data**, approve each legitimate yard by changing only its `approved` field to `true`; review yard identity/contact details first. Approve its part documents separately by setting their `approved` field to `true`. Owners cannot set or change approval through the app. New records remain private/pending by default.

### Build-time Firebase configuration
For GitHub Actions, add repository **Actions secrets** named `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_PROJECT_ID`, and `FIREBASE_STORAGE_BUCKET`, using the corresponding values obtained above. `FIREBASE_PROJECT_ID` must be `qitaa-89be1`. The workflow fails rather than generating an APK with missing or mismatched Firebase configuration.

For a local build, copy the five values from your ignored `firebase-config.local.json`, run `flutter pub get`, and pass them as `--dart-define` arguments to `flutter build apk --release` (see the command above). Never use a service-account JSON/key in a mobile client, GitHub Actions build define, or repository file. Without the client configuration, the app displays a Firebase setup error screen and does not attempt Firebase operations.

The rules in this repository enforce owner-only pending registration and writes, approved-only public reads, and image uploads limited to the owner's yard path and 5 MiB. Apply them before distributing the app; they are source configuration and do not take effect until deployed to Firebase.

## Run backend
```bash
cd backend
cp .env.example .env
npm install
npm run dev
```
The Node/Render API source remains in the repository for reference, but the Android app's yard and parts catalog no longer calls it.

## Important — starter app, not a production marketplace
The Android APK can be built through the GitHub Actions workflow using the configured Firebase project values. The package is not yet a production-ready marketplace: real salvage yards must onboard, listings must be reviewed, Firebase project rules/configuration must be deployed, and the app must pass device testing.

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
