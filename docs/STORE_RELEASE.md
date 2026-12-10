# Store release

The owner supplies every secret. The app does not invent a keystore, a privacy URL, or a OneSignal app.

## Android signing

The release build reads `android/key.properties` when that file exists. It is gitignored. Do not commit a keystore or the passwords.

1. For an existing Play listing, use its existing upload key. Create a new key only for a new listing or after Google approves an upload-key reset.
2. Copy `android/key.properties.example` to `android/key.properties`. Set `storePassword`, `keyPassword`, `keyAlias`, and `storeFile`. Use a file path relative to `android/`, or an absolute path outside the repo.
3. Check App Bundle Explorer in Play Console. The next `versionCode` must exceed every code already uploaded. The repository default is `1.0.1+2`; if 2 is already used, override the build number.
4. Build using `flutter build appbundle --release --build-number <next-unique-code>`. Do not upload if the signing identity is not the expected upload certificate.

A release build **fails** without complete upload-key settings; it does not fall back to the debug key. For a non-store smoke test without keys, use `flutter build apk --debug`.

Before moving out of the internal testing track:

- Install a fresh Play-delivered build on a real arm64 Android device. Test cold launch and an update over the previous build. Confirm there is no repeat of the native-loader failure in Crashlytics.
- Check every native library and APK alignment for 16 KB Android support. Test startup, camera and video on a 16 KB device. See the [official Android instructions](https://developer.android.com/guide/practices/page-sizes).
- Use two disposable accounts to test sign-up, sign-in, password reset, chat, blocking, favorites and watchlist persistence. Confirm that notifications reach only the intended test account after app restart and sign-out.
- Recheck account export and deletion with a disposable user. The signed-in app reauthenticates, then the backend removes the Auth record. Cancellation and a wrong password must leave data intact. Check media and push cleanup separately.
- Verify the live Spain catalog on Wi-Fi and mobile data: typed search, product detail, the correct retailer link, matching model/currency, and dates. For delivered-price comparisons, require real stock and shipping evidence from at least two merchants.
- Test app-launch behavior with location, camera and notification permission denied; verify UI in Spanish and Arabic. Check the privacy and deletion URL in the store metadata and complete the Data safety form.

## Legal pages

The app links to these pages unless a build flag overrides them:

- Privacy: `https://alvenook.com/privacidad/` (English, French, and Arabic pages are linked from that page)
- Terms: `https://alvenook.com/terminos/`
- Support: `ofertix.app.help@gmail.com`

Account deletion is inside the app (Profile, then Delete account). The public page is `https://alvenook.com/eliminar-cuenta/`.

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
| `PRIVACY_POLICY_URL` | hosted privacy page | Overrides the built-in privacy URL |
| `TERMS_URL` | hosted terms page | Overrides the built-in terms URL |
| `SUPPORT_EMAIL` | ofertix.app.help@gmail.com | Overrides the support address |
| `ONESIGNAL_APP_ID` | empty | OneSignal is not started |
| `API_URL` | empty | Uses the public production API |

Draft policy text to host: `docs/legal/privacy-policy.md` and `docs/legal/terms-of-use.md`.

## OneSignal

Create the app in OneSignal, set `ONESIGNAL_APP_ID`, and set `ONESIGNAL_REST_API_KEY` only on the API. After sign-in the app calls `OneSignal.login` with the Firebase uid, which is the external id the API uses.

## Crashlytics and Analytics

Both initialize with Firebase. Crash reports are collected in release builds. Analytics events go to Firebase Analytics, not a Firestore collection.

## API the store build calls

Check that the deployed backend supports these contracts. The updated delete client sends a newly reauthenticated Firebase token and requires `ok: true` and `authDeleted: true`. Deploy in staging with the updated backend, then check whether the previous client can still send a recent token before enabling stricter server checks in production:

| Action | Method and path |
| --- | --- |
| Google Play receipt | `POST /api/premium/google` `{productId, purchaseToken}` |
| App Store receipt | `POST /api/premium/apple` `{productId, receiptData}` |
| Export account | `GET /api/account/export` |
| Delete account | `POST /api/account/delete` |
| Block a person | `POST /api/moderation/blocks` `{userId, reason}` |
| List blocks | `GET /api/moderation/blocks` |
| Favorites | `GET/POST /api/favorites`, `DELETE /api/favorites/{productId}` |
| Watchlist | `GET/POST /api/watchlist`, `DELETE /api/watchlist/{productId}` |
| Push token | `POST /api/devices/fcm-token` `{token, platform}` |
| Offer click | `POST /events/offer-click` — open `affiliateUrl` when it is present |
| Cashback | `GET /api/cashback` — 503 means not available |
| Admin review | `GET /admin/review?queue=coupons\|stores\|user-deals`, `POST /admin/review/{queue}/{id}` `{action}` |
| Banners | `GET /ads/banners?placement=&country=&limit=` |
| Admin banners | `GET/POST /admin/ads`, `PATCH/DELETE /admin/ads/{id}` |
| Follow | `POST /profiles/{uid}/follow`, `DELETE /profiles/{uid}/follow` |
| Seller reels and listings | `GET /profiles/{uid}/reels`, `GET /profiles/{uid}/sell-items` |
| Avatar | `POST /profiles/me/avatar` |
| Unblock | `DELETE /api/moderation/blocks/{userId}` |

A 503 from premium, mystery box, or cashback is shown as not available. The phone does not invent a cashback balance. Premium stays hidden until `IAP_PREMIUM_PRODUCT_ID` is set and the API has the store credentials.
