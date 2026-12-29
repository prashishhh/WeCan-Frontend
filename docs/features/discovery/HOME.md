# Discovery — home page

The first screen after signing in: what is on near the person, and what they planned. The backend contract is its [DISCOVERY_HOME.md](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/DISCOVERY_HOME.md).

**Status:** built with sample data. A build that talks to the backend still opens the plain signed-in screen, because `discoveryRepositoryProvider` is null there. Connecting it means one new class in `data/` and one line in `lib/app/bootstrap.dart`.

## What it shows

From top to bottom:

| Part | From | Rule |
| --- | --- | --- |
| Area, saved, notifications, profile | `area`, `unread` | "99+" from 100. They open [Saved](SAVED.md) and [Notifications](NOTIFICATIONS.md). "All Nepal" without an area. |
| Search | — | A round button at the top that opens the [search page](SEARCH.md). People cannot be searched for, so its label leaves them out. |
| We Can Now | `nowSession` | "I'm free", or the person's own session with a ring; a full ring is two hours |
| Finish your profile | `missing`, and the photos of the [profile](PROFILE.md) | Only while something is missing. A photo that the team is looking at is no step; alone, it says so |
| Shortcuts | The lists below | One for each list that is switched on |
| People, Activities, Events, Communities, Places, Opportunities | The list of the same name | Up to 6 cards and "See all" |
| Your next plan | `GET /discovery/mine` | One large card and up to two small ones |

- **Null and empty.** A null list is a feature that is switched off: its row, shortcut and tab disappear. An empty list shows one sentence and "Look in another area".
- **People** show a photo, shared interests and an area. No distance, age, score or count.
- **Plans** are only what is certain: hosted, accepted or registered, published and not over (`OwnPlan.upcoming`). When they cannot be read, the part is left out, so a failure never reads as "Nothing planned yet".
- **Times** are Nepal's, whatever the phone is set to (`NepalTime`).
- **Another area** is chosen by name (`GET /discovery/areas`). It lasts until the app closes and does not change the saved one. The app never asks for the phone's location, and there is no map.
- **The header** is the `DancingWordmark`, the buttons, and the area under them. It slides away on the way down the page and returns on the way up.

## Pictures

- Cards use the `small` link (480 pixels). Only the large card of the next plan uses `large`.
- Links are signed and last about an hour. They are never stored. When the first one on the page runs out, the page loads again in the background.
- A place, event, community or person without a picture, or with one that does not load, shows the look without a picture (`PhotoOr`). For a place that is a small drawing of its category (`PlacePicture`), otherwise the category's icon or navy.
- The drawings are code, one function per category in `presentation/place_scene/place_scenes.dart`, all made of the shapes in `SceneBrush` and the colours in `ScenePalette`. They show a kind of place, never a real one. A category the app does not know gets a street; to give it its own drawing, add a function and its code to `placeSceneFor`.
- The app never fills a gap with a stock photo. The pictures in `assets/demo` belong to the sample data only.
- The OpenStreetMap credit stands on the page of each place and under the whole list, not here, see [decision 0005](../../decisions/0005-openstreetmap-link.md).

## States

| State | Shown |
| --- | --- |
| Loading, or another area | The outline of the page |
| No connection, timeout | "You're offline" and Try again |
| 403 | "Not available", without a retry |
| Another failure | "Something didn't load" and Try again |
| 401 | Back to Get started, "session ended" |
| Pull to refresh fails | The page stays, with a short message |

## Where things are

```text
lib/features/discovery/
  domain/                 the backend's records and the rules above
  data/                   sample data
  presentation/
    shell/                the tabs
    home/                 page, state, and its parts
    item/, safety/        see ITEM_PAGES.md
    lists/, paged/        see LISTS.md
    search/, saved/, notifications/   see the page of each
    area/                 choosing another area
    widgets/              cards, shared with the lists and pages to come
```

A tap reports a `HomeDestination`; `lib/app/router` decides which screen opens. A new screen is one new case there. Until then the tap shows "This page is still being built."

## Data and logs

Nothing from this page is written to the phone or to a log.

## Trying it

`flutter run --dart-define=DEMO_REGISTRATION=true`, then sign in. Add `--dart-define=DEMO_NEWCOMER=true` for somebody who just signed up, and choose Dharan as the area to see empty rows.

## Tests

`test/features/discovery` covers the rules (plans, ring, photo expiry, Nepal time), the page's data and its failures, and the screen in every state, in dark mode, with large text and on a small phone. `test/flows` signs in and reaches the page.

## Open

- `cover` of a place follows the backend's description of 2026-12-28; it was not in its published contract yet.

## Measuring how smoothly it scrolls

With a phone connected:

```text
flutter run --profile -t tool/performance/home_scroll.dart
```

The page scrolls by itself for about 25 seconds. Then one line in the terminal says how many frames there were, how many came too late, and the worst times. Only a real phone in profile mode gives a true answer.
