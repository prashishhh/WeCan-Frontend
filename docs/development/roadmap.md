# Future frontend modules

Source: supplied product brief; confidential PDF unavailable. This list is planning context and implements no features. Initial market: Bharatpur–Chitwan, Nepal; keep locales, currency and timezone semantics extensible for international launch.

| Module | Future responsibility |
| --- | --- |
| registration | Sign-up steps: start, code, personal details, username, consents, password |
| login | Browser sign-in, password reset, devices and sign-in methods |
| users | Current user, name changes, account deactivation and deletion |
| discovery | People discovery, approved swipe interaction |
| connections | Mutual connections and connection lifecycle |
| chat | Messaging using the approved transport |
| vibe_now | Opt-in temporary availability and expiry |
| explore | Local businesses, cafés and local discovery |
| bookings | Booking requests and status |
| offers | Approved business offers |
| subscriptions | Entitlements using approved store/payment policy |
| notifications | Notification preferences and delivery integration |
| safety | Privacy, reporting, blocking and account safety |
| settings | Account, locale, privacy and preferences |

Done: [registration](../features/registration/SIGN_UP.md) [sign-in](../features/login/SIGN_IN.md) and [forgot password](../features/login/PASSWORD_RESET.md). Next, before release: Sign in with Apple and Google, and account deletion in `users`. Do not scaffold every module in advance.

Future dependencies are evaluated at the point of use: freezed/freezed_annotation for complex immutable unions; json_serializable/json_annotation for agreed DTOs; drift for an actual offline persistence requirement; cached_network_image and image_picker for media; web_socket_channel only if the chat contract requires it. Firebase, location and payment SDKs require separate approved integration work. flutter_secure_storage and flutter_web_auth_2 are in use for sign-up and sign-in.
