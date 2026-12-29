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
- **Filters.** Activities and events by day (`from` and `to`, from midnight to midnight in Nepal), the others by one `category`. The words come from `/places/categories`, `/opportunities/categories` and `/discovery/categories`. "Yours" and "You applied" show the person's own alone. A filter is forgotten when the list closes.
- **Pages.** 20 at a time. The next page is asked for about one screen before the end. An item that moved between two pages shows once. Rows are built only when they come near the screen.
- **The person's own.** Communities they belong to and opportunities they applied for come first and are not repeated below. The backend's own lists have no picture, so an entry borrows its card when that is loaded.
- **Credit.** "© OpenStreetMap contributors" stands under the places and opens the licence, see [decision 0005](../../decisions/0005-openstreetmap-link.md).
- **People** have a page of their own, see [PEOPLE.md](PEOPLE.md). `/lists/people` leads home.

## How an item looks

There are no icons, arrows or lines. What an item has decides its look, in `ItemEntry`:

| It has | Look |
| --- | --- |
| A photo of its own (event, community, place) | `PhotoEntry`: the photo across the page, with the words on it |
| A host or a face (activity, person) | `PictureEntry`: the face, or the first letter of the name, with the words beside it |
| A place without a photo | `PictureEntry` with the drawing of its category |
| No picture (opportunity, the rest) | `TitleEntry`: the words alone, in the same sizes |

Plans stand under a title for their day, so they only say the time. A photo that does not load gives way to the look without one.

## States

| State | Shown |
| --- | --- |
| Loading, another area or filter | The title and filters stay, with a progress ring |
| Nothing in the area, or for the filter | One plain sentence |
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
    lists/                          the page, its filters, its state and its entries
    paged/                          loading and showing any long list, shared with NOW.md
```

A new kind of list needs a case in `ItemEntry` and a `HomeSection`.

## Data and logs

Nothing from these pages is written to the phone or to a log.

## Tests

`test/features/discovery/item_list_page_test.dart` covers the pages, the person's own, the filters, the days, the area, the credit, every failure, and each list in the light, in the dark, on a small phone and in very large text. `test/flows` opens a list from the home page and joins a community from the tab.
