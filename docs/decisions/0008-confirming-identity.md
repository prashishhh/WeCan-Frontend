# 0008 — Confirm who it is by signing in once more

Proposed on 2026-12-29 · Owner — frontend maintainers

## Context

The backend takes the most careful steps, such as deleting the account or removing a way to sign in, only from somebody who signed in during the last ten minutes. It answers `recent_sign_in_required` otherwise. A phone left open on a table must not be enough.

## Decision

1. The app does not count the ten minutes. It sends the step, and only when the backend refuses it asks the person to sign in once more. The step then goes on by itself.
2. Signing in happens on the backend's own page in the system's browser sheet, as in [decision 0001](0001-browser-sign-in.md). The app still never sees a password.
3. `LoginRepository.confirmIdentity` compares the account that signed in with the one on the phone. When it is another one, the new session is ended at once, nothing on the phone changes, and the step is not sent.
4. For the same account the new session replaces the old one, which is ended, so that the list of devices does not grow.
5. When the page is closed or fails, the old session stays.

## Alternatives

| Option | Why not |
| --- | --- |
| Asking for the password in the app | The app would see it, and accounts from Google or Apple have none |
| Face ID or a fingerprint | The backend cannot check it, so it proves nothing there |
| Always asking before these steps | Asks twice of somebody who has just signed in |

## Tradeoffs

- A sign-in makes a new session on the backend until the old one is ended. When ending it fails, it stays in "Your devices" and can be signed out there.
