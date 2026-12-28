# Discovery: chat

One chat: its messages, until when it takes new ones, and the field to write in.

**Status:** built with sample data. Connecting it means one class in `data/` that implements `ChatRepository`, with the live connection, and one line in `lib/app/bootstrap.dart`. The list of all chats (the Chats tab) is not built.

## Where the data comes from

The backend's rules are in its [CHAT.md](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/CHAT.md).

| The app | Route |
| --- | --- |
| Opens a chat | `GET /conversations/{id}` and `GET /conversations/{id}/messages` |
| Scrolls up | `messages?before=` the lowest `sequence` it has |
| Hears of a change, or comes back to the front | The chat, then `messages?after=` the highest `sequence`, until `hasMore` is false |
| Sends | `POST /conversations/{id}/messages` |
| Has shown the newest message | `PUT /conversations/{id}/read` |
| Connects | `POST /connections/requests` |
| Reports one message | `POST /reports` with `targetType` `message` |

- **Live.** `ChatRepository.changes` sends an event for `{"kind": "conversation"}` and after every new connection. The page listens first and reads then, so nothing falls between the two. A signal holds no text.
- **Sending once.** Each message gets a random `clientMessageId`, which stays the same with every attempt. Nothing is sent again by itself: a failed message says "Not sent" and waits for a tap.
- **In order.** Messages are sent one after the other, and catching up waits its turn. Otherwise a message on its way would also arrive as a new one.
- **A text the backend refuses** (`invalid_message`) goes back into the field.
- **Own messages.** The repository sets `isMine` by comparing `senderId` with the signed-in account.

## Until when

| `canSend`, `closesAt` | The page |
| --- | --- |
| Open, no end | Only the field |
| Open, with an end | The time in words, and a step to stay in contact |
| Closed, or `closesAt` has passed | No field. Everything can still be read |

The step follows how the two stand: "Connect", "Requested", or "Answer" when the other one asked. The app never says why a chat is closed, because the backend does not either.

A chat does not hold how the two stand. `chatContactProvider` reads it from the meeting in `GET /now/me` or from the sent request, whichever names this `conversationId`. Both are gone some time after the meeting. The page then offers "Connect", and `ChatRepository.connect` turns a 409 `request_already_waiting` into the request that waits, by its `requestId` and `direction`. No profile is read for this.

## Safety

- The tip about a public place stands above the first message of a chat that WE CAN NOW opened.
- "…" reports or blocks the person. Pressing and holding a message of somebody else reports that message; screen readers offer the same as an action.
- Messages are plain text. An address in one cannot be tapped.
- No message, draft or name is written to the phone or to a log. A draft and messages that were not sent are gone when the page closes.

## Not here yet

- The Chats tab with the list of all chats, and leaving a chat (`POST /conversations/{id}/leave`), which belongs to that list.
- Group chats of activities. The page can show one, with the title and who wrote what, for the tap on a notification, but it has no menu yet.

## Where things are

```text
lib/features/discovery/
  domain/conversation.dart, chat_message.dart, chat_repository.dart
  data/demo_chat.dart, demo_chat_repository.dart
  presentation/chat/
```

In the demo, whoever is met writes first and answers three times. Bikash's chat, opened from the notifications, shows a closed one.

## Tests

`test/features/discovery/chat_page_test.dart` covers messages, live changes, older ones, sending, failures, every state of the closing time, reports and blocks, and the page in the light, in the dark, on a small phone and in very large text. `demo_chat_test.dart` holds the sample data to the backend's rules. `test/flows` goes from a request to the chat, and from a notification to a closed one.
