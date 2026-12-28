# Discovery: notifications

What happened while the person was away, the newest first, in the groups Today, Yesterday and Earlier.

**Status:** built with sample data. Connecting it means one class in `data/` that implements `NotificationRepository`, and one line in `lib/app/bootstrap.dart`.

## Where the data comes from

`GET /notifications?cursor=&limit=` and `PUT /notifications/{id}/read`. The number on the bell is `unread` of `GET /discovery/home`.

- **Kinds.** `NotificationKind` has all 58 codes of the backend, by the same names. A code the app does not know is left out, because the backend adds some over time.
- **Words.** The backend sends no text. The sentences are in `app_en.arb`, one message for each `NotificationTopic`.
- **Nobody is named** in `activity_requested`, `community_requested` and `application_received`. Each stands for everybody who waits, so the sentence says "Someone".
- **Opening one** marks it as read at once. A 404 means the backend took it back, for example because the request was answered, and is not worth a message.
- **The bell** is counted again once, when the person leaves the page after reading something.

## Where a tap leads

| Kind | Page |
| --- | --- |
| Activity, event, community, opportunity, application | The page of `subjectId` |
| Connection | The person in `actor` |
| We Can Now | The invitations, or the person's own time |
| Photo, new name | The profile |
| Message, warning, removed content | Pages still to come |
| `report_reviewed` | None |

The app never opens what the person may no longer see: each page asks the backend itself.

`subjectId` is the post, not the community, for `community_replied`; the chat for `message_received`; and the request for a connection. The class that reads the backend must not take those for the page to open.

## Not in the backend yet

| Asked for | Until then |
| --- | --- |
| The title in `subject` | "Asha invited you to an activity." It still opens. |
| The community of `community_replied` | It is only marked as read |
| The photo of `actor` | The first letter of the name |
| Marking all as read up to a time | The link must stay hidden |

Settings and quiet hours exist in the backend (`/notifications/settings`, `/notifications/quiet-hours`). Their page comes with the profile, and alerts on the phone come later.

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
