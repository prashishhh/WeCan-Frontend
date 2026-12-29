# 0007 — Choose one photo with the phone's own picker

Proposed on 2026-12-29 · Owner — frontend maintainers

## Context

The organizer of an event can show a cover photo. The app has to get one photo from the phone without seeing the others, and without a place, a name or a device in the file it sends.

## Decision

1. `PhotoPicker` in `lib/core/photos` is the only way to a photo. It uses `image_picker`, which the Flutter team maintains.
2. It opens the system's picker: `PHPicker` on iPhone and the Android photo picker. Both run outside the app and hand over the one photo that was chosen, so the app asks for no permission and declares none on Android.
3. `requestFullMetadata` is off. The photo is made at most 2400 points long and saved again, and the backend removes what metadata is left before anybody else sees it.
4. The camera is never opened. Apple still asks for a sentence about the camera and the photo library, because the package contains both; `Info.plist` says plainly what the app does.
5. An error names the kind of problem, never the file.

## Alternatives

| Option | Why not |
| --- | --- |
| Asking for access to all photos | The app needs one photo. Apple and Google both turn down apps that ask for more |
| `file_picker` | Offers any kind of file, where only photos are taken |
| Own code for each phone | Two more pieces of native code to keep up with every system update |

## Tradeoffs

- On an older Android phone the system can close the app while the picker is open. The choice is lost then and has to be made again; nothing else is, because the cover is chosen after the event was saved.
- The picker leaves a smaller copy in the app's own temporary folder. The system empties that folder, no other app can read it, and it is not part of a backup.
