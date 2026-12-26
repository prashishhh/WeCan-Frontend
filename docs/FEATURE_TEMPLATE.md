# Frontend feature template

Use this for each new operation, together with the [coding standard](CODING_STANDARD.md).

## 1. Fill in the brief

Write this in the task or pull request, not here.

| Decision | What to record |
| --- | --- |
| Feature and operation | The backend's names, for example `registration` / `SaveUsername` |
| Contract | Route, inputs, outputs and error codes from the backend's [OpenAPI contract](https://github.com/prashishhh/WeCan-Backend/blob/main/contracts/openapi.json) and feature page |
| Screen | Loading, empty, error and success states, and where each action leads |
| Private data | What is shown, what is stored on the device, what must never be logged |
| Open questions | Decisions that need the owner |

If the backend has no endpoint for something, stop and raise it. Do not invent one.

## 2. Files for one operation

Using SaveUsername as the example:

```text
lib/features/registration/
  domain/
    username.dart                       rules, plain Dart
    registration_repository.dart        contract
  data/
    save_username_dto.dart              request and response JSON
    api_registration_repository.dart    implementation using ApiClient
  presentation/save_username/
    save_username_screen.dart
    save_username_controller.dart       Riverpod Notifier with immutable state
test/features/registration/             same structure as lib
```

Then add the route in `lib/app/router`, connect the repository in `lib/app`, and put visible text in `lib/core/localization/app_en.arb`. Skip any layer the operation does not need.

## 3. Tests

- Domain: each rule, with accepted and rejected values.
- Data: request path, body and response mapping through a fake HTTP adapter.
- Controller: success, each expected error, and a repeated tap.
- Screen: every state, large text and a small screen.

## 4. Finish

1. Update the feature's page in `docs/features/<feature>/`, and add a record in `docs/decisions/` for any new dependency or security choice.
2. Extend `test/flows` when the change alters a journey across screens.
3. Run `bash tool/check.sh`. In the pull request, say what changed, which checks ran and what is still open.
4. Merge only when all three GitHub checks are green: Frontend standards, Android build and iPhone build.
