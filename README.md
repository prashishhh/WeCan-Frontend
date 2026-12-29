# WE CAN — Flutter app

Life Happens Around You. Mobile frontend for CAN Technologies Pvt. Ltd., targeting Android and iOS. Discover → Connect → Plan → Experience.

The app opens with the WE CAN logo animation, then shows Get Started on a device that has not seen it before, then the "Get started with WeCan" screen (mobile number or email, Apple, Google, Sign in). From there people sign up, sign in or reset their password, using the API in [WeCan-Backend](https://github.com/prashishhh/WeCan-Backend).

## Prerequisites and setup

Use Flutter **3.50.1 stable**, with bundled Dart **3.14.0** (minimum Dart 3.13). GitHub checks use the same version and verify its exact commit; upgrade deliberately with dependency resolution, analysis, tests and platform builds. Install Xcode and iOS tools for iOS; install Android SDK/JDK and accept licenses for Android.

```sh
flutter doctor -v
flutter pub get
flutter gen-l10n
dart run tool/prepare_localizations.dart
dart format lib/core/localization/generated
flutter run --dart-define-from-file=config/development.example.json
```

Select a device with `flutter devices` and `flutter run -d <device-id>`. Development identifiers are `com.example.wecan.we_can` (Android) and `com.example.wecan.weCan` (iOS); obtain approved identifiers before distribution. No production signing is configured. Launcher branding is intentionally unset (Android uses its system default icon); approved store icons are future release work.

## Everyday preview and physical iPhone

Debug runs enable Device Preview with on-screen device, orientation, and theme controls. Release builds disable it. To serve these controls without a debugger, build with `flutter build web --debug --no-pub --no-web-resources-cdn --dart-define-from-file=config/development.example.json`, then serve `build/web` as below. Device Preview stays on 1.3.1 because 3.0.0 does not compile against the pinned Flutter SDK.

Use the [preview and device guide](docs/development/preview-and-devices.md). For the lowest ongoing laptop load, build once and serve static files locally:

```sh
flutter build web --release --no-pub --no-web-resources-cdn --dart-define-from-file=config/development.example.json
python3 -m http.server 7357 --bind 127.0.0.1 --directory build/web
```

Open [the local preview](http://127.0.0.1:7357). Rebuild and refresh after Dart/config changes; stop the server with Ctrl+C. Compilation still uses resources briefly, but no simulator or Flutter debug compiler stays running. For active editing with hot reload, use `flutter run -d chrome --web-port=7357 --dart-define-from-file=config/development.example.json` instead (stop the static server first). Web is a local development preview of the same mobile UI; native device behavior still needs iPhone testing.

For an iPhone, connect with USB, pair it for development, enable Developer Mode, and select your development team in Xcode. Then use `flutter devices` and `flutter run -d <iphone-device-id> --dart-define-from-file=config/development.example.json`. The guide covers owner-controlled signing steps. No simulator is required.

## Configuration

To try sign-up without the backend (on a phone or in Chrome), run a debug or profile build with `--dart-define=DEMO_REGISTRATION=true`: code `123456` verifies and opens About you, then Pick a username; `000000` shows "You already have an account", any other code is wrong. The usernames `taken`, `admin` and `wecan` are unavailable, and the password `password123456789` is refused as too common. Creating the account then signs in without opening the browser page; Sign in on Get started does the same. Continue with Apple or Google first acts as a new person and opens About you, with no password at the end; after that it signs in. For Forgot password, use `000000`, then Forgot password?: code `123456` works and the new password must be 15 characters or more. The demo session lasts until the app closes. Signing in opens the home page with sample people, plans and places; add `--dart-define=DEMO_NEWCOMER=true` to see it as somebody new. Release builds ignore both.

`APP_ENV`: development (default), staging, production. `API_BASE_URL`: absolute HTTP(S) endpoint; development defaults to the local backend at `http://127.0.0.1:5080/` (`http://10.0.2.2:5080/` on the Android emulator). Staging and production require an explicit HTTPS endpoint. `ENABLE_LOGGING`: literal true/false, default false; prohibited in production and effective only in debug builds. `PRIVACY_POLICY_URL` and `TERMS_OF_SERVICE_URL`: the legal pages linked from Get Started; HTTPS only, without credentials or fragments. Development defaults to nonresolving `.invalid` pages; staging and production must set real ones. The app opens only these two pages' hosts. `SUPPORT_EMAIL`: the address behind "Write to us"; staging and production must set a real one. No feature flags are necessary yet.

```sh
cp config/staging.example.json config/staging.local.json
# Edit API_BASE_URL to the agreed staging endpoint.
flutter run --dart-define-from-file=config/staging.local.json
flutter run --dart-define=APP_ENV=development --dart-define=ENABLE_LOGGING=true
```

Production examples intentionally fail validation until replaced. Defines are extractable from client binaries: never put secrets in them. Local JSON, signing files and `.env` files are ignored. The app does not perform requests at startup.

## Quality checks

```sh
bash tool/check.sh                              # everything GitHub checks except the secret scan and web build
flutter test integration_test -d <device-id>    # on a device
flutter build apk --debug
flutter build ios --debug --no-codesign
```

Localization uses Flutter `gen-l10n` followed by `tool/prepare_localizations.dart`; generated Dart is ignored and regenerated by Flutter tooling/CI. Riverpod uses handwritten typed providers; no `build_runner` or annotation workflow is required. Commit `pubspec.lock` for reproducible application dependencies and use `flutter pub get --enforce-lockfile` in CI.

## Organization

- `lib/app`: startup, routes and wiring.
- `lib/core`: configuration, localization, HTTP client, errors and logging.
- `lib/design_system`: fonts, text styles, colours, spacing, corners, themes and shared widgets. Documented in [docs/design/DESIGN.md](docs/design/DESIGN.md).
- `lib/features`: one folder per feature, split into `domain`, `data` and `presentation`.
- `test`: unit, widget and architecture tests; `integration_test`: device launch smoke test.
- `design`: source logo files the app's drawings are traced from. They are not shipped in the app.
- `assets`: files shipped in the app. `config`: safe environment examples. `web`: local browser runner.

Before adding code, read the [coding standard](docs/CODING_STANDARD.md) and start from the [feature template](docs/FEATURE_TEMPLATE.md). Background: [architecture](docs/architecture/overview.md), [decisions](docs/development/decisions.md) and [roadmap](docs/development/roadmap.md).

## Flutter 3.50 localization compatibility

This SDK deprecates the old Material/Cupertino libraries but its `gen-l10n` template still imports their legacy delegates. The small, idempotent preparation script replaces that single generated import with the official package delegates. Run it after `pub get` or `gen-l10n`, then format generated output and analyze with `--no-pub`. No analyzer diagnostics are suppressed. App delegate composition explicitly uses the new packages, including when Flutter regenerates files during builds. Remove the repair once the SDK generator is updated. `material_ui` and `cupertino_ui` are the official framework UI libraries, not additional state-management frameworks.
