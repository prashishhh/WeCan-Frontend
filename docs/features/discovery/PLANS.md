# Discovery: Plans

The Plans tab and making a plan: the activities and events the person hosts, joined, asked for or was invited to.

**Status:** the page is built with sample data. Connecting it means one class in `data/` that implements `PlanRepository`, and one line in `lib/app/bootstrap.dart`. Making a plan needs `PlanMaker` as well. Hosting is the next part: answering the people who want to join, inviting, editing and cancelling a published plan, and the cover of an event. Until then "See requests" opens the activity.

## Where the data comes from

| Part | Backend route |
| --- | --- |
| Upcoming | `GET /discovery/mine?type=activity` or `event`, `when=current` |
| Past | The same with `when=past` |
| On top | `GET /discovery/mine?type=activity&needsAnswer=true` |
| Accept | `POST /activities/{id}/join` |
| No thanks | `POST /activities/{id}/leave` |

`needsAnswer`, `waiting`, `going`, `capacity` and `conversationId` come with the backend's pull request 84. They must be in its published contract before this page is connected.

- **Order.** The backend sends the soonest first, and past plans the latest first. The app only moves drafts to the end, under "Not published yet", because nobody else counts on them.
- **Nothing shows twice.** What waits for an answer leads and is left out below, and so is the next plan. If the answers fail to load, invitations stand in the list with the word "Invited".
- **The next plan** is the soonest published one the person is in, the same rule as on the home page.
- **Being refused.** The backend never lists a request that was declined, and the page never says that one was.
- **Pages.** 20 at a time, as in [LISTS.md](LISTS.md). Further answers load with "Show more".

## How a plan looks

| It is | Look |
| --- | --- |
| An invitation, or people who want to join | `AnswerEntry`: what is asked is the headline, with the answers below |
| The next plan | `NextPlanPanel`: on the event's cover, or on navy with the host's face |
| Any other | `PlanEntry` under the title of its day: the host's face or the cover, how the person stands with it, who hosts it and how many are in |
| An event without a cover | The weekday and the day on navy |

The chat button shows only when the backend names a chat.

## Making a plan

`/plans/new` asks which kind, then What, When, Where and Who, and shows what others will see. Nothing is sent before "Publish" or "Save as draft".

| Step | Backend route |
| --- | --- |
| Which kind, and how many are left | `GET /discovery/plan-allowance` |
| Kinds, places, communities | `GET /discovery/categories`, `GET /places`, `GET /discovery/mine?type=community` |
| Save as draft, and the first half of Publish | `POST /activities` or `POST /events`, then `PUT` for later changes |
| Publish | `POST /activities/{id}/publish` or `POST /events/{id}/publish` |

- **Never twice.** Each form has one random `clientId`, sent as `clientActivityId` or `clientEventId` with every try. When an answer was lost, the next try gets the same draft back and then writes the current answers into it with `PUT`. When only publishing failed, the next try publishes the same draft.
- **Limits** are in `PlanLimits` and must match the backend's `ACTIVITIES.md` and `EVENTS.md`. The form stops at them; the backend decides.
- **A refusal** names a field. The page goes back to its question, says what is wrong there and keeps everything else.
- **Where.** A city or municipality and words. Listed places that fit the words are offered, and `placeId` is only sent for one of them. The phone's position is never asked.
- **Times** are Nepal's. The form warns when an event that has to be checked starts within 24 hours, and lets the person go on.
- **Half-finished.** The answers stay in the phone's secure storage (`PlanFormStore`), because they can say where the person will be. They are forgotten once the plan is saved, on signing out and when the session ends.

## A draft

Drafts stand at the end of the list, under "Not published yet". After "Save as draft" the list opens at the new one (`planToShowProvider`).

| Button on its page | Backend route |
| --- | --- |
| Publish | `POST /activities/{id}/publish` or `POST /events/{id}/publish` |
| Edit | The same questions with the draft's answers, then `PUT` |
| Delete draft | `POST /activities/{id}/cancel` or `POST /events/{id}/cancel`, after a question. The backend leaves such a draft out of every list and deletes it after 30 days |

- `/plans/:type/:id/edit` reads the answers with `PlanMaker.answers`, made from `GET /activities/{id}` or `GET /events/{id}`.
- Changes to a draft are not kept on the phone. Closing the questions with changes asks first.
- A half-finished form on the phone about the same draft is forgotten once the draft is published, changed or deleted. Going on from it would undo that.

## States

| State | Shown |
| --- | --- |
| Loading | The title and filters stay, with a progress ring |
| No plans yet | "Nothing planned yet", Make a plan and Look around |
| Nothing past | One plain sentence |
| A kind is switched off (404, or null on the home page) | Its name is left out; without both the tab is |
| An answer cannot be given (full, started, taken back) | A short message, and the page loads again |
| The profile is unfinished | A sheet that leads to the profile; a plan being made stays on the phone |
| None left today | The kind is quiet and says when the next one is possible |
| 429 while saving | A short message; the plan stays on the phone |
| No connection, other failures, 401 | As in [LISTS.md](LISTS.md) |

An answer is sent once and never repeated by itself.

## Where things are

```text
lib/features/discovery/
  domain/own_plan.dart              a plan, its status and the person's part in it
  domain/plan_repository.dart       the contract
  data/demo_own_plans.dart          the sample plans
  data/demo_plan_repository.dart    lists them
  domain/plan_form.dart             the answers, their limits and what is missing
  domain/plan_maker.dart            the contract for making plans, and saving without doubles
  domain/plan_form_store.dart       the contract for keeping a half-finished plan
  data/secure_plan_form_store.dart  keeps it in the secure storage
  presentation/plans/               the page, its state, its words and its entries
  presentation/make_plan/           the questions, the preview and the end
  presentation/questions/           the midnight steps, shared with "I'm free"
```

## Data and logs

Only a half-finished plan is written to the phone, encrypted and left out of backups. Nothing is written to a log.

## Tests

`test/features/discovery/plans_page_test.dart` covers the order, the answers, chats, past plans, events, every failure, and the page in the light, in the dark, on a small phone and in very large text. `plan_form_test.dart` covers the limits, saving without doubles and the storage; `make_plan_page_test.dart` every question, refusal and look. `test/flows` accepts an invitation, opens its chat, and makes a plan.
