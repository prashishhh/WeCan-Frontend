# Discovery: search

One field that looks through activities, events, communities, places and opportunities. It opens from the [home page](HOME.md).

**Status:** built with sample data. Connecting it means one class in `data/` that implements `SearchRepository`, and one line in `lib/app/bootstrap.dart`.

## Where the data comes from

| Shown | Backend route |
| --- | --- |
| Words to start from | `/places/categories`, `/discovery/categories`, `/opportunities/categories`, the first two of each |
| Results | `GET /discovery/search?q=&area=`, up to 6 of each kind |
| "See all" | The list of that kind with the same `q` and `area`, see [LISTS.md](LISTS.md) |

- **What is sent.** 2 to 100 characters with at least two letters and no control characters, as the backend requires (`SearchRepository.canSearch`). Nepali vowel signs count as letters. Anything else sends nothing and shows the words to start from.
- **When.** After a pause of 300 ms in typing. A new text drops the search before it. The old results stay until the new ones arrive.
- **Area.** The one of the home page. "Search all of Nepal" sends no `area`.
- **Three of each kind** are shown, and "See all" when there are more. A kind that is empty, or null because its feature is switched off, is left out.
- **"See all" can hold less.** The search also finds communities and opportunities without an area. The lists leave those out as soon as an area is chosen. This is how the backend works.
- **People** are never found by name.

## Privacy

What a person searches for can say a lot about them. It is not stored, not logged and not sent to anybody but the backend. It travels between the two pages in memory, so it is never part of an address (`/search/list` without it leads to `/search`), and the keyboard is asked not to learn from the field. There are no recent searches.

## Where things are

```text
lib/design_system/widgets/inputs/search_field.dart
lib/features/discovery/
  domain/search_repository.dart     the contract and what may be sent
  domain/search_results.dart
  data/demo_search_repository.dart  sample data
  presentation/search/              both pages, their state and parts
```

## Tests

`test/features/discovery/search_page_test.dart` covers what is sent and when, the words to start from, all of Nepal, "See all", every failure, and the page in the light, in the dark, on a small phone and in very large text. `test/flows` searches from the home page and saves what it finds.
