# Mobile authentication setup

The mobile app uses the same SetuDash Worker records and JWT contract as the
web dashboard. Passwords and JWTs are never stored in plain text: the server
hashes passwords with bcrypt and the app stores only the session in
`flutter_secure_storage`.

## Email/password

Point the app at the deployed dashboard origin:

```bash
flutter run \
  --dart-define=SETU_API_BASE_URL=https://your-phc-host.example \
  --dart-define=SETU_GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
```

For local Android emulator testing use the dashboard host reachable from the
emulator (usually `http://10.0.2.2:3000`); production authentication APIs must
use HTTPS. Existing provisioned workers can sign in with their email or worker
code. New mobile accounts are ASHA accounts and require a PHC code unless the
server sets `DEFAULT_SIGNUP_FACILITY_ID`.

## Google Sign-In

Use the value of `AUTH_GOOGLE_ID` from `../setudash/.env` as
`SETU_GOOGLE_SERVER_CLIENT_ID`. Do not commit `.env`, `AUTH_GOOGLE_SECRET`, or
any other secret. The client ID is configuration, not a secret, but pass it at
build time so the same dashboard environment is used.

The server accepts the web audience plus the optional
`GOOGLE_MOBILE_CLIENT_ID`. Google accounts must already be provisioned against
an active Worker email, matching the web dashboard policy.

For Android, register package `com.example.setu` and the SHA-1 fingerprints for
debug/release in Google Cloud. For iOS, create an iOS OAuth client, register its
reversed client ID URL scheme in `ios/Runner/Info.plist`, and pass the iOS
client ID as `SETU_GOOGLE_CLIENT_ID`:

```bash
flutter run \
  --dart-define=SETU_API_BASE_URL=https://your-phc-host.example \
  --dart-define=SETU_GOOGLE_CLIENT_ID=YOUR_IOS_CLIENT_ID.apps.googleusercontent.com \
  --dart-define=SETU_GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
```

## Offline behavior

After one successful login, the encrypted session restores at startup. Local
patient entry, Human Gate, rule-engine calculation, ticket creation, and local
outbox work without internet. A stale access token is refreshed only when
online; failed offline refresh leaves the session and the local queue intact.
Logout always clears the local session even when the server cannot be reached.
