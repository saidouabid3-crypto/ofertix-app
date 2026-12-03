# Store release

The owner supplies every secret. The app does not invent a keystore, a privacy URL, or a OneSignal app.

## Android signing

1. Create an upload keystore and keep it outside git.
2. Copy `android/key.properties.example` to `android/key.properties`.
3. Set `storePassword`, `keyPassword`, `keyAlias`, and `storeFile`.
4. `flutter build appbundle`.

A release build made without `key.properties` is signed with the debug key so engineers can still run it. Do not upload that file to Play.

## iOS

The Xcode bundle id is `com.ofertix.app`. `lib/firebase_options.dart` now uses that same id.

`GoogleService-Info.plist` is not in this repo. Generate a new one in the Firebase console for an iOS app whose bundle id is `com.ofertix.app`, then:

```bash
flutterfire configure --project=ofertix-435a6 --ios-bundle-id=com.ofertix.app
```

Until that file replaces the old `com.example.ofertix` registration, iOS sign-in and push can fail even though the Dart bundle id matches.

In Xcode, set the Team, a distribution certificate, and an App Store profile. Location is requested only while the app is in use.

## Build flags

| Define | Default | Effect |
| --- | --- | --- |
| `INCLUDE_ADMIN` | false | Admin screens stay out of the binary's navigation |
| `SHOW_EXPERIMENTAL` | false | Hides cashback, rewards, and mystery box |
| `IAP_PREMIUM_PRODUCT_ID` | empty | Hides the Premium purchase button |
| `PRIVACY_POLICY_URL` | empty | Privacy screen shows the bundled draft |
| `TERMS_URL` | empty | Terms screen shows the bundled draft |
| `SUPPORT_EMAIL` | empty | About screen says support is not configured |
| `ONESIGNAL_APP_ID` | empty | OneSignal is not started |
| `API_URL` | empty | Uses the public production API |

Draft policy text to host: `docs/legal/privacy-policy.md` and `docs/legal/terms-of-use.md`.

## OneSignal

Create the app in OneSignal, set `ONESIGNAL_APP_ID`, and set `ONESIGNAL_REST_API_KEY` only on the API. After sign-in the app calls `OneSignal.login` with the Firebase uid, which is the external id the API uses.

## Crashlytics and Analytics

Both initialize with Firebase. Crash reports are collected in release builds. Analytics events go to Firebase Analytics, not a Firestore collection.
