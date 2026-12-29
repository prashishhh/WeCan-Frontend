# Discovery — the own profile

What a person says about themselves, their photos, and whether others see any of it. The backend contracts are [DISCOVERY_PROFILE](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/DISCOVERY_PROFILE.md) and [PHOTOS](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/PHOTOS.md). The two public names belong to [users](../users/NAMES.md).

**Status:** built with sample data. Connecting it means one class in `data/` for `ProfileRepository`, and signing in with the scopes `profile:edit` and `discovery:use`, which `LoginClient.scope` does not ask for yet.

## The pages

| Page | Address | What it does | Backend |
| --- | --- | --- | --- |
| Profile | `/profile` | The page as others see it, and the one step that comes next. The menu holds photos, names, hiding and the [settings](../settings/SETTINGS.md) | `GET /discovery/profile`, `GET /discovery/profile/photos`, `PUT /discovery/profile/visibility` |
| Edit | `/profile/edit` | Every answer in one list, and the switch for the age | `PUT /discovery/profile` |
| One question | `/profile/edit/<question>` | About you, looking for, interests, city or languages | `PUT /discovery/profile`, `GET /discovery/interests`, `/languages`, `/areas` |
| Photos | `/profile/photos` | How the check of each photo stands; the order, changing, removing, adding | `PUT …/photos/order`, `DELETE …/photos/{id}` |
| A chosen photo | `/profile/photos/new` | Shows the picture before it is sent. It opens only from the pages that choose one | `POST …/photos` |
| Finish | `/profile/finish` | The five steps, from the first open one | the same |
| Show my profile | `/profile/show` | Who sees what, and agreeing to it | `PUT …/visibility` |

Every "Finish your profile" in the app leads to `/profile/finish`. When nothing is open there, it asks about showing the profile instead, and says so when the photo is still being checked.

## Rules

- **A save sends all answers** and takes everything, the age too, from what comes back. The age is never sent.
- **The age** is always known to its owner and shown to others only after they turn it on. Nobody ever sees the birth date.
- **A visible profile cannot lose an answer it needs.** The button waits. While nobody sees the profile, an answer may be taken away.
- **The text** has 20 to 300 visible characters. The interests are up to 10, the languages up to 5.
- **Steps save one by one**, so "Later" loses nothing. A text that is still too short asks first.
- **A photo that waits is no step.** The backend still calls it missing. The app reads the photos too and says that it is being checked, also on the home page.
- **Photos:** up to four, ten uploads a day. The team looks at each one first. The first one has to show the face. Changing an approved photo leaves the old one until the new one is approved. Removing the last one that shows the person hides the profile, and the question before says so.
- **Being shown** takes a yes to exactly the document the backend names (`consent.id`). When it changed meanwhile, the page loads again and nothing is agreed. Without one, nobody can be shown. The link opens like other links from the backend, see [decision 0006](../../decisions/0006-credits-and-map-app.md).
- **A lost answer to an upload** is no failure when the photo turns out to be there. Nothing is sent twice by itself.

## Safety and privacy

- The app gets the one picture the person chose and needs no permission, see [decision 0007](../../decisions/0007-choosing-one-photo.md). It never sends where the picture was taken.
- Only the city is shown. There is no map, no distance and no position.
- Answers and names are left out of every log: their classes print nothing. Nothing is stored on the phone.
- A chosen picture travels between pages in memory, never in an address.

## When something is refused

| Answer | The app |
| --- | --- |
| 400 `contact_details_not_allowed`, `text_not_allowed`, `invalid_bio` | Says so under the text, which stays |
| 400 `photo_too_small` | Offers to choose another one |
| 400 `photo_not_readable`, `photo_too_large`, 503 `photos_unavailable` | Says so in one sentence |
| 409 `limit_reached` | "All four places are taken", and loads again |
| 409 `first_photo_needs_face` | Explains the rule |
| 429 `rate_limited` for a photo | "You can add 10 in 24 hours" |
| 409 `consent_outdated` | Loads the new document and asks again |
| 409 `profile_incomplete` | "One more thing first", and the way to the step |
| 503 `consent_unavailable` | "Profiles can't be shown right now" |
| 401 | Back to Get started, "session ended" |

Elsewhere, a 409 `profile_hidden` offers "Show my profile".

## Where things are

```text
lib/features/discovery/
  domain/        OwnProfile, ProfileAnswers, ProfilePhoto, ProfileRepository
  data/          DemoProfile, shared with the home page and We Can Now, and its repository
  presentation/profile/
    profile_controller.dart   everything the pages show, and how the profile stands
    answer_draft.dart         an answer while it changes, for editing and the steps
    widgets/profile_question_view.dart   each question, for editing and the steps
lib/design_system/widgets/
  layout/        AskPage, SheetPage, FeatureWords
  inputs/        HeadlineField
```

## Trying it

Run the demo as the [home page](HOME.md#trying-it) says and press the picture at the top right. With `--dart-define=DEMO_NEWCOMER=true` the profile is empty: the five steps lead to a photo, which is approved after 20 seconds. The news about it opens "You are ready".

The username `priya` is taken, a phone number in the text is refused, and "WeCan Support" is not allowed as a name.

## Tests

`test/features/discovery/profile_rules_test.dart` covers how a profile stands and the backend's rules in the demo. `profile_pages_test.dart` shows every page in light, dark, on a small phone and in very large text, and covers each refusal, a lost upload and a stopped one. `test/flows` goes from an empty profile to one that others see.

## Before the launch

- The document about showing the profile has to be published. Until then the backend refuses to show anybody.
- The list of areas names its sources on the licences page, as they ask.
