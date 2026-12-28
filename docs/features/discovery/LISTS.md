# Discovery: whole lists

The full lists behind "See all" and the shortcuts of the [home page](HOME.md): Activities, Events, Communities, Places and Opportunities. Communities are also a tab.

**Status:** built with sample data, like the home page. Connecting it means one class in `data/` that implements `ListRepository`, and one line in `lib/app/bootstrap.dart`.

## Where the data comes from

| List | Backend route | Order |
| --- | --- | --- |
| Activities | `GET /activities` | The soonest first |
| Events | `GET /events` | The soonest first |
| Communities | `GET /communities` | The newest first |
| Places | `GET /places` | By name |
| Opportunities | `GET /opportunities` | The newest first |
| "Yours" and "You applied" | `GET /discovery/mine?type=community` and `type=application` | The newest first |

- **Area.** A list is about the same area as the home page. Without `area` the backend sends all of Nepal, not the saved area, so the app always passes on the area that the home page answered with. The name under the title changes it, for the home page too.
- **Pages.** 20 at a time. The next page is asked for about one screen before the end. An item that moved between two pages shows once. Rows are built only when they come near the screen.
- **The person's own.** Communities they belong to and opportunities they applied for come first and are not repeated below. The backend's own lists have no picture, so a row borrows the one of its card when that is loaded.
- **Credit.** "© OpenStreetMap contributors" stands under the places and opens the licence, see [decision 0005](../../decisions/0005-openstreetmap-link.md).
- **People** have a page of their own. `/lists/people` leads home.

## States

| State | Shown |
| --- | --- |
| Loading, or another area | A progress ring |
| Nothing in the area | One plain sentence |
| No connection, timeout | "You're offline" and Try again |
| Another failure | "Something didn't load" and Try again |
| The next page fails | Try again at the end; scrolling alone never repeats the request |
| Pull to refresh fails | The list stays, with a short message |
| The own part fails | The list without it |
| 401 | Back to Get started, "session ended" |

## Where things are

```text
lib/features/discovery/
  domain/list_repository.dart       the contract
  domain/own_entry.dart             a row of the person's own
  data/demo_list_repository.dart    sample data, page by page
  presentation/
    lists/                          the page, its state and its rows
    paged/                          loading and showing any long list, shared with NOW.md
```

A new kind of list needs a case in `ItemRow` and a `HomeSection`.

## Data and logs

Nothing from these pages is written to the phone or to a log.

## Tests

`test/features/discovery/item_list_page_test.dart` covers the pages, the person's own, the area, the credit, every failure, and each list in the light, in the dark, on a small phone and in very large text. `test/flows` opens a list from the home page and joins a community from the tab.
