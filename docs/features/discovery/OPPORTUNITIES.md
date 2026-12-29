# Discovery: opportunities

Finding something to do together, applying for it, and making one: the list, the page of one, who applied, and the pages to make and change an own one.

**Status:** complete with sample data. Connecting it means one class in `data/` for each of `OpportunityRepository` and `OpportunityPublisher`, and their lines in `lib/app/bootstrap.dart`. The page of one reads through `ItemRepository`, see [ITEM_PAGES.md](ITEM_PAGES.md).

The backend's rules are in its [OPPORTUNITIES.md](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/OPPORTUNITIES.md) and [CONTENT_CHANGES.md](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/CONTENT_CHANGES.md).

## Where the data comes from

| The app | Route |
| --- | --- |
| Lists them, the newest first | `GET /opportunities` with `area`, `category`, `arrangement` and `skill` |
| Kinds and skills to choose from | `GET /opportunities/categories`, `GET /opportunities/skills` |
| "Yours" | `GET /discovery/mine?type=opportunity` and `type=application`, each with `when=current` and `past` |
| Opens one | `GET /opportunities/{id}` |
| Applies, takes it back | `POST /opportunities/{id}/applications`, `.../{applicationId}/withdraw` |
| Saves a draft, changes one | `POST /opportunities`, `PUT /opportunities/{id}` |
| Sends it to the team, closes it | `POST /opportunities/{id}/publish`, `/close` |
| Shows who applied | `GET /opportunities/{id}/applications?status=` |
| Accepts, declines | `POST .../{applicationId}/accept`, `/decline` |
| Reports one, or what somebody wrote | `POST /reports` with `targetType` `opportunity` or `opportunity_application` |

## Pages

| Address | Page |
| --- | --- |
| `/lists/opportunities`, with `?yours` for the own ones | `OpportunitiesPage` |
| `/items/opportunity/<id>` | `OpportunityPage` |
| `/opportunities/<id>/applicants` | `ApplicantsPage` |
| `/opportunities/new` | `MakeOpportunityPage` |
| `/opportunities/<id>/edit` | `EditOpportunityPage` |

The page of one is a letter from the person who published it (`Letter`). The same widget shows "What others see" before anything is sent, so the two cannot differ.

## Applying

- An introduction of 1 to 200 characters is required. Only the publisher reads it, and the app says so.
- It can be taken back while it waits, and sent three times in all. After an answer it is final.
- Nobody but the publisher learns how many people applied.
- Accepting opens a chat of the two. Several people can be accepted, and the opportunity stays open.
- Declining tells the person, without a reason. The app asks before it.

## Making one

`/opportunities/new` asks four things, one page each: what kind, the words, where and which skills, and until when. The preview follows, with "Send to our team" and "Save as draft".

- **Checked first.** The team looks at each one before others see it. Until then it cannot change, only be closed.
- **Never twice.** The backend has no id from the app for a new opportunity. `saveOpportunity` therefore remembers that it was sent. When an answer was lost, the next try looks among the drafts for the same words and goes on with that one. When only sending it to the team failed, the next try does only that.
- **A refusal** names a field. The page goes back to its question, says there what is wrong and keeps everything else.
- **Until when.** Without a last day it closes 60 days after others first see it. A chosen day ends at midnight in Nepal and is at most 180 days away.
- **Three a day.** The page says when the next one is possible and keeps the words.
- **Half-finished.** The answers stay in the phone's secure storage (`OpportunityFormStore`). They are forgotten once saved, on signing out and when the session ends.

## Changing one

| It is | What happens |
| --- | --- |
| A draft | Saved at once |
| A draft that the team sent back | Saved and sent to the team again |
| Being checked | Cannot change |
| On | A new last day and community count at once. Anything else waits for the team, and others see the old version until then |
| Closed | Final. People who applied can still be answered for 30 days |

Limits are in `OpportunityLimits` and must match the backend's.

## When something is refused

| Answer | The app |
| --- | --- |
| 409 `profile_incomplete`, `profile_hidden` | Says which steps are missing, leads to the [profile](PROFILE.md) and keeps the words |
| 409 `listing_closed` while applying | "This just closed", and the way to others |
| 409 `already_applied` | Says that applying again is not possible |
| 409 `application_closed` while answering | "This one is gone", and loads the list again |
| 409 `not_in_community`, `deadline_passed` | Back to the last question |
| 400 on the words | Next to the words, which stay |
| 429 | Says when it is possible again |
| No connection while sending | "That did not go through", with Try again |
| 404 | "Not available", without a reason |
| 401 | Back to Get started, "session ended" |

## Where things are

```text
lib/features/discovery/
  domain/opportunity_*.dart, own_opportunity.dart
  data/demo_opportunit*.dart, secure_opportunity_form_store.dart, opportunity_form_codec.dart
  presentation/
    opportunities/      the list, "Yours" and the filter
    opportunity/        the page of one, applying, and who applied
    make_opportunity/   the four questions, the preview and editing
```

## Data and logs

The half-finished form is the only thing written to the phone, encrypted. An introduction lives in memory until it is sent or the page closes. No title, text, introduction or name is written to a log.

## Trying it

Run the demo as the [home page](HOME.md#trying-it) says. "Yours" holds one of each: with people who applied, a draft, one being checked, one that was sent back and a closed one. Nobody finishes a check in the demo. A phone number in the words shows a refusal, and a fourth one within a day the limit.

## Tests

In `test/features/discovery`: `opportunity_form_test.dart` covers the rules, the stored form, saving once and the rules of the sample data. `opportunity_page_test.dart`, `opportunity_applicants_test.dart`, `opportunities_page_test.dart` and `make_opportunity_page_test.dart` cover every action and refusal, and each page in the light, in the dark, on a small phone and in very large text. `test/flows` applies for one, takes it back, answers somebody and makes a new one through the real router.
