# Registration — sign-up in the app

Sign-up runs as native screens over the backend's `/api/v1/registration` routes, as specified in the backend's [registration design](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/registration/REGISTRATION_DESIGN.md) and [OpenAPI contract](https://github.com/prashishhh/WeCan-Backend/blob/main/contracts/openapi.json). The server decides every next step; the app only opens the step it names.

## Steps

| Screen | Folder | Calls | Next |
| --- | --- | --- | --- |
| Get started with WeCan | `presentation/start` | `POST start` with an `Idempotency-Key` | Verify code |
| Verify code | `presentation/verify` | `POST verify-otp`, `POST resend-otp` | The step the server names |
| Step 1 of 3 · About you | `presentation/about` | `PUT personal-details` | Pick a username |
| Step 2 of 3 · Pick a username | `presentation/username` | `POST username-suggestions`, `GET username-availability`, `PUT username` | Create password |
| Step 3 of 3 · Create password | `presentation/password` | `GET progress`, `PUT consents`, `POST complete` | [Sign in](../login/SIGN_IN.md) |

Phone numbers are sent in E.164 form and receive their code on WhatsApp; email addresses receive it by email. A resumed sign-up (`registrationPending`) starts again at About you, and the server answers with the step after it. `accountExists` offers sign-in instead.

## Entering the code

- The code boxes are one field with the one-time-code autofill hint and a number keyboard, so iOS can offer a code from Messages or Mail. iOS never autofills from WhatsApp.
- Typing or pasting into the boxes keeps only the digits; the sixth digit submits.
- **Paste code** reads the clipboard once, only when tapped; the screen never reads it on its own. Exactly six digits, spaces ignored, fill the boxes and submit, which suits WhatsApp's "Copy code" button. Anything else shows "No code found to paste". iOS may ask the person to allow the paste.

## Rules checked before sending

- **About you.** Full name and display name are trimmed and required. The person must be 18 or older on the server's calendar date; the date wheel never allows a future date.
- **Username.** 3 to 30 characters of `a-z`, `0-9`, `_` and `.`. Availability is checked 400 ms after typing stops, the previous check is cancelled, and a 429 pauses checks for the server's `Retry-After`.
- **Password.** 15 to 128 characters, counted like the server (UTF-16). The server also refuses common passwords (`password_blocked`).

## Agreements

The Create password step records the agreements; there is no separate page. The line above Create account links the exact Terms of Service and Privacy Policy versions from `GET progress`. Tapping Create account sends every decision with `PUT consents`: terms `accept`, privacy `acknowledge`, and marketing `accept` or `decline` from an opt-in that starts off. Then it calls `POST complete`. If a version changed in between (`consent_outdated`), the new versions are loaded and the person is asked to tap again. See [decision 0004](../../decisions/0004-agreements-on-password-step.md).

## Errors

| Answer | What the person sees |
| --- | --- |
| 401 | "Your session expired", back to Get started |
| `step_required` | Back to About you |
| `username_unavailable` | Back to Pick a username |
| `identity_conflict` | "You already have an account", sign in instead |
| `review_required` | The team has to look at the sign-up first |
| `age_ineligible`, `registration_expired` | The stored sign-up is forgotten |
| 429 | A wait message using `Retry-After`, capped at one hour |
| Anything else | A connection message; no server text is ever shown |

## Data and logs

- `RegistrationVault` keeps the registration id and the registration token in the Keychain (`unlocked_this_device`, not backed up) or Android's encrypted storage. Screens never see the token; it is sent only as a Bearer credential by `RegistrationApi`.
- The token is forgotten on 401, after completion, and when the sign-up expires.
- The address the sign-up started with is held in memory only, to prefill signing in afterwards.
- Codes, tokens, names, addresses and passwords never reach a log. `PersonalDetails` hides its values in `toString`.

## Demo mode

`--dart-define=DEMO_REGISTRATION=true` in a debug or profile build replaces the backend with `DemoRegistrationRepository`. Release builds ignore it ([decision 0003](../../decisions/0003-demo-mode.md)). Code `123456` verifies, `000000` answers "account exists"; usernames `taken`, `admin` and `wecan` are unavailable; `password123456789` is refused as too common.

## Tests

- `test/features/registration`: the API's paths, headers and bodies through a fake HTTP adapter, the vault, every screen's states and errors, and the demo.
- `test/flows/sign_up_and_sign_in_flow_test.dart`: the whole journey through the real router.
