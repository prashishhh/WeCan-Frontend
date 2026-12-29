# Discovery: Plans

The Plans tab: the activities and events the person hosts, joined, asked for or was invited to.

**Status:** the page is built with sample data. Connecting it means one class in `data/` that implements `PlanRepository`, and one line in `lib/app/bootstrap.dart`. "Make a plan" and answering the people who want to join are the next parts: until then the first says "This page is still being built.", and "See requests" opens the activity.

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

## States

| State | Shown |
| --- | --- |
| Loading | The title and filters stay, with a progress ring |
| No plans yet | "Nothing planned yet", Make a plan and Look around |
| Nothing past | One plain sentence |
| A kind is switched off (404, or null on the home page) | Its name is left out; without both the tab is |
| An answer cannot be given (full, started, taken back) | A short message, and the page loads again |
| The profile is unfinished | The steps that are missing |
| No connection, other failures, 401 | As in [LISTS.md](LISTS.md) |

An answer is sent once and never repeated by itself.

## Where things are

```text
lib/features/discovery/
  domain/own_plan.dart              a plan, its status and the person's part in it
  domain/plan_repository.dart       the contract
  data/demo_own_plans.dart          the sample plans
  data/demo_plan_repository.dart    lists them
  presentation/plans/               the page, its state, its words and its entries
```

## Data and logs

Nothing from this page is written to the phone or to a log.

## Tests

`test/features/discovery/plans_page_test.dart` covers the order, the answers, chats, past plans, events, every failure, and the page in the light, in the dark, on a small phone and in very large text. `test/flows` accepts an invitation and opens its chat.
