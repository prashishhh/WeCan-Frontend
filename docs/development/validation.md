# Foundation validation — 21 November 2026

## Browser preview and physical-device follow-up — 23 November 2026

At the user's request, added `web/index.html` as a local browser runner and recorded web support through Flutter's project metadata. The generator-created counter test and template brand icons were removed; existing app/test source and dependency versions were preserved. CI now checks a web build and includes the SDK fallback-font path in its sparse source checkout.

`flutter build web --release --no-pub --no-web-resources-cdn --dart-define-from-file=config/development.example.json` initially failed because the temporary sparse Flutter SDK omitted its default Roboto fallback file. Restoring `engine/src/flutter/txt/third_party/fonts` in the SDK fixed it; the release web build then succeeded in 38.1 seconds. No custom project font dependency or asset was introduced.

The built files were served with `python3 -m http.server 7357 --bind 127.0.0.1 --directory build/web`. The browser visibly rendered the foundation screen, and pressing **Verify foundation** showed **Foundation ready. No backend connection required.** The static server remains available at `http://127.0.0.1:7357`; it is not published or exposed on the LAN. The iPhone Duo simulator remains shut down, and no Flutter debug compiler is needed for this static preview.

A physical iPhone running iOS 27.0 was detected and successfully paired through Xcode's `devicectl`. After owner interaction, Developer Mode was confirmed **enabled**. At the last signing check, no development team was configured and no valid signing identity had been available. Native installation remains unverified pending the owner's Apple Account/Personal Team setup; no signing identity, production team or credentials were invented. After adding the web runner, the final format gate passed (30 files, 0 changes), strict analysis passed with no issues, and all 14 existing unit/widget tests passed again.

## Simulator follow-up — 23 November 2026

Xcode was updated to **27.2**, its license/setup completed, and **iOS 27.1** runtime installed. The iPhone Duo simulator booted successfully. `flutter run --no-pub -d 2956525B-653D-4BD1-ACBB-17973707EDFB --dart-define-from-file=config/development.example.json` completed the iOS simulator debug build (168.7 seconds), installed the app, and connected to the Dart VM service. A simulator display capture visually confirmed the WE CAN foundation screen and verification button rendered. Xcode 27 displays simulators through Device Hub. This supersedes the earlier simulator blocker; Android and physical-device/release verification remain outstanding. Device integration and native Swift tests were not run in this follow-up.

## Toolchain and audit

The workspace started empty, without a Git repository, Flutter/Dart installation, application source or confidential specification PDF. No existing functionality or user edits were replaced. A main-branch Git repository was initialized; no commits, remote, publication or deployment were created.

The official release manifest and bundle URLs returned HTTP 404. A temporary sparse checkout of the official Flutter `stable` branch recovered the toolchain:

- Flutter **3.50.1**, framework `ae9b586f34a8443573f82ef57c3bf914a908cbf7`.
- Engine `4d35714800b9266b6693a58e1225ecd7e9e45ed7`.
- Bundled Dart **3.14.0**, DevTools **2.61.0**.
- SDK `/tmp/we_can_flutter_sdk`; package cache `/tmp/we_can_pub_cache`.

These temporary paths are session conveniences, not project dependencies. Install the pinned SDK persistently for ongoing work. The SDK is not added permanently to the user's shell PATH. Commands below used the absolute SDK executables, `CI=true`, `FLUTTER_SUPPRESS_ANALYTICS=true`, and the temporary `PUB_CACHE`.

## Exact direct dependencies

| Package | Resolved version |
| --- | --- |
| flutter_riverpod | 3.5.0 |
| go_router | 18.1.4 |
| dio | 5.11.1 |
| intl | 0.20.3 |
| material_ui | 1.11.1 |
| cupertino_ui | 1.1.7 |
| flutter_lints (dev) | 6.0.0 |
| flutter, flutter_localizations, flutter_test, integration_test | SDK packages from Flutter 3.50.1 |
| riverpod_lint (native analyzer plugin) | 3.2.0, pinned in analysis_options.yaml |

`pubspec.lock` contains exact application dependency versions and archive checksums and is not ignored. The native analyzer plugin uses its own analyzer-managed resolution; its entry point version is explicitly pinned. No annotation/generator/build_runner packages are needed for handwritten providers. Current custom_lint 0.8.1 uses analyzer 8; current Riverpod lint uses analyzer >=13 <15 and the native plugin API, so custom_lint was not installed. Mocktail is unnecessary because a test HttpClientAdapter provides deterministic networking.

