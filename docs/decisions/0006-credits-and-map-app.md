# 0006 — Open checked links and the phone's map app

Proposed on 2026-12-28 · Owner — frontend maintainers

## Context

The page of a place shows who made its photo, with a link the licence asks for. A registered person needs the link of an online event. Both addresses come from the backend and lead to hosts the app cannot know in advance, while `ExternalLinkOpener.open` allows a fixed list only. Directions need the phone's map app, because WeCan shows no map.

## Decision

1. `ExternalLinkOpener.openChecked` opens any HTTPS address without credentials in it. It is for addresses that WeCan's team checked before the backend sends them: the credit of a place's photo, and the link of an event, whose every change waits for staff.
2. Such a page opens in the phone's in-app browser sheet, only when somebody taps it. The page shows the credit's text or the site's name first.
3. An address that only a person typed, for example in a chat or a description, never goes through it. Descriptions are shown as plain text.
4. `MapAppOpener` builds the address itself from the place's position and name: `maps.apple.com` on iPhone and `geo:` on Android. The app asks for no location permission.

## Alternatives

| Option | Why not |
| --- | --- |
| A list of allowed photo sites | A credit from a new site would stop working until the next app version, against its licence |
| Leaving the credit without a link | The licence asks for it |
| A map inside the app | The owner ruled it out |

## Tradeoffs

- A mistake by staff can lead to a bad page. It runs in the system's browser sheet, without the app's cookies or data.
- A map app learns which place was opened, as it would from a typed address.
