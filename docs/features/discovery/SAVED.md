# Discovery: saved

What a person kept with the bookmark on an [item page](ITEM_PAGES.md), the last saved first. Nobody else learns of it.

**Status:** built with sample data. Connecting it means one class in `data/` that implements `SavedRepository`, and one line in `lib/app/bootstrap.dart`.

## Where the data comes from

`GET /saved?type=&cursor=&limit=` for the list, and `DELETE /saved/{type}/{id}` to remove what is gone.

| Field | Shown |
| --- | --- |
| `type`, `id` | Which page a tap opens |
| `available` false | "No longer available" and Remove. The backend gives no reason and no other field, so the page shows none. |
| `title`, `areaName` | The words. Without an area it is left out. |
| `startsAt` | When a plan is, above its title |
| `category` | What it is: above the title, or below it for a plan |
| `cover` | The photo of an event, community or place. A place without one shows the drawing of its category. |
| `host` | Activities only: the face, or the first letter of the name without a photo, and the name |

- **One kind alone** sends `type`. Each kind has a list and a cursor of its own, so changing it starts at the first page.
- **Switched off.** Items of a feature that is off are not in the answer.
- **Photos.** Links last one hour. The list loads again for new ones, and no link is stored.
- **The bookmark** on an item page comes from `saved` in that page's own answer.

## Where things are

```text
lib/features/discovery/
  domain/saved_repository.dart, saved_item.dart
  data/demo_saved_repository.dart
  presentation/saved/
```

Saving and removing belong to `ItemRepository.setSaved`. Its limit of 500 items (409 `saved_list_full`) is explained on the item page.

## Tests

`test/features/discovery/saved_page_test.dart` covers opening, one kind alone, what is gone, categories and hosts, every failure, and the page in the light, in the dark, on a small phone and in very large text. `test/flows` saves something and finds it here.
