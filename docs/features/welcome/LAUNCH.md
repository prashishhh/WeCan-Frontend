# Welcome — launch and Get Started

The `welcome` feature is app-only: the backend has no counterpart. It opens the app and hands over to the right screen.

## How the app opens

1. The native splash shows the pale launch background (`#F5F5F7`) in light and dark mode, so nothing flashes before Flutter draws.
2. `LaunchScreen` plays the logo animation (`BrandIntro`).
3. A person new to this device sees Get Started. Continue records that it was seen.
4. The router then asks the login feature whether a session is stored. Signed in: home. Otherwise: "Get started with WeCan", where registration and sign-in begin.

The launch flow always uses the light theme, because the logo and wordmark are drawn for a light background.

## Data

`WelcomeRepository` stores one flag on the device with `shared_preferences`: whether Get Started was completed. It is not personal data and never leaves the device. Removing the app shows Get Started again, which is intended.

## Tests

`test/features/welcome` covers the first and returning launch, and the flag's storage.
