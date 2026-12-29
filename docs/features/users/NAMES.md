# Users — name and username

The two public names of a person: the display name that everybody sees, and the username that is theirs alone. The backend contract is [NAME_CHANGES](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/users/NAME_CHANGES.md).

**Status:** built with sample data. Connecting it means one class in `data/` for `AccountNamesRepository`.

## The pages

| Page | Address | What it does | Backend |
| --- | --- | --- | --- |
| Your names | `/profile/names` | Both names, and from when on each may change | `GET /account/names` |
| One name | `/profile/names/<displayName or username>` | Changes it. It opens only from the page above | `PUT /account/names/display-name`, `/username`, `GET /account/names/username-availability` |

## Rules

- **A name stays** for 14 days, a username for 30. The page shows the date instead of the button. The dates come from the backend.
- **The check** of a username starts 400 ms after typing stops. A newer letter drops the one that runs. After a 429 it pauses as long as asked and goes on by itself. It reserves nothing, so saving can still find the name taken.
- **A name that breaks a rule** is not asked about. The rules are those of [registration](../registration/SIGN_UP.md).
- **Before a username changes** the app asks once more, because the old one is lost.
- **When the team took a name away** the page says so and leads to a new one, whatever the dates say. The notification about it opens this page.
- The names are not stored on the phone, not logged and not in an address.

## When something is refused

| Answer | The app |
| --- | --- |
| 409 `username_unavailable` | "Already taken", under the name |
| 400 `name_not_allowed`, `invalid_display_name`, `invalid_username` | Says so under the name |
| 409 `change_too_soon` | Goes back and shows the date |
| 429, no connection | Says so in one sentence; the name stays |
| 401 | Back to Get started, "session ended" |

## Where things are

`lib/features/users/` has `AccountNames` and its repository in `domain/`, the samples in `data/` and the pages in `presentation/names/`. The profile needs the names too. It may not use this feature's presentation, so `bootstrap` hands them over as `ownNamesProvider`.

## Tests

`test/features/users/names_pages_test.dart` covers each page in every look, the check with its pause and its late answers, each refusal, and the waiting times in the demo.
