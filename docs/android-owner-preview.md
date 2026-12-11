# Owner-only Android preview

The public store build continues to omit Admin. For the private operator
preview, build an APK with:

```sh
flutter build apk --debug --split-per-abi --target-platform android-arm64 --dart-define=INCLUDE_ADMIN=true
```

This switch includes the screens, not an entitlement. The Admin card in
Profile and Settings appears only after the signed-in Firebase account passes
the backend's existing `GET /setup/admin` access gate. No email, password,
role override or admin token belongs in build defines. Ordinary users and
guests cannot open those screens, even with the operator APK.

Before release, verify on a real handset: sign in as an authorized test admin,
open the Command Center, sign out, switch to an ordinary test account and
confirm the entry disappears. Verify on a separate standard build that no
Admin entry exists. Never distribute the private debug build on Google Play.
