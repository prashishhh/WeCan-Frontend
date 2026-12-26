# 0002 — Keep the refresh token in the Keychain and the access token in memory

Accepted with sign-in on 2026-12-26 · Owner — frontend maintainers

## Context

Sign-in ([0001](0001-browser-sign-in.md)) returns a 15-minute access token and a refresh token that rotates on every use and lasts up to 90 days. Someone who copies the refresh token can act as the person until the session ends.

## Decision

1. Store only the refresh token, with [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) 11: the Keychain with `unlocked_this_device` on iOS, so it is unreadable while the phone is locked and never leaves this device in backups or iCloud; encrypted storage on Android.
2. Keep the access token in memory. It is never written to disk.
3. Run one renewal at a time and share it, because the server ends the whole session when a rotated token is replayed after 30 seconds.
4. Forget everything on `invalid_grant` and on sign-out, even when the server cannot be reached.

## Alternatives

| Option | Why not |
| --- | --- |
| shared_preferences | Plain files, readable from unencrypted backups. |
| Storing the access token too | Saves one refresh per launch but puts a usable credential on disk. |
| No storage, sign in each launch | Safe but makes people type the password every time they open the app. |

## Tradeoffs

- Each cold start spends one refresh. That is cheap and keeps the server's idle clock honest.
- A jailbroken device can still read the Keychain. Device binding (backend release blocker in decision 0003) addresses that later.
