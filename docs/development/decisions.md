# Setup decisions and open questions

Later decisions have their own records in [docs/decisions](../decisions).

## Audit

The directory was empty at inspection, was not a Git repository and contained no source, tests, assets, platform configuration, local edits or specification PDF. There was no existing functionality to preserve. A new main-branch Git repository was initialized without commits or a remote. No destructive reinitialization or Git reset was used. Product context is the supplied brief only; the confidential specification was not reviewed, copied or committed.

No Flutter/Dart executable was initially installed or available on PATH. Xcode was present; no Android SDK was found at the standard user location. Official release-manifest/bundle downloads returned 404; a temporary sparse checkout of the official Flutter stable branch was used for toolchain recovery.

## Decisions

- Flutter stable 3.50.1: pin CI and bundled Dart 3.14.0. Upgrade via reviewed dependency/toolchain changes.
- `we_can`: requested Dart application name. Android and iOS are product targets. A local browser runner was added at the user's request on 23 November 2026 to reduce reliance on the simulator; it is not a web portal or publication target.
- `com.example.wecan.we_can` (Android), `com.example.wecan.weCan` (iOS): generated development application identifiers, not approved for publication.
- Feature-first, MVVM-inspired Riverpod, repository contracts at real infrastructure boundaries. No business ViewModel is needed for static foundation content.
- Handwritten Riverpod providers; annotation/generator/build_runner overhead is not justified by this small dependency graph. riverpod_lint 3.2.0 is pinned through the native analyzer plugin configuration (Dart >=3.13, analyzer >=13 <15). custom_lint 0.8.1 targets analyzer 8 and is neither necessary nor compatible with that analyzer generation. Strict analyzer and flutter_lints remain required.
- Dio: single injectable client, no startup requests, token storage, retries or assumed API envelopes. No extra mocking dependency; a tiny HttpClientAdapter suffices.
- go_router: root plus error fallback; common scaffold is the minimal shell. No tabs or fake guards.
- Flutter 3.50 deprecated the SDK Material/Cupertino imports. Use official material_ui 1.11.1 and cupertino_ui 1.1.7. The SDK localization generator still emits legacy delegates; a documented, idempotent post-generation import repair keeps analysis clean without suppressing diagnostics. Remove it when the generator migrates.
- Material 3 provisional neutral palette and system fonts; no official logo/brand claim. Flutter template launcher logos were removed: Android uses the OS default icon; iOS has no app icon until an approved asset is provided. Native app labels use platform resources; in-app text uses ARB.
- Flutter gen-l10n with English ARB; translations require review. Generated output is regenerated, not tracked.
- Only reusable button and scaffold components are included because both are exercised. Loading/error components wait for real async behavior.
- No empty feature, storage, shared, asset or utility scaffolds. No code or dependency exists solely to reserve a directory.
- `.gitignore` protects local configuration, signing artifacts and the named confidential specification. App lockfile belongs in version control. No automatic deployment or Git commit.

## Unresolved approvals

| Decision | Status |
| --- | --- |
| Production Android application ID / Apple bundle ID | Owner approval required |
| Final branding, colors, typography, logo and assets | Not approved |
| Authentication | Decided: [0001 browser sign-in](../decisions/0001-browser-sign-in.md) and [0002 session storage](../decisions/0002-session-storage.md) |
| Navigation, deep links, auth redirects and tabs | Launch opens home when signed in; tabs and deep links are not approved |
| Backend API and errors | [OpenAPI contract](https://github.com/prashishhh/WeCan-Backend/blob/main/contracts/openapi.json) and [ERRORS.md](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/ERRORS.md). Hosted base URLs are not fixed |
| Chat transport and message lifecycle | Not selected |
| Analytics, crash monitoring, consent and data retention | Not selected |
| App signing, store accounts, release flavors and publication | Separate release work |

Compile-time environments are sufficient for foundation. Native build flavors become necessary only when approved separate app identities, signing or platform resources require them.
