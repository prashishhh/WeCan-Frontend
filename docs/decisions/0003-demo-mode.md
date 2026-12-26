# 0003 — Demo repositories for trying the app without a server

Accepted by the owner on 2026-12-25 · Owner — frontend maintainers

## Context

The backend listens only on the developer's computer, which a real phone and the browser preview cannot reach. The owner needed to try every new screen on a phone.

## Decision

1. `--dart-define=DEMO_REGISTRATION=true` swaps `DemoRegistrationRepository` and `DemoLoginRepository` in at startup, in `lib/app/bootstrap.dart`. Screens and controllers are unchanged; only the repository behind the domain contract differs.
2. Debug and profile builds honour the define. Release builds always use the backend: `useDemoRegistration` returns false when `kReleaseMode` is true, and a test pins that.
3. Demo data is fixed and documented in the README, keeps nothing on disk, and contains no real personal data.

## Tradeoffs

- The demo can drift from the backend. The remote repositories have their own contract tests, so drift shows up as a demo bug, not a production one.
