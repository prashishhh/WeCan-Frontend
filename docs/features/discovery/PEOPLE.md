# Discovery — people, requests and connections

Finding people who share an interest, asking them to connect, answering, and keeping in touch. The backend contracts are [PEOPLE](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/PEOPLE.md), [SWIPING](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/SWIPING.md), [CONNECTIONS](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/CONNECTIONS.md) and [SAFETY](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/SAFETY.md).

**Status:** complete with sample data. Connecting it means one class in `data/` for each of `PeopleRepository` and `ConnectionRepository`, `reportPhoto` and `reportRequest` in the one for `SafetyRepository`, and their lines in `lib/app/bootstrap.dart`. The backend sends shared interests as codes; that class turns them into names with the list of interests.

## The pages

| Page | Address | What it does | Backend |
| --- | --- | --- | --- |
| People, List | the People tab | Everybody who fits the filter, with what both like as the headline | `GET /people` |
| People, Cards | the People tab | One person at a time: Connect or Not now, by swiping or with the two buttons | `GET /people/cards`, `PUT` and `DELETE /people/{id}/choice` |
| People, Yours | the People tab | Connections: the last seven days as portraits, then everybody | `GET /connections`, `DELETE /connections/{id}` |
| Filter | `/people/filter` | Looking for, interests, city, age and languages | the query of the two lists |
| Find by username | `/people/find` | One person by their whole username | `GET /people/by-username` |
| One person | `/items/person/<id>` | Photos, what they wrote, and the next step between the two | `GET /people/{id}` |
| Requests | `/people/requests` | Received and sent, with the note as the headline | `GET /connections/requests`, `/accept`, `/decline`, `/cancel` |
| Connected | `/people/connected` | Says that two people are connected, and offers the chat. It opens only after that happened | — |

## Rules

- **The list comes first.** Nobody has to swipe. Cards are offered only while the backend has the switch `swiping` on, and the two buttons do the same as a swipe.
- **Nothing is hinted.** After a choice the app says "Saved" and nothing else. It never tells that somebody declined, chose "Not now" or looked at the profile. When somebody cannot be asked again yet, it says "You can't ask right now".
- **Words.** People meet for friendship and activities. There are no hearts, scores, counts or words of dating anywhere.
- **The age** shows only when the person shows it. An age filter finds only those people, and says so.
- **The place** is "In your city" or the name of the city. The app ignores `distanceKm` and shows no distance and no map.
- **A note** is optional and has up to 200 characters. Phone numbers, emails and links are refused; the text stays so it can be changed.
- **Saying no and taking back** ask first, because the backend cannot undo them.
- **Cards** are asked for again when three are left. Somebody has one card at a time, even when the backend sends them twice. A choice that was not kept brings the card back; somebody who is gone is skipped without a word.
- **The name search waits for "Find".** Every try counts towards the 100 profiles somebody may open in an hour.
- **One change, every page.** All steps go through `PeopleActions`, which updates the list, the cards and the open page without loading them again.
- **Open chat** looks the chat up in the connections, because cards and profiles do not name it.

## Safety and privacy

- Every person, on every page, has Report and Block one tap away. A photo and the note of a request can be reported by themselves. After a block the person is gone from every page.
- Somebody who is hidden, blocked, suspended or unknown gets the same answer: "This profile is not available".
- The phone stores one word, `list` or `cards`, under `people.view.v1`. The filter says something about the person, so it stays in memory.
- Nothing about people is logged: no profile, note, username or filter. Who somebody connected with travels between pages in memory, never in an address.
- Links to photos last an hour. They are loaded again after that and never stored.

## When something is refused

| Answer | The app |
| --- | --- |
| 409 `profile_incomplete` | "First, a little about you", and the way to finish the [profile](PROFILE.md) |
| 409 `profile_hidden` | Offers to show the profile |
| 409 `request_too_soon` | "You can't ask right now", without a reason |
| 409 `request_already_waiting`, `already_connected` | Says so and loads again |
| 409 `request_closed` | "This request is no longer open", and loads again |
| 400 `contact_details_not_allowed`, `text_not_allowed`, `invalid_introduction` | Says so under the note, which stays |
| 429 | "That is all for now" or "Enough for today", with the minutes when the backend names them |
| 404 | "This profile is not available", or "Nobody found with this username" |
| No connection, timeout | "You are offline" and Try again |
| 401 | Back to Get started, "session ended" |

## Where things are

```text
lib/features/discovery/
  domain/        Person, PersonProfile, PeopleFilter, Connection, ConnectionRequest,
                 PeopleRepository, ConnectionRepository, PeopleViewStore
  data/          DemoPeople and the two demo repositories, PreferencesPeopleViewStore
  presentation/people/
    people_page.dart          the tab with its three parts
    people_controllers.dart   everything the pages show
    people_actions.dart       every step between two people, for all pages
    people_changes.dart       shows a change on every open page
    cards/ connections/ filter/ person/ requests/
```

## Trying it

Run the demo as the [home page](HOME.md#trying-it) says and open People. Kiran and Nima asked to connect. Asha would like to connect as well: choose Connect on their card. A phone number in a note is refused. `kiran` can be found by username.

## Tests

`test/features/discovery/people_rules_test.dart` covers the words, the filter, what the phone stores and the backend's rules in the demo. `people_pages_test.dart` covers every step and refusal, and shows every page in light, dark, on a small phone and in very large text, with the size and the name of each button. `test/flows` opens a person from the home page.
