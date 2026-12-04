# Alvenook

Alvenook is a Flutter app for finding deals, comparing prices, and shopping with AI. It shows a home feed of offers, barcode scan, short deal videos, a local marketplace, and an AI assistant. Accounts, alerts, and saved items use Firebase. Product data comes from the Alvenook API.

The API lives in a separate repository: [ofertix-api](https://github.com/saidouabid3-crypto/ofertix-api). This app does not contain the backend.

## Requirements

- Flutter 3.41 or newer, with Dart 3.11 or newer. The project was checked with Flutter 3.50.1 (Dart 3.14).
- Xcode for an iOS build, or the Android SDK for an Android build.
- A Firebase project for sign-in, saved items, and push notifications. The repo already points at the `ofertix-435a6` client config.

## Setup

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Release builds:

```bash
flutter build apk
flutter build appbundle
flutter build ios
flutter build web
```

Pass an API host when you are not using production:

```bash
flutter run --dart-define=API_URL=https://your-api.example.com
```

`.env.example` is bundled with the app and holds empty defaults. These build-time values override it:

| Define | Purpose |
| --- | --- |
| `API_URL` | Backend origin. Empty uses the public production API. |
| `FIREBASE_PROJECT_ID` | Optional label. Real Firebase options stay in `lib/firebase_options.dart`. |
| `ONESIGNAL_APP_ID` | Optional push provider id. |
| `AMAZON_AFFILIATE_TAG` | Optional Amazon tag. |

Do not commit filled-in secrets. `.env` is gitignored. Firebase client API keys in `firebase_options.dart` and `android/app/google-services.json` are public client identifiers. Restrict them in the Firebase console. They are not server secrets.

## How the app is put together

- `lib/main.dart` starts localization, Firebase, and the providers for theme, country, currency, favorites, watchlist, notifications, and rewards.
- `lib/core/navigation/app_shell.dart` is the signed-in shell: Home, Scan, Reels, Marketplace, and AI.
- `lib/services/api_service.dart` is the only HTTP client. It adds language headers, a 20 second timeout, and turns HTTP errors into typed exceptions.
- Screens use `provider` for state. Feature folders under `lib/features/` own each screen.

The first launch opens onboarding, then country selection, then home. Later launches go straight home.

## API contract notes

Protected writes send `Authorization: Bearer <Firebase ID token>` with `authorized: true`. That includes creating and verifying coupons, voting, and posting a community deal. The app refreshes the token before those calls.

`GET /user-deals` returns approved deals only. A deal you just submitted stays hidden until a moderator approves it.

Video upload uses `POST /smart-reels/upload`. The old `/api/reels/upload-video` path is not implemented. Uploads are limited to 80 MB.

Photo search uploads to `POST /api/visual-search` (multipart field `image`, form fields `country` and `limit`). JPEG, PNG, and WebP only, 5 MB max. A 503 means photo search is not configured. Price alerts use `GET` and `POST /api/price-alerts` and `DELETE /api/price-alerts/{id}` with the Firebase token. The JSON body is `productId`, `currency`, `countryCode`, and optional `targetPrice`. A price-drop push opens the product from the `productId` field.

Store signing, privacy URLs, and OneSignal are documented in [docs/STORE_RELEASE.md](docs/STORE_RELEASE.md).

## What still needs the owner

- Confirm the Firebase project, Apple/Google sign-in, and push credentials for store builds.
- Set `AMAZON_AFFILIATE_TAG` and `ONESIGNAL_APP_ID` if those programs are in use.
- Photo search calls `POST /api/visual-search`. It returns 503 until a vision key is set on the API (`GEMINI_API_KEY` or `OPENAI_API_KEY`).
- Price alerts call `/api/price-alerts`. The alert job should put `productId` in the OneSignal or Firebase push data so a tap opens the product.
- Set `ONESIGNAL_APP_ID` when alerts are sent through OneSignal. Camera and photo permission text is already in the iOS and Android app.
- Voice search uses the device speech recognizer and needs microphone permission on a real phone.
