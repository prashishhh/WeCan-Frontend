# Login — sign-in, session and sign-out

The app signs in on the backend's own page, as the backend's [SIGN_IN.md](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/login/SIGN_IN.md) requires. The app never shows a password field for signing in and never sees the password. See [decision 0001](../../decisions/0001-browser-sign-in.md).

## How the app signs in

1. **Sign in** on Get started or Verify code, or Create account at the end of sign-up, opens the sign-in route. The route is see-through, so the current screen stays under the browser sheet.
2. `RemoteLoginRepository` creates a PKCE verifier from 32 secure random bytes and a random `state` of the same size. It opens `/connect/authorize` with `client_id=wecan-app`, `redirect_uri=com.wecan.app:/oauth/callback`, `response_type=code`, `scope=profile:read sessions:manage offline_access`, the S256 challenge and, when known, `login_hint`.
3. The page opens in the system's secure browser sheet: ASWebAuthenticationSession on iOS and Custom Tabs on Android. The session is ephemeral: it shares no cookies with Safari or Chrome, and iOS shows no "wants to use … to sign in" prompt.
4. The page redirects to the return address. A reply whose `state` differs is refused and its code is never redeemed. `access_denied` (closed page, or cancelled at the five-device limit) returns to the previous screen.
5. The code and verifier go to `/connect/token` (form-encoded). The answer is a 15-minute access token and a rotating refresh token.
6. A short welcome shows: "Welcome to" with the wordmark after a new account, "Welcome back" otherwise. Then home.

## Forgot password

"Forgot password?" on the page returns with `password_reset=requested` instead of a code; after the `state` check the app opens its own reset screens. See [PASSWORD_RESET.md](PASSWORD_RESET.md).

## Session

| Token | Where it lives |
| --- | --- |
| Refresh token | `SessionVault`: Keychain, `unlocked_this_device`, never backed up or synced; Android encrypted storage |
| Access token | Memory only |

- A stale access token (within a minute of expiry) is renewed with the refresh token. One renewal runs at a time and every caller shares it, so a rotating refresh token is never spent twice; spending one twice would end the whole session on the server.
- `invalid_grant` means the session was signed out elsewhere, replaced at the device limit, or passed 30 idle or 90 total days. The app forgets it and returns to Get started with "You were signed out".
- A 401 from the API renews once and retries once.
- At launch, a stored refresh token skips Get started and opens home without a welcome.

## Sign-out

`DELETE /api/v1/sessions/current` ends this device's session on the server. The local session is forgotten even when the server cannot be reached; the server then ends it after 30 days unused.

## Platform setup

- **iOS.** No URL scheme is registered: ASWebAuthenticationSession receives the redirect itself.
- **Android.** `flutter_web_auth_2`'s `CallbackActivity` is registered for the `com.wecan.app` scheme only, with an empty `taskAffinity`.
- The return address must match the backend's `TokenServer:RedirectUris`.

## Data and logs

Tokens, codes, verifiers and the account's name never reach a log: `TokenSet`, `Pkce` and `Account` hide their values in `toString`, and `ApiClient` errors carry no bodies. The backend holds OpenIddict's own logs at Warning for the same reason.

## Demo mode

In demo mode `DemoLoginRepository` signs in without the browser page. The session lives in memory and ends when the app closes.

## Before release

- Sign in with Apple must work whenever Google sign-in is offered (App Store guideline 4.8).
- Account deletion must be reachable in the app (guideline 5.1.1(v)); the backend's `users` feature provides it.
- The production issuer and the approved bundle identifiers replace the development values.

## Tests

`test/features/login` checks PKCE against the RFC 7636 example, every authorize parameter, that the redeemed verifier matches the challenge, a forged `state`, cancel, refresh rotation, `invalid_grant`, sign-out online and offline, the welcome versions, retry and an ended session.
