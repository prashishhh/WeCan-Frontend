# Discovery: notifications

What happened while the person was away, the newest first, in the groups Today, Yesterday and Earlier.

**Status:** built with sample data. Connecting it means one class in `data/` that implements `NotificationRepository`, and one line in `lib/app/bootstrap.dart`.

## Where the data comes from

`GET /notifications?cursor=&limit=`, `PUT /notifications/{id}/read` and `PUT /notifications/read`. The number on the bell is `unread` of `GET /discovery/home`.

- **Kinds.** `NotificationKind` has all 58 codes of the backend, by the same names. A code the app does not know is left out, because the backend adds some over time.
- **Words.** The backend sends no text. The sentences are in `app_en.arb`, one message for each `NotificationTopic`.
- **Nobody is named** in `activity_requested`, `community_requested` and `application_received`. Each stands for everybody who waits, so the sentence says "Someone".
- **Opening one** marks it as read at once. A 404 means the backend took it back, for example because the request was answered, and is not worth a message.
- **Mark all as read** sends the `createdAt` of the newest one shown as `until`, letter for letter (`AppNotification.createdAtText`). The phone's clock plays no part, so what arrives meanwhile stays unread. The list and the bell load again afterwards.
- **The photo** of `actor` can be null, and then the first letter of the name stands in. Links last one hour, then the list loads again.
- **The bell** is counted again once, when the person leaves the page after reading something.

## Where a tap leads

| Kind | Page |
| --- | --- |
| Activity, event, community, opportunity, application | The page of `subject` |
| Somebody applied | [Who applied](OPPORTUNITIES.md) for `subject` |
| Connection | The person in `actor` |
| A request to meet, or a yes to one | That request, by its `subjectId` |
| A cancelled plan, or time that runs out | We Can Now. A cancelled request can no longer be opened |
| Photo | The [profile](PROFILE.md); after a yes it asks whether others may see it |
| New name | [Name and username](../users/NAMES.md) |
| Message | The [chat](CHAT.md), by its `subjectId` |
| Warning, removed content | Pages still to come |
| `report_reviewed` | None |

`subject` is null when the person may not open the page now. The sentence then names no title ("An activity was cancelled."), also when one was shown before, and a tap only marks it as read.

For `community_replied`, `subjectId` is the post and `subject` its community. Until there is a page for posts, a tap opens the community.

Settings and quiet hours exist in the backend (`/notifications/settings`, `/notifications/quiet-hours`). Their page comes with the settings, and alerts on the phone come later.

## Where things are

```text
lib/features/discovery/
  domain/app_notification.dart, notification_repository.dart
  data/demo_notification_repository.dart
  presentation/notifications/
```

Nothing from this page is written to the phone or to a log.

## Tests

`test/features/discovery/notifications_page_test.dart` covers the sentence of every kind, the groups, opening, reading one and all, every failure, and the page in the light, in the dark, on a small phone and in very large text. `test/flows` reads one and sees the bell count down.
