# Discovery — We Can Now

Saying "I'm free right now" for up to two hours, finding others who are, and meeting one of them. The backend contract is [NOW](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/NOW.md), and its [SAFETY](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/SAFETY.md) for reports.

**Status:** built with sample data. Connecting it means one class in `data/` for `NowRepository`, and `reportNow` in the one for `SafetyRepository`.

## The pages

| Page | Address | What it does | Backend |
| --- | --- | --- | --- |
| We Can Now | `/now` | Everybody who is free and wants this person to know, and the person's own time in the bar below | `GET /now/sessions`, `GET /now/me`, `/pause`, `/resume`, `/extend`, `/end` |
| I'm free | `/now/start` | Three steps: the words, the time and who may know, and what others will see | `GET /discovery/categories`, `POST /now/sessions` |
| One person | `/now/people/<id>` | Ask to meet, once for each session, with a note | `GET /now/sessions/{id}`, `POST /now/sessions/{id}/invitations` |
| Requests | `/now/invitations` | Received and sent, those that wait or were accepted | `GET /now/invitations?direction=`, `/accept`, `/decline`, `/cancel` |
| One request | `/now/invitations/<id>` | The same for one, from a notification | `GET /now/invitations/{id}` |

- Every page opens by its address alone. What a list knew already is shown while a page loads.
- The backend says *invitation*; the app says *request*, because that is what people read.
- The lists ask for 20 at a time (`PagedController`, `PagedListPage`). Rows are built when they come on screen, and the next page loads one screen before the end. A page that fails is asked for again only on request.

## Rules

- **Words first.** A row leads with what the person wrote. Without a note it says what they chose, such as "Up for food".
- **Lengths** are 30, 60, 90 and 120 minutes. A full ring is two hours, everywhere.
- **More time** offers only longer lengths and sends the whole length, counted from the start, so sending it twice adds nothing twice. At two hours the button is gone.
- **The three steps** start with the last choices. The note stays empty, because the last one was about another moment. At least one purpose is needed.
- **Fresh data.** `NowRepository.changes` stands for the live signal `now`, which covers the own session and requests. Nothing says when somebody else becomes free, so the open page reads the first page again once a minute, and on returning to the app. A failure there changes nothing on screen.
- **Time** is checked on the phone every 30 seconds. A session, a person or a request whose time is over disappears without a request.
- **A yes** hides the session and opens a chat. It does not connect the two people.
- **A no** is silent. The page says so before, and the app never shows anybody that they were declined.
- **"I can't come"** takes back an accepted request after a question. The other person is told, and their session stays hidden until they press "Show me again".
- **Requests left** are shown at five or fewer. At none, the button waits.

## After the meeting

`MetPlans` remembers accepted plans in memory until their time is over. We Can Now then asks once "Did it go well?". A yes closes the question; a no offers Report and Block. Neither the plan nor the answer is stored or sent. A plan that was cancelled is not asked about. Closing the app before the end forgets the plan.

## Safety and privacy

- The app asks for **no position, no place and no location permission**. It shows a city and never a distance or a number of people.
- Nobody is seen without pressing "I'm free now" on a page that shows what others will see, whom, and until when.
- Before a request and after a yes, the app advises a public place.
- Every person and every request has Report and Block. A report names the session or the request, so the team sees what was written there.
- Phone numbers, addresses and links in a note are refused by the backend. The app then says so and keeps the note.
- Nothing is stored on the phone or written to a log. No change is sent twice by itself.

## When something is refused

| Answer | The app |
| --- | --- |
| 404 on the main page | "Not available right now": We Can Now is switched off |
| 404 on a person or request | "This is no longer available", and a way to the others |
| 409 `profile_incomplete` | Offers to finish the [profile](PROFILE.md) |
| 409 `now_already_active`, `now_ended`, `now_not_longer`, `invitation_closed` | Says that something changed and loads again |
| 409 `already_invited` | Shows "Asked" |
| 409 `now_matched`, `now_paused` | Says to show oneself again first |
| 409 `now_unavailable` | Says that it is not possible right now |
| 400 `contact_details_not_allowed`, `text_not_allowed`, `invalid_note` | Says so under the note |
| 409 `profile_hidden` | Offers to show the profile |
| 429, no connection | Says so in one sentence |
| 401 | Back to Get started, "session ended" |

## Where things are

```text
lib/features/discovery/
  domain/        NowSession, NowDetails, NowChoices, FreePerson, NowInvitation, NowRepository
  data/          sample data; the session is shared with the home page
  presentation/
    now/         pages, state (NowController, FreePeopleController, RequestsController, MetPlans) and words
    paged/       lists in pages, for every feature of discovery
    action_runner.dart   sends one change and explains a refusal, for every page
lib/design_system/widgets/inputs/time_dial.dart   the ring that can be turned
```

## Trying it

Run the demo as the [home page](HOME.md#trying-it) says and press "I'm free". Two people ask to meet at once, and four are free. Riya says yes 15 seconds after she is asked: look under Requests, Sent.

## Tests

`test/features/discovery/now_pages_test.dart` covers the steps, the ring for fingers and screen readers, the bar in each state, both kinds of request, the question after a meeting, each refusal, the reports, and every page on a small phone, a tablet and with large text. `test/flows` goes from the home page to a meeting and back.

## Open

- "Open chat" opens the [chat](CHAT.md) by its `conversationId`. Its rules, such as writing until 24 hours after the end, are described there.
- `NowRepository.changes` never fires in the demo, because its samples live on the phone.
