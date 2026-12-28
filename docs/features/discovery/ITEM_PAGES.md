# Discovery — item pages

The page of one person, activity, event, community, place or opportunity, and the one thing to do with it. The backend contracts are [PEOPLE](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/PEOPLE.md), [ACTIVITIES](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/ACTIVITIES.md), [EVENTS](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/EVENTS.md), [COMMUNITIES](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/COMMUNITIES.md), [PLACES](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/PLACES.md), [OPPORTUNITIES](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/OPPORTUNITIES.md), [CONNECTIONS](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/CONNECTIONS.md) and [SAFETY](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/SAFETY.md).

**Status:** built with sample data. Connecting it means one class in `data/` for `ItemRepository` and one for `SafetyRepository`.

## The button

Each `ItemDetails` decides in `offer` what its button says. The backend checks everything again.

| Page | Offers | Afterwards | Backend |
| --- | --- | --- | --- |
| Activity | Join, or Ask to join | You're in, Request sent | `POST /activities/{id}/join`, `/leave` |
| Event | Register | You're registered | `PUT`, `DELETE /events/{id}/registration` |
| Community | Join, or Ask to join | Joined, Request sent | `POST /communities/{id}/join`, `/leave` |
| Person | Connect, or Answer request | Request sent, You're connected | `POST /connections/requests`, `/cancel`, `/accept`, `/decline` |
| Opportunity | Apply, with 1 to 200 characters | Application sent | `POST /opportunities/{id}/applications`, `/withdraw` |
| Place | Directions | — | The phone's map app |

- What is done can be taken back with the same button, after a question.
- What is full, started, closed or cancelled says so and cannot be pressed.
- After a change the page loads again, because a meeting place or a link is told only to people who are in. The home page behind it loads too.
- The person's own things have no button until editing is built.

## What it shows

- **Times** are Nepal's. **Opening hours** arrive in OpenStreetMap's notation. The common forms become words; anything else is shown as it is, so the app never states a wrong time.
- **A hidden meeting place** says that it is shown to people who are in.
- **Places** show category, address or area, opening hours, facilities, Directions, the photo's credit and OpenStreetMap's. No description, no map and no upload button.
- **Opening from a card** shows the card's `small` picture at once, and the `large` one fades in over it. The card's links stay in use until they expire, so a picture is not downloaded twice.
- **Pictures** use the `large` link and follow the rules of the [home page](HOME.md#pictures). A photo's credit shows whenever its photo does. A place without a photo has the drawing of its category.
- Links are described in [decision 0006](../../decisions/0006-credits-and-map-app.md).

## Report and block

- Everything can be reported except the person's own things. A person can be blocked as well.
- The reasons are the backend's nine, or four for a place (`ReportReason.of`).
- Before a report about self-harm, child abuse or a threat, the app says whom to call: 100, and 1166 or 1098. **These numbers have to be called and checked before launch**, as the backend's review asks.
- The other person is never told, and the app says so. After a block the page closes and the person is gone from the home page.

## When something is refused

| Answer | The app |
| --- | --- |
| 409 `profile_incomplete` | Offers to finish the profile |
| 409 because it filled up, started, closed or was answered | Says that something changed and loads the page again |
| 409 `profile_hidden`, 409 `saved_list_full`, 429, no connection | Says so in one sentence |
| 400 `text_not_allowed` on an application | Says so in the sheet and keeps the words |
| 404 when opening | "Not available", without a reason, as the backend gives none |
| 401 | Back to Get started, "session ended" |

## Where things are

```text
lib/features/discovery/
  domain/        ItemRef, ItemDetails, ItemOffer, ReportReason, OpeningRule and two contracts
  data/          sample data; DemoParticipation is shared with the home page
  presentation/
    item/        page, state, words, the apply and answer sheets
    safety/      the menu, the reasons and the question before a block
```

The address is `/items/<type>/<id>`. The tapped card travels with it and is shown while the page loads.

## Data and logs

Nothing is written to the phone or to a log. An introduction lives in the sheet until it is sent.

## Trying it

Run the demo as the [home page](HOME.md#trying-it) says. Badminton asks its host first, Kiran already sent a request, and `DEMO_NEWCOMER=true` shows the question to finish the profile.

## Tests

`test/features/discovery/item_rules_test.dart` covers the button, the reasons and the opening hours. `item_page_test.dart` covers each action, its refusals, both credits, and every page on a small phone with large text. `test/core` covers the links.

## Open

- `cover` and `coverCredit` of a place follow the backend's description of 2026-12-28; they were not in its published contract yet.
- No answer says whether an item is saved. The app would have to read the whole of `GET /saved`, up to 500 items; a `saved` field on each item would replace that.
- Finishing the profile, editing an activity and chats have no page yet.
