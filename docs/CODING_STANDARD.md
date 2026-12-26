# Frontend coding standard

The Flutter counterpart of the [backend standard](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/CODING_STANDARD.md). Both repositories use the same feature names and operation names, so a screen can be traced to its endpoint. Start new work from the [feature template](FEATURE_TEMPLATE.md).

## 1. Where code goes

```text
lib/
  main.dart         entry point only
  app/              startup, routes, connecting contracts to implementations
  core/             config, errors, localization, logging, network
  design_system/    tokens, theme, shared widgets
  features/
    <feature>/
      domain/                    entities, rules, repository contracts
      data/                      API requests, DTOs, repository implementations
      presentation/<operation>/  screen, its widgets, its state
```

Features are named after the backend's: `login`, `registration`, `users`. `welcome` is app-only: the launch animation and Get Started. Create a folder when it gets its first file. `registration` has `presentation/start` (the "Get started with WeCan" screen) `presentation/verify` (Verify code), `presentation/about` (About you), `presentation/username` (Pick a username) and `presentation/password` (Create password, which also records the agreements), all built on the shared `StepScaffold`. Its `data/` holds `RegistrationApi` (start, verify-otp, resend-otp, personal details, the username steps, consents and completion) and `RegistrationVault`, which keeps the registration id and token in secure storage; screens never see the token.

`login` follows the backend's [SIGN_IN.md](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/login/SIGN_IN.md): the app never shows a password field for signing in. `RemoteLoginRepository` opens `/connect/authorize` in the system's secure browser sheet (ASWebAuthenticationSession on iOS, Custom Tabs on Android, ephemeral) with PKCE S256 and a random `state`, checks the `state` that comes back, and redeems the code at `/connect/token`. The rotating refresh token is kept in `SessionVault` (Keychain, this device only, while unlocked); the 15-minute access token stays in memory. Renewals are shared so a refresh token is never spent twice, and `invalid_grant` forgets the session. Signing out calls `DELETE /api/v1/sessions/current` and always forgets the local session. `presentation/sign_in` shows the welcome after signing in ("Welcome to" after a new account, "Welcome back" otherwise); `presentation/signed_in` is a placeholder until the home feature exists. The return address `com.wecan.app:/oauth/callback` must match the backend's `TokenServer:RedirectUris`.

| Backend project | Here |
| --- | --- |
| Domain | `domain/` |
| Application | contracts in `domain/`, screen state in `presentation/` |
| Infrastructure | `data/` |
| Api (startup) | `app/` |

## 2. Layer rules

`test/architecture/layer_test.dart` fails when one of these is broken.

| Code in | May use | Never |
| --- | --- | --- |
| `domain/` | plain Dart, `core/errors`, other `domain/` code | Flutter, Riverpod, Dio, `data/`, `presentation/` |
| `data/` | `domain/`, `core/` | widgets, `design_system/`, `presentation/` |
| `presentation/` | `domain/`, `core/` except `core/network`, `design_system/` | Dio, `data/` |
| `core/` | `core/` | everything else in the app |
| `design_system/` | `core/` | `app/`, `features/` |
| any feature | another feature's `domain/` | another feature's `data/` or `presentation/`, `app/` |

`presentation/` declares a provider for each contract it needs, and `app/` overrides it with the implementation from `data/`, as `bootstrap` already does for `appConfigProvider`.

## 3. Code conventions

Use snake_case files, PascalCase types, lowerCamelCase methods/variables and lowerCamelCase constants. Use package imports in `lib` and tests, ordered Dart → packages. Avoid cycles and cross-feature implementation imports. Public documentation should explain constraints and decisions, not repeat names.

Keep widgets small and immutable, with explicit constructor parameters and keys. Use local StatefulWidget state for controllers and ephemeral interactions; dispose controllers. Use theme roles and tokens from [the design system](design/DESIGN.md), never raw colours or font sizes, localized visible strings, semantic labels and normal system text scaling. Avoid large generic components and forced null unwraps.

