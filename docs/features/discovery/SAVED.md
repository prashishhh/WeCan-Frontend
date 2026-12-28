# Discovery: saved

What a person kept with the bookmark on an [item page](ITEM_PAGES.md), the last saved first. Nobody else learns of it.

**Status:** built with sample data. Connecting it means one class in `data/` that implements `SavedRepository`, and one line in `lib/app/bootstrap.dart`.

## Where the data comes from

`GET /saved?cursor=&limit=` for the list, and `DELETE /saved/{type}/{id}` to remove what is gone.

| Field | Shown |
| --- | --- |
| `type`, `id` | Which page a tap opens |
| `available` false | "No longer available" and Remove. The backend gives no reason, so the page gives none. |
| `title`, `areaName`, `startsAt` | The words. A row without an area or a start leaves it out. |

Items of a feature that is switched off are not in the answer.

## Not in the backend yet

The page works without these and uses them once they are sent:

| Asked for | Until then |
| --- | --- |
| `category` | The kind instead, such as "Place" |
| `cover`, and the host's photo for an activity | The row has words only |
| `?type=` to show one kind | The filters must stay hidden, or they would only filter the pages loaded so far |

## Where things are

```text
lib/features/discovery/
  domain/saved_repository.dart, saved_item.dart
  data/demo_saved_repository.dart
  presentation/saved/
```

Saving and removing belong to `ItemRepository.setSaved`. Its limit of 500 items (409 `saved_list_full`) is explained on the item page.

## Tests

`test/features/discovery/saved_page_test.dart` covers opening, one kind alone, what is gone, missing fields, every failure, and the page in the light, in the dark, on a small phone and in very large text. `test/flows` saves something and finds it here.
