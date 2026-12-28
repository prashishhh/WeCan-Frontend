# Discovery — We Can Now

Saying "I'm free right now" for up to two hours, finding others who are, and meeting one of them. The backend contract is [NOW](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/NOW.md), and its [SAFETY](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/SAFETY.md) for reports.

**Status:** built with sample data. Connecting it means one class in `data/` for `NowRepository`, and `reportNow` in the one for `SafetyRepository`.

## The pages

| Page | Address | What it does | Backend |
| --- | --- | --- | --- |
| We Can Now | `/now` | The form while the person is not free, their session while it runs | `GET /now/me`, `GET /discovery/categories`, `POST /now/sessions`, `/pause`, `/resume`, `/end` |
| Free now | `/now/people` | Everybody who is free and wants this person to know | `GET /now/sessions` |
| One person | `/now/people/<id>` | Invite, once for each session | `POST /now/sessions/{id}/invitations` |
| Invitations | `/now/invitations` | Who asks to meet during the own session | `GET /now/invitations?direction=received` |
| One invitation | `/now/invitations/<id>` | Yes or no | `POST /now/invitations/{id}/accept`, `/decline` |

- The backend has no answer for a single session or invitation, so those two pages get their person from the list. An address without one leads to the list.
- The lists ask for 20 at a time (`PagedController`, `PagedListPage`). Rows are built when they come on screen, and the next page loads one screen before the end. A page that fails is asked for again only on request.

## Rules

- **Lengths** are 30, 60, 90 and 120 minutes. A full ring is two hours, everywhere.
- **The form** starts with the last choices. The note stays empty, because the last one was about another moment.
- **Intents** are required by the backend and not asked here: the class in `data/` takes them from the profile.
- **Time** is checked on the phone every 30 seconds. A session, a person or an invitation whose time is over disappears without a request.
- **A yes** hides the session and opens a chat. It does not connect the two people. "Show me again" is there when the plan falls through.
- **A no** is silent, and the page says so before.
- Hiding does not move the end time.

## Safety and privacy

- The app asks for **no position, no place and no location permission**. It shows a city and never a distance or a number of people.
- Nobody is seen without pressing "I'm free". Who sees it stands on the form and on the session.
- After a yes, the app advises a public place.
- Every person has Report and Block behind the three dots. A report names the session or the invitation, so the team sees what was written there.
- Phone numbers, addresses and links in a note are refused by the backend. The app then says so and keeps the note.
- Nothing is stored on the phone or written to a log. No change is sent twice by itself.

## When something is refused

| Answer | The app |
| --- | --- |
| 409 `profile_incomplete` | Offers to finish the profile |
| 409 `now_already_active`, `now_ended` | Says that something changed and loads again |
| 409 `already_invited` | Shows "Invite sent" |
| 409 `now_matched`, `now_paused` | Says to show oneself again first |
| 400 `contact_details_not_allowed`, `text_not_allowed` | Says so under the note |
| 409 `profile_hidden`, 429, no connection | Says so in one sentence |
| 401 | Back to Get started, "session ended" |

## Where things are

```text
lib/features/discovery/
  domain/        NowSession, NowChoices, FreePerson, NowInvitation, NowRepository, ListPage
  data/          sample data; the session is shared with the home page
  presentation/
    now/         pages, state and words
    paged/       lists in pages, for every feature of discovery
    action_runner.dart   sends one change and explains a refusal, for every page
lib/design_system/widgets/inputs/time_dial.dart   the ring that can be turned
```

## Trying it

Run the demo as the [home page](HOME.md#trying-it) says and press "I'm free". Two people ask to meet at once, and four are free.

## Tests

`test/features/discovery/now_pages_test.dart` covers the form, the ring for fingers and screen readers, the lists, each refusal, both reports, and every page on a small phone, a tablet and with large text. `test/flows` goes from the home page to a meeting and back.

## Open

- The chat is not built, so "Open chat" says that it is still being built.
- The person who invited cannot take an invitation back here: the list of sessions says only that one was sent. `GET /now/invitations?direction=sent` has the identifier and belongs with notifications.
