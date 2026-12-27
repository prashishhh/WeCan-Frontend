# Login — sign-in, session and sign-out

The app signs in on the backend's own page, as the backend's [SIGN_IN.md](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/login/SIGN_IN.md) requires. The app never shows a password field for signing in and never sees the password. See [decision 0001](../../decisions/0001-browser-sign-in.md).

## How the app signs in

1. **Sign in**, Continue with Apple or Continue with Google on Get started, Sign in on Verify code, or Create account at the end of sign-up, opens the sign-in route. The route is see-through, so the current screen stays under the browser sheet.
2. `RemoteLoginRepository` creates a PKCE verifier from 32 secure random bytes and a random `state` of the same size. It opens `/connect/authorize` with `client_id=wecan-app`, `redirect_uri=com.wecan.app:/oauth/callback`, `response_type=code`, `scope=profile:read sessions:manage offline_access`, the S256 challenge and, when known, `login_hint`.
3. The page opens in the system's secure browser sheet: ASWebAuthenticationSession on iOS and Custom Tabs on Android. The session is ephemeral: it shares no cookies with Safari or Chrome, and iOS shows no "wants to use … to sign in" prompt.
4. The page redirects to the return address. A reply whose `state` differs is refused and its code is never redeemed. See [What the page returns](#what-the-page-returns).
5. The code and verifier go to `/connect/token` (form-encoded). The answer is a 15-minute access token and a rotating refresh token.
6. A short welcome shows: "Welcome to" with the wordmark after a new account, "Welcome back" otherwise. Then home.

## What the page returns

`RemoteLoginRepository` checks `state` before it reads anything else.

| Reply | What the app does |
| --- | --- |
| `code` | Redeems it with the PKCE verifier |
| `error=access_denied`, or the phone's own Cancel or Done | Returns to the previous screen without a message |
| `password_reset=requested`, optional `login_hint` | Opens Reset your password, prefilled |
| `registration_code` | Continues sign-up for a new person from Apple or Google |
| Anything else | "Couldn't sign you in", with a retry |

## Apple and Google

The backend talks to Apple and Google, never the app. The app's two buttons add `provider=apple` or `provider=google` to the authorization request, so the browser goes straight to that provider. A backend that does not know the parameter ignores it and shows the page, where the person taps the provider again.

A person without an account comes back with `registration_code`. `RemoteLoginRepository` throws `SignUpNeeded` with the code and this request's verifier, and `ProviderHandoffScreen` in the registration feature exchanges them. When the reply also names the `provider`, signing in after sign-up goes straight back to it. See [SIGN_UP.md](../registration/SIGN_UP.md#sign-up-with-apple-or-google).

The buttons are white with a `#747775` border in light and dark mode, the same as on the page. The Apple logo is Apple's own artwork, with its margins. The Google "G" is rendered from Google's [branding file](https://developers.google.com/identity/branding-guidelines) at 1x to 4x, because its gradient uses blurs that `flutter_svg` cannot draw. Do not recolour, redraw or crop either.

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

In demo mode `DemoLoginRepository` signs in without the browser page. Until someone has signed in, Apple and Google act as for a new person and lead to sign-up. The session lives in memory and ends when the app closes.

## Before release

- Sign in with Apple must work whenever Google sign-in is offered (App Store guideline 4.8).
- Account deletion must be reachable in the app (guideline 5.1.1(v)); the backend's `users` feature provides it.
- The production issuer and the approved bundle identifiers replace the development values.

## Tests

`test/features/login` checks PKCE against the RFC 7636 example, every authorize parameter, that the redeemed verifier matches the challenge, a forged `state`, cancel, both hand-offs, refresh rotation, `invalid_grant`, sign-out online and offline, the welcome versions, retry and an ended session.