## Executed checks

| Command | Actual result |
| --- | --- |
| `flutter --version` | Flutter 3.50.1 stable / Dart 3.14.0 confirmed |
| `flutter create --no-pub --project-name we_can --org com.example.wecan --platforms=android,ios --empty .` | Succeeded; existing foundation Dart, pubspec and documentation preserved |
| `flutter doctor -v` | Completed, reported issues in 3 categories: temporary SDK absent from PATH, Android SDK absent, and incomplete Xcode platform tooling/CocoaPods |
| `flutter pub get` | Succeeded; lockfile generated |
| `flutter pub get --enforce-lockfile` | Succeeded; reproducible dependency resolution confirmed |
| `flutter gen-l10n` | Succeeded; English localization generated |
| `dart run tool/prepare_localizations.dart` | Succeeded; documented SDK delegate-import repair, also rerun after formatting to check idempotence |
| `dart format .` | Succeeded; all Dart source formatted |
| `dart format --output=none --set-exit-if-changed .` | Passed, 30 files / 0 changes on final run |
| `flutter analyze` | Initial run exposed SDK Material/delegate deprecations and two import issues; corrected without suppressing diagnostics |
| `flutter analyze --no-pub --fatal-infos` | Passed, no issues, including native Riverpod analyzer plugin |
| `flutter test` | Initial 13 unit/widget tests passed |
| `flutter test --no-pub` | Final suite: **14 passed** after Material migration and addition of real-entry-point bootstrap test |
| `flutter build apk --debug --no-pub` | Attempted; failed: no Android SDK found |
| `flutter build ios --debug --no-codesign --no-pub` | Attempted; failed because Xcode supplied no build destination/settings |
| `xcodebuild -list -project ios/Runner.xcodeproj -json` | Succeeded; Runner project/configurations/schemes load |
| `xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -configuration Debug -sdk iphoneos -showBuildSettings -json` | No destinations for scheme Runner; did not produce build settings |
| `xcodebuild -showdestinations -workspace ios/Runner.xcworkspace -scheme Runner` | Confirmed ineligible destination: **iOS 26.2 is not installed**; install it in Xcode Settings → Components |

The native build and device-integration checks have **not passed**. Xcode headers/SDK listings alone do not establish a usable platform destination. CocoaPods is absent; this generated project uses Flutter's Swift Package Manager integration. No signing or platform component installation was attempted. There is no available configured Android/iOS device, so the device integration smoke test and native Swift host test were not run. The GitHub workflow is provided but has not run remotely. It checks out the official Flutter 3.50.1 source tag, verifies the exact framework commit, and caches SDK artifacts and pub dependencies, avoiding the release-manifest endpoint that failed locally.

## Coverage and review

The 14 unit/widget tests cover the real main/bootstrap entry point and ProviderScope configuration, initial screen and named route, unknown-route recovery, development/production/staging configuration, enabled/disabled button behavior, Dio status/transport mapping, cancellation, injected JSON transport, log redaction, both themes/contrast and a small viewport with 200% system text scaling. No live backend or arbitrary timing delays are used.

Flutter 3.50's localization generator still emits deprecated SDK Material/Cupertino delegates. The documented post-generation import repair uses the official UI packages, without editing the SDK or suppressing analyzer diagnostics. Application delegate composition also explicitly uses the new packages so automatic generation during builds cannot change runtime localization wiring. Remove the repair when a future pinned SDK fixes its generator.

The app has one foundation screen and a router fallback, no startup HTTP calls, fake authentication or product-feature implementations. Development IDs and absent launcher branding are documented. Template Flutter launcher logos were removed; Android uses an OS-provided default icon, and iOS awaits an approved app icon. No unapproved font, logo or stock imagery is included.

Source/config review found no real secrets, credentials, backend endpoint, signing keys or confidential specification content. Local JSON, environment files, keys and the named specification PDF are ignored. Native platform source and the lockfile remain available for the first reviewed commit.

## Next checks on a configured machine

1. Install Android SDK/JDK and accept licenses; install the missing Xcode iOS platform component and a simulator/device.
2. Run the README generation/quality sequence, then `flutter build apk --debug --no-pub` and `flutter build ios --debug --no-codesign --no-pub`.
3. Run `flutter test integration_test -d <device-id>` and the native RunnerTests target.
4. Obtain approved production IDs, branding, API/session contracts and navigation before starting an application feature.
