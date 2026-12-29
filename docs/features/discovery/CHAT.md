# Discovery: chat

The Chats tab with everybody the person writes with, and one chat: its messages, until when it takes new ones, and the field to write in. Two people have a chat, also when one accepted the other for an [opportunity](OPPORTUNITIES.md), and so do the people of an activity.

**Status:** built with sample data. Connecting it means one class in `data/` that implements `ChatRepository`, with the live connection, and one line in `lib/app/bootstrap.dart`. The backend asks for the scope `chat:use`.

## Where the data comes from

The backend's rules are in its [CHAT.md](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/CHAT.md).

| The app | Route |
| --- | --- |
| Shows all chats | `GET /conversations`, the last active first, page by page |
| Opens a chat | `GET /conversations/{id}` and `GET /conversations/{id}/messages` |
| Scrolls up | `messages?before=` the lowest `sequence` it has |
| Hears of a change, or comes back to the front | The chat, then `messages?after=` the highest `sequence`, until `hasMore` is false |
| Sends | `POST /conversations/{id}/messages` |
| Has shown the newest message | `PUT /conversations/{id}/read` |
| Connects | `POST /connections/requests` |
| Says that the person is writing | The message `typing` over the live connection |
| Deletes an own message | `DELETE /conversations/{id}/messages/{messageId}` |
| Mutes and unmutes | `PUT /conversations/{id}/mute` |
| Leaves a chat of two, or a closed one of a group | `POST /conversations/{id}/leave` |
| Leaves an open group | `POST /activities/{id}/leave` |
| Shows when an activity is, and the faces of its people | `GET /activities/{id}` and `GET /activities/{id}/members` |
| Reports one message | `POST /reports` with `targetType` `message` |

- **Live.** `ChatRepository.signals` carries what the server says for all chats. The list and the page listen first and read then, so nothing falls between the two. A signal names what to read again and holds no message.
- **After a new connection**, or when signals were lost, the list loads again. An open chat is read from its first message on the page, because a message above may have been deleted meanwhile.
- **Sending once.** Each message gets a random `clientMessageId`, which stays the same with every attempt. Nothing is sent again by itself: a failed message says "Not sent" and waits for a tap.
- **In order.** Messages are sent one after the other, and catching up waits its turn. Otherwise a message on its way would also arrive as a new one.
- **A text the backend refuses** (`invalid_message`) goes back into the field.
- **Own messages.** The repository sets `isMine` by comparing `senderId` with the signed-in account.

## The list

What is new leads as portraits, up to ten; the rest are rows. A chat that changed is read by itself and moves to its place, so the person keeps theirs. One that answers 404 leaves the list.

A row shows the last message, or who is typing, or that the chat is closed or until when a chat of two is open. Pressing and holding it opens the same menu as "…" in the chat. Screen readers offer that as an action.

## Typing, deleting and muting

- **Typing** is told at most every three seconds while the field has text. "Riya is typing" shows for five seconds after the last signal and ends at once with their message. Nothing says that somebody stopped.
- **Deleting** is for own messages and for everyone, also in a closed chat. The app asks first, because it cannot be undone. A message without text shows "Message deleted" and has no actions. An older answer never brings the words back.
- **Muting** silences the phone for one chat. Messages still arrive and count as unread, and nobody else is told.

## A group

The title and the time of the activity stand on top. A message only names its sender, so the faces come from the list of members. Without the activity or its members the chat still works; it then shows letters and leaves out what depends on them.

An open group is left with the activity, which frees the seat. The host cannot leave and has no such step. Seven days after the end or after a cancellation the group closes; it can then be read, and left by itself. The time is shown only once the activity is over.

Blocking somebody in a group keeps the chat open and takes their messages out of it.

## Leaving a chat of two

It goes away for the person and closes for both, while the two stay connected. It comes back when the two agree to be in contact again.

## Until when, between two people

| `canSend`, `closesAt` | The page |
| --- | --- |
| Open, no end | Only the field |
| Open, with an end | The time in words, and a step to stay in contact |
| Closed, or `closesAt` has passed | No field. Everything can still be read |

The step follows how the two stand: "Connect", "Requested", or "Answer" when the other one asked. The app never says why a chat is closed, because the backend does not either.

A chat does not hold how the two stand. `chatContactProvider` reads it from the meeting in `GET /now/me` or from the sent request, whichever names this `conversationId`. Both are gone some time after the meeting. The page then offers "Connect", and `ChatRepository.connect` turns a 409 `request_already_waiting` into the request that waits, by its `requestId` and `direction`. No profile is read for this.

## Safety

- The tip about a public place stands above the first message of a chat that WE CAN NOW opened.
- "…" reports or blocks the person, or reports the activity of a group. Pressing and holding a message of somebody else reports that message, and in a group also leads to their profile or blocks them; screen readers offer the same as an action.
- Messages are plain text. An address in one cannot be tapped.
- No message, draft, name or typing signal is written to the phone or to a log. A draft and messages that were not sent are gone when the page closes.

## Not here yet

- Phone alerts. Muting is stored, and matters once they exist.
- Replies, reactions and photos, which the backend does not have. The app does not say who has read a message.

## Where things are

```text
lib/features/discovery/
  domain/conversation.dart, chat_message.dart, chat_repository.dart, chat_signal.dart
  data/demo_chat.dart, demo_chat_repository.dart
  presentation/chat/     one chat, its menu, typing
  presentation/chats/    the Chats tab
```

In the demo, whoever is met types, writes first and answers three times. Bikash's chat, opened from the notifications, shows a closed one.

## Tests

`test/features/discovery/chats_page_test.dart` covers the list, live changes, typing, paging, the menu, failures and every look. `chat_page_test.dart` covers messages, groups, typing, deleting, muting, leaving, live changes, older ones, sending, failures, every state of the closing time, reports and blocks, and the page in the light, in the dark, on a small phone and in very large text. `demo_chat_test.dart` holds the sample data to the backend's rules. `test/flows` goes from a request to the chat, and from a notification to a closed one.