Riverpod Provider supplies dependencies; Notifier owns synchronous shared state and AsyncNotifier owns asynchronous feature state when needed. AsyncNotifier failures must be handled explicitly. Widgets watch state and send intents; no requests in build methods. Handwritten providers keep this foundation small. Only introduce riverpod_annotation, riverpod_generator and build_runner for a concrete repeated generation need; evaluate matching versions and generated-file policy then. The maintained riverpod_lint 3.2.0 uses the native analysis_server_plugin API and supports analyzer 13–14 and Dart >=3.13. It is pinned in analysis_options.yaml and runs with analysis. custom_lint 0.8.1 targets analyzer 8 and is unnecessary for this plugin; do not combine those incompatible analyzer generations. Flutter lints and strict analyzer language modes are also required. No second state framework.

Translate transport exceptions once at the infrastructure boundary. Preserve useful status/category, the backend's error `code` (`AppException.code`) and stack; omit credentials, raw bodies, query strings, profile data and server exception messages from logs and end-user feedback. Log static event names and safe metadata only. Do not automatically retry writes. Treat cancellation separately. Never catch errors solely to return fake success.

Use injected dependencies or ProviderScope/ProviderContainer overrides in tests. Unit-test configuration and failure mapping; widget-test routes, user interaction, accessibility and layout. Network tests use adapters with no live backend. Device smoke tests belong in integration_test. Add tests for new branches or risky behavior, not empty placeholders.

Run `bash tool/check.sh` before review. Never suppress errors to get a green build. Keep dependency changes intentional and commit the app lockfile. Generated localization output comes from `flutter gen-l10n` followed by `dart run tool/prepare_localizations.dart` and Dart formatting; do not hand-edit it. No Riverpod build_runner command is applicable today.

Open outside pages only through `ExternalLinkOpener` (`lib/core/links`), which allows HTTPS pages on the configured hosts and nothing else. Keep only non-sensitive flags in `shared_preferences`; it is not encrypted.

Configuration is compile-time and typed. Development defaults are safe; production must fail early if invalid. Define files contain public configuration only and do not protect secrets. Confirm platform identifiers, signing and environment endpoints before distribution.

## 4. Performance

Target: every frame within budget (16 ms at 60 Hz, 8 ms on 120 Hz phones), on a low-end Android phone as well as an iPhone.

- **Animate with transitions.** Use `FadeTransition`, `ScaleTransition`, `SlideTransition`, or `AnimatedBuilder` with its `child`, so frames repaint without rebuilding. Never call `setState` on every frame. The design system's `PressFeedback` and `StaggeredEntrance` show the pattern; a test checks it.
- **Avoid offscreen layers in animations.** `Opacity` widgets, `ShaderMask`, `ColorFilter`, and clips with anti-aliasing (`ClipRRect`, `ClipPath`) over large areas force extra drawing passes. Prefer `FadeTransition`, decorations with `borderRadius`, and `Clip.hardEdge` where a clip is needed.
- **Blur sparingly.** `BackdropFilter` is the most expensive effect: at most one per screen, over a small area, inside a `ClipRect`.
- **Build less.** Use `const` widgets, split large `build` methods into small widgets, and watch only the provider state a widget needs (`select`).
- **Isolate constant motion.** Put a `RepaintBoundary` around anything that animates continuously, such as the logo intro, so the rest of the screen doesn't repaint.
- **Long lists are lazy.** Use `ListView.builder` or slivers for lists of unknown or large length.
- **Size images.** Decode images at the size they are shown (`cacheWidth` / `ResizeImage`), and prefer vector or painted graphics for the logo and icons.
- **No work in `build`.** No parsing, sorting, network, or file access during build; do it in a notifier and cache the result.
- **Measure, don't guess.** Check performance with `flutter run --profile` on a real device, and use the performance overlay and DevTools. Debug builds are slow by design and say nothing about real speed.
