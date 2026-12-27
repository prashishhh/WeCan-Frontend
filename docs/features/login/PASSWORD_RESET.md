# Login — forgot password

A person who forgot their password resets it in three native screens, in the same frame as sign-up (`StepScaffold`, steps 1 to 3), then signs in again on the backend's page. The backend contract is its `docs/features/login/PASSWORD_RESET.md`.

## How it starts

- **From the sign-in page.** "Forgot password?" on the backend's page returns to `com.wecan.app:/oauth/callback?password_reset=requested&state=…&login_hint=…` instead of `?code=`. `RemoteLoginRepository.signIn` checks `state` first, exactly as for a code, then throws `PasswordResetRequested` with what was typed there (or the hint the app sent). The browser sheet is already closed; `SignInScreen` replaces itself with Reset your password. Nothing is redeemed.
- **From Verify code.** When a sign-up number or email already has an account, the panel offers Sign in and Forgot password?, which opens the reset prefilled.

## Screens and routes

All three routes are anonymous: no access or registration token is sent.

| Screen | Call | Answer |
| --- | --- | --- |
| Reset your password (`/reset`) | `POST /api/v1/password-reset/start` `{"login"}` | 202 with `resetId`, `maskedDestination`, `deliveryChannel`, code lifetime (600 s) and resend wait (60 s) |
| Enter the code (`/reset/code`) | `POST /api/v1/password-reset/verify-otp` `{"resetId","otp"}` | 200 with the one-use `resetToken` |
| Choose a new password (`/reset/password`) | `POST /api/v1/password-reset/complete` `{"resetToken","password"}` | 200 `passwordChanged` |

- **Step 1** takes an email address or a mobile number; a number without `+` is read as Nepal (+977). The next screen always says "If an account exists, we sent a code to …", because the server never says whether one does.
- **Step 2** reuses the sign-up code parts from the design system: `CodeInput` (six boxes, one-time-code autofill, paste into the boxes) and `PasteCodeButton` (reads the clipboard once, only on tap). Resend calls start again with the same login after the server's wait; the earlier code stops working.
- **Step 3** follows the sign-up password rule, 15 to 128 characters, with show/hide and a strength hint that favours a few words together. After success, the two WE CAN characters from the launch animation drop in and high-five with a small burst of confetti, then "Password changed!", the note that every device was signed out and "Sign in with new password" rise in below (reduced motion shows the finished scene at once). After 3 s, or on the button, Get started opens with the sign-in page on top, prefilled with the same login.

Steps 2 and 3 open only from the step before them; a reload returns to step 1. Back from step 2 or 3 starts again at step 1 with the same text.

## Errors

| Answer | Shown |
| --- | --- |
| 429 | "Too many attempts…"; `Retry-After` is kept |
| 503 `delivery_unavailable` | "We couldn't send the code right now." |
| 400 `invalid_or_expired_code` | "Wrong or expired code." and the boxes empty |
| 400 `password_too_short` / `password_too_long` | The length rule; the token still works |
| 400 `password_blocked` | "This password is too common, pick another." |
| 400 `invalid_or_expired_reset_token` | "This reset expired, start again." and back to step 1 |

## Data and logs

The reset token lives only inside `RemotePasswordResetRepository`, in memory. It is dropped on success, on an expired-token answer, when step 1 sends a new code, and when the person leaves the reset (the controller is auto-disposed). The code and password pass straight to the API and are never stored or logged; `ResetCodeSent.toString` hides the `resetId`.

## Demo mode

`DemoPasswordResetRepository`: any email or number gets a code, `123456` is right, `password123456789` is too common. To get there, sign up with code `000000` ("You already have an account"), then Forgot password?. The demo sign-in has no browser page, so its Forgot password? link exists only against the real backend.

## Tests

`test/features/login/password_reset_repository_test.dart` checks each path and body, that no Authorization header is sent, `Retry-After`, `delivery_unavailable`, that only complete uses the token, that a refused password keeps it and an expired one drops it. `password_reset_screens_test.dart` covers the prefill, the vague promise, a bad entry, the outage, a wrong code, Paste code, Resend, a common password then success, and an expired reset. `remote_login_repository_test.dart` covers the hand-off and a forged `state`; the flow test runs the whole reset in demo mode.
