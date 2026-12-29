# Settings and safety

What reaches the person's phone, who can find them, how they sign in, where they get help, and how they leave. `settings` is app-only: it holds the page with the five words, help, and the way out. Everything else belongs to the feature the backend keeps it in: `discovery`, `login` or `users`.

The backend contracts are in [WeCan-Backend](https://github.com/prashishhh/WeCan-Backend/tree/main/docs/features).

**Status:** built with sample data. Connecting it means one class in `data/` for each repository below, and signing in with the scopes `discovery:use`, `sessions:manage`, `sign-in-methods:manage`, `account:deactivate` and `account:delete`. `LoginClient.scope` only asks for `sessions:manage` so far.

## The pages

Settings opens from the menu of the [profile](../discovery/PROFILE.md).

| Page | Address | What it does | Backend |
| --- | --- | --- | --- |
| Settings | `/settings` | Five words, each with how it stands | the reads below |
| Alerts | `/settings/alerts` | Six kinds of alerts, on or off | `GET`, `PUT /notifications/settings` |
| Quiet hours | `/settings/alerts/quiet-hours` | From when until when the phone stays silent | `GET`, `PUT /notifications/quiet-hours` |
| Privacy | `/settings/privacy` | Hide or show the profile, blocked people, Privacy Policy, Terms | `PUT /discovery/profile/visibility` |
| Blocked people | `/settings/privacy/blocked` | Unblock | `GET /blocks`, `DELETE /blocks/{userId}` |
| Sign-in | `/settings/sign-in` | Password, Google and Apple | `GET /account/sign-in-methods`, `DELETE …/{provider}` |
| Add a password | `/settings/sign-in/password` | For an account opened only with Google or Apple | `POST /account/sign-in-methods/password` |
| Your devices | `/settings/sign-in/devices` | Sign out one, or all others | `GET /sessions`, `DELETE /sessions/{id}`, `/sessions/others` |
| Help | `/settings/help` | The police first, then helplines, advice and an address | none |
| Leave | `/settings/leave` | Sign out, take a break, delete the account | none |
| Take a break | `/settings/leave/break` | Hides the account until the next sign-in | `POST /account/deactivation` |
| Delete account | `/settings/leave/delete` | Deletes it after 30 days | `POST /account/deletion` |
| Goodbye | `/farewell` | How to come back. It opens only after leaving | none |
| From our team | `/notices/<id>` | A warning, or content that was removed. Notifications lead to it | `GET /account/notices/{noticeId}` |

## Rules

- **The settings page never waits.** Its words are there at once. A line that could not be read only says what the page is for, so help and the way out also work without a connection.
- **Switches show the change at once** and save it behind that. The backend takes the settings as a whole, so of several quick changes only the last is still sent, and they never overtake each other. When saving fails, the page shows again what the backend has and says so.
- **Quiet hours** keep the time zone the backend sent. Two equal times are not sent, because the backend refuses them.
- **A blocked person** is shown with a letter and no photo; the backend sends none. Unblocking brings back neither the connection nor the chat, and the question before says so.
- **The last way in cannot be removed.** The page offers to add a password first, also when the backend answers `last_sign_in_method` because another device was faster.
- **Changing the password** goes through the [reset by code](../login/PASSWORD_RESET.md), which signs out every device.
- **Careful steps ask who it is.** Removing a way in, adding a password, taking a break and deleting the account need a sign-in from the last ten minutes. On `recent_sign_in_required` the page asks to sign in once more and then goes on by itself, see [decision 0008](../../decisions/0008-confirming-identity.md).
- **Deleting** names the day before it asks, says what is kept, and offers a break instead. Afterwards the app forgets the session and shows how to change one's mind.
- **`appleAccess: not_revoked`** in the answer to a deletion means that the person has to end "Sign in with Apple" themselves. The goodbye page then says where.

## Safety and privacy

- Calling and writing open the phone's own apps, through `ContactOpener`. The person presses "Call" or "Send" there. Where nothing opens, the page says the number or the address.
- The numbers are part of the app, in `Helpline`, and never come from anybody's text.
- A notice never says who reported it.
- Nothing here is stored on the phone, and names, passwords and devices are in no log.

## When something is refused

| Answer | The app |
| --- | --- |
| 403 `recent_sign_in_required` | "Is it you?", then the step goes on |
| 409 `last_sign_in_method` | "Add a password first" |
| 400 `password_too_short`, `password_too_long`, `password_blocked` | Says so under the password, which stays |
| 409 `password_already_set`, `sign_in_contact_required` | Says so under the password |
| 404 for a device | Counts as signed out, which it is |
| Another account signed in at "Is it you?" | Its session is ended at once, and the old one stays |
| No connection, 429 | Says so in one sentence |
| 401 | Back to Get started, "session ended" |

## Where things are

```text
lib/features/settings/
  domain/          SettingsSummary, Helpline
  presentation/    settings_page.dart, help/, leave/
lib/features/discovery/presentation/
  alerts/          alerts and quiet hours, saved at once
  privacy/         hiding, blocked people
  notices/         decisions of the team
lib/features/login/presentation/
  methods/         the ways in, adding a password
  devices/
lib/features/users/presentation/leaving/   break, deletion, goodbye
lib/app/settings_summary_source.dart       puts the lines of the settings page together
lib/core/links/contact_opener.dart         calls and mails
lib/design_system/widgets/
  feedback/account_action.dart   sends a change, and asks who it is when needed
  layout/                        WordRow, ActionRow, AnswerRow, LinkRow, SwitchRow, LoadPage
```

## Trying it

Run the demo as the [home page](../discovery/HOME.md#trying-it) says, press the picture at the top right, then the three dots and Settings. Nothing is really sent or deleted; the demo forgets everything when the app closes. Ten minutes after signing in, the careful steps ask "Is it you?". The password `password123456789` is refused as too common. The two oldest notifications open a warning and removed content.

## Tests

`alerts_pages_test.dart`, `privacy_pages_test.dart` and `notice_page_test.dart` in `test/features/discovery`, `account_access_pages_test.dart` in `login`, `leaving_pages_test.dart` in `users` and `settings_pages_test.dart` in `settings` show every page in light, dark, on a small phone and in very large text, and cover the refusals. `remote_login_repository_test.dart` covers who may confirm. `test/flows` goes through the settings down to a deleted account.

## Not there yet

- **Asking for alerts** on the phone, and the page for when they are switched off there. Both need push messages, which the app does not have yet. The choices are kept until then.
- **News by email.** The backend cannot change that consent after sign-up.

## Before the launch

- `SUPPORT_EMAIL`, `PRIVACY_POLICY_URL` and `TERMS_OF_SERVICE_URL` have to be real, see the [README](../../../README.md#configuration). Builds for staging and production stop without them.
- Somebody has to call the three helplines and confirm the numbers: police 100, child helpline 1098, suicide prevention 1166.
- What the app says about kept data has to match the Privacy Policy.
