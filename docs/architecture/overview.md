# Architecture

Use feature-first organization with Clean Architecture-inspired MVVM, Riverpod and repository contracts. Keep the number of layers proportional to real behavior.

```text
presentation → domain contracts ← data implementations
                       ↑
                app composition
```

Domain code uses plain Dart entities and repository interfaces; it never imports Flutter, Dio, DTOs or infrastructure providers. Data sources own transport DTOs, serialization and mapping. Repository implementations translate data into domain types. Presentation owns widgets, immutable UI state and Riverpod Notifier/AsyncNotifier ViewModels. ViewModels depend on repository contracts through injected providers. Meaningful business workflows may have use cases; getters and setters do not need them.

Screens keep short-lived form state locally (for example the start-registration form) and hand finished input to callbacks or Riverpod notifiers; features add domain and data layers only when they talk to storage or the backend. Riverpod supplies configuration, logging, Dio, API client and router. Provider disposal closes Dio and disposes the router. No mutable service singleton is used.

The enforced import rules are in the [coding standard](../CODING_STANDARD.md#2-layer-rules). `app/` is the composition boundary and imports data implementations to wire them. Feature A must not import feature B's implementation; use explicit domain contracts or app coordination. Prefer composition and direct dependencies over shared base classes.

## Transport and errors

One Dio provider configures URL, JSON expectations and timeouts. `ApiClient` supports generic responses, cancellation, explicit HTTP methods and per-request headers, with no assumed response envelope or retry policy. Credentials are added by the feature that owns them: the registration token by `RegistrationApi`, the access token by the login feature ([SIGN_IN.md](../features/login/SIGN_IN.md)). Requests must use relative API paths. Redirect following is disabled. Token renewal is coordinated once, in `RemoteLoginRepository`. Add correlation handling only after the API contract defines it. No requests are made at startup.

The transport maps Dio failures once into `AppException` carrying an `AppFailure` category and optional HTTP status. It preserves the stack without retaining raw request/server data. Cancellation is separate from connectivity failure. 400/422 are provisional validation categories, not invented server codes. Presentation must translate categories into approved localized messages; never display exception text. Future repositories may expose domain outcomes where needed without adding a redundant exception hierarchy.

## Routing and shell

The router owns route construction, names and fallback handling: launch, the sign-up steps, sign-in and the signed-in home. Launch opens home when a session is stored, otherwise Get started. Screens receive callbacks and never navigate by themselves, so features stay independent of each other's routes. A ShellRoute and tab scaffold wait until navigation is approved.

Planned groupings: login, registration, users, discover, connections, vibe-now, explore, bookings, profile and settings. These are proposals, not registered routes or approved navigation. Additional modules are in the roadmap.

## Design and localization

Global design-system widgets represent reusable visual behavior with constructor properties; feature-specific cards and interaction widgets remain in their feature. Material 3 ColorScheme supplies semantic foreground/background pairs, focus/hover/pressed/disabled states and platform fonts. Provisional seed, typography, spacing and radius tokens are replaceable. Keep system text scaling enabled, minimum touch targets at least 48 logical pixels, contrast at least 4.5:1 for normal text and 3:1 for large text. Test new colors and states; generated colors are not a substitute for accessibility review.

English ARB is the source of visible strings. Add reviewed `app_ne.arb` (or another locale) when ready, regenerate, and test layout/directionality. Format dates and numbers using the active locale and `intl`; specify currency codes and explicit timezone semantics from the contract. Never assume Nepal time for international users.

## Adding a feature

1. Agree behavior, navigation, API contract, privacy expectations and acceptance tests.
2. Start under `features/<feature>/presentation`; add domain and data only when needed.
3. Define backend-independent repository contracts and entities before transport implementation.
4. Wire data implementations in app composition; override contracts with test doubles in tests.
5. Add localized strings, approved routes, ViewModel tests and widget tests for actual behavior.

Take DTOs from the backend's [OpenAPI contract](https://github.com/prashishhh/WeCan-Backend/blob/main/contracts/openapi.json) rather than inventing envelopes.
