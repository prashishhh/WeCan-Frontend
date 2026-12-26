# 0004 — Record the agreements on the Create password step

Accepted by the owner on 2026-12-25 · Owner — frontend maintainers

## Context

The backend requires the Terms of Service to be accepted and the Privacy Policy acknowledged, by exact version, before `POST complete`. A separate Agreements page with two required ticks made sign-up four steps.

## Decision

1. The Create password step shows "By creating an account, you accept the Terms of Service and confirm you've read the Privacy Policy." above the button, with each name linking to the exact version from `GET progress`.
2. Create account sends `PUT consents` with terms `accept` and privacy `acknowledge`, then `POST complete`. The server records the times.
3. Marketing email is a separate opt-in tick that starts off and is sent as `accept` or `decline`.
4. A `consent_outdated` answer loads the new versions and asks for another tap, so nobody accepts a version they were not shown.

## Tradeoffs

- Agreement by action instead of a tick is the common pattern in app stores and is valid because the links sit directly above the button that performs the action. The owner should confirm the wording with legal advice before launch.
