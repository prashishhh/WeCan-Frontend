# 0001 — Sign in on the backend's page in the system browser sheet

Accepted by the owner on 2026-12-26 · Owner — frontend maintainers

## Context

The backend's [decision 0003](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/decisions/0003-token-issuance.md) issues tokens from WeCan's own authorization server with the authorization code flow and PKCE only. There is no password grant. The app needed a way to reach that page that is secure, accepted by the App Store, and pleasant.

## Decision

1. Open `/connect/authorize` with [flutter_web_auth_2](https://pub.dev/packages/flutter_web_auth_2) 6.1, which uses ASWebAuthenticationSession on iOS and Custom Tabs on Android, as [RFC 8252](https://www.rfc-editor.org/rfc/rfc8252) (OAuth for native apps) recommends.
2. Use an ephemeral session. The page keeps no sign-in cookie, so nothing is lost, and iOS skips its consent prompt.
3. Build PKCE and the token requests in Dart over the existing `ApiClient`, with [crypto](https://pub.dev/packages/crypto) 3.0 for SHA-256, instead of a full OAuth SDK. The flow is small, and keeping it in our code keeps it testable.
4. Use the private-use return address `com.wecan.app:/oauth/callback`, already configured on the backend.

## Alternatives

| Option | Why not |
| --- | --- |
| A sign-in form drawn in the app | Needs the password grant, which the backend refuses on purpose; the app would handle passwords. |
| An embedded WebView | Users cannot verify the page; RFC 8252 forbids it; Google refuses it for its sign-in. |
| flutter_appauth | Fine, but hides the token exchange in native code and adds a larger dependency for the same flow. |

## Tradeoffs

- The page is styled by the backend, so it must be kept close to the app's look.
- A browser sheet feels slightly less native than an in-app form. Passkeys can shorten it later.
