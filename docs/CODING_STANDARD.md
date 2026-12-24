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

Features are named after the backend's: `login`, `registration`, `users`. Create a folder when it gets its first file. `foundation` is a temporary start screen and goes when the first real screen replaces it.

| Backend project | Here |
| --- | --- |
| Domain | `domain/` |
| Application | contracts in `domain/`, screen state in `presentation/` |
| Infrastructure | `data/` |
| Api (startup) | `app/` |

`lib/login_prototype.dart`, `lib/login_intro.dart` and `lib/we_can_logo.dart` are a separate visual prototype. They are exempt from these rules, and no app code may import them.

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

Configuration is compile-time and typed. Development defaults are safe; production must fail early if invalid. Define files contain public configuration only and do not protect secrets. Confirm platform identifiers, signing and environment endpoints before distribution.
