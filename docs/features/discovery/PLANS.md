# Discovery: Plans

The Plans tab and making a plan: the activities and events the person hosts, joined, asked for or was invited to.

**Status:** complete with sample data. Connecting it means one class in `data/` for each of `PlanRepository`, `PlanMaker` and `PlanHost`, and their lines in `lib/app/bootstrap.dart`. The page of a plan reads through `ItemRepository`, see [ITEM_PAGES.md](ITEM_PAGES.md).

## Where the data comes from

| Part | Backend route |
| --- | --- |
| Upcoming | `GET /discovery/mine?type=activity` or `event`, `when=current` |
| Past | The same with `when=past` |
| On top | `GET /discovery/mine?type=activity&needsAnswer=true` |
| Accept | `POST /activities/{id}/join` |
| No thanks | `POST /activities/{id}/leave` |

`needsAnswer`, `waiting`, `going`, `capacity`, `conversationId`, `canJoin`, `canRegister` and `plan-allowance` come with the backend's pull request 84. They must be in its published contract before Plans is connected.

- **Order.** The backend sends the soonest first, and past plans the latest first. The app only moves drafts to the end, under "Not published yet", because nobody else counts on them.
- **Nothing shows twice.** What waits for an answer leads and is left out below, and so is the next plan. If the answers fail to load, invitations stand in the list with the word "Invited".
- **The next plan** is the soonest published one the person is in, the same rule as on the home page.
- **Being refused.** The backend never lists a request that was declined, and the page never says that one was.
- **Pages.** 20 at a time, as in [LISTS.md](LISTS.md). Further answers load with "Show more".

## How a plan looks

| It is | Look |
| --- | --- |
| An invitation, or people who want to join | `AnswerEntry`: what is asked is the headline, with the answers below |
| The next plan | `NextPlanPanel`: the day and the time large on navy with the host's face, or under the event's cover |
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

## The page of a plan

`PlanPage` shows an activity or an event at `/items/activity/<id>` and `/items/event/<id>`. An activity is the time large on navy with the host's face; an event is its cover with a sheet below. What stands on it follows from the plan alone:

| The person | Can |
| --- | --- |
| Is not in it | Join, Ask to join or Register. Otherwise the page says that it is full, started, over or cancelled. When `canJoin` or `canRegister` is false without such a reason, it says "You can't join this plan" and never guesses why |
| Was invited | Accept, or No thanks |
| Asked to join | Take back the request |
| Is in it | Open the group chat, see who is going (activity), read updates and open the link (event), leave |
| Hosts an activity | See requests, Invite, People, Edit, Cancel |
| Organizes an event | Send an update, People, Cover, All updates, Edit, Cancel |

- An event that waits for the team can only be cancelled. A refusal, a refused cover and a change that waits are said on the page, with the team's words when there are any.
- Nothing can be edited, invited or removed once the plan started. The backend checks all of it again.

## Hosting

Each part has its own address under `/plans/<activity or event>/<id>/`. An address for the wrong kind leads home, and a part of somebody else's plan says "Not available", as the backend answers 404.

| Part | Address | Backend route |
| --- | --- | --- |
| Requests, going, invited | `requests`, `people` | `GET /activities/{id}/members?status=` |
| Accept, Decline, Remove, Take back | | `POST /activities/{id}/members/{userId}/accept`, `/decline`, `/remove` |
| Invite | `invite` | `GET /connections`, `POST /activities/{id}/invitations` |
| Who registered | `registered` | `GET /events/{id}/registrations`, `DELETE` for one of them |
| Updates | `updates` | `GET /events/{id}/updates` |
| Send an update, or say why it was cancelled | `updates/new`, `updates/why` | `POST /events/{id}/updates` |
| Cover | `cover` | `PUT` and `DELETE /events/{id}/cover` |
| Edit | `edit` | `PUT /activities/{id}` or `/events/{id}` |
| Cancel | | `POST /activities/{id}/cancel` or `/events/{id}/cancel` |

- **Asking first.** Decline, Remove, Take back, Cancel and Remove photo ask before anything is sent, because somebody else is told or cannot come back. Accept and Invite do not.
- **An update is sent once.** Each page of `WriteUpdatePage` has one `clientUpdateId` for all its tries. An event has five updates a day, for up to seven days after its end or cancellation. Words are never kept on the phone.
- **Names only.** The organizer of an event sees the names of the people who registered and nothing else. People who registered never see each other.
- **Inviting** offers the person's connections and how each one stands with the activity. When something happened meanwhile, the backend's refusal corrects the row.
- **A cover** is chosen as [decision 0007](../../decisions/0007-choosing-one-photo.md) describes. Others keep seeing the old one until the team has checked the new one.
- **Editing** uses the questions of making a plan, starting at the preview's answers. The kind cannot change, and the number of seats cannot go below the people who are in.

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
  domain/plan_host.dart             the contract for looking after a plan
  domain/plan_people.dart           members, guests and updates
  domain/plan_form_store.dart       the contract for keeping a half-finished plan
  data/secure_plan_form_store.dart  keeps it in the secure storage
  presentation/plans/               the page, its state, its words and its entries
  data/demo_plan*.dart              the person's own sample plans, with the backend's refusals
  presentation/plan/                the page of an activity or event, its menu and its facts
  presentation/plan_people/         requests, going, invited and inviting
  presentation/event_host/          who registered, updates and the cover
  presentation/make_plan/           the questions, the preview and the end
  presentation/questions/           the midnight steps, shared with "I'm free"
```

## Data and logs

Only a half-finished plan is written to the phone, encrypted and left out of backups. A chosen cover leaves a copy in the app's temporary folder, which the system empties. Names, updates, photos and links are never written to a log.

## Tests

`test/features/discovery/plans_page_test.dart` covers the order, the answers, chats, past plans, events, every failure, and the page in the light, in the dark, on a small phone and in very large text. `plan_form_test.dart` covers the limits, saving without doubles and the storage; `make_plan_page_test.dart` every question, refusal and look. `plan_page_test.dart` covers every state and button of a plan's page, `plan_people_test.dart` requests, removing and inviting, and `event_host_test.dart` registrations, updates and the cover. `test/flows` accepts an invitation, opens its chat, makes a plan, answers a request and cancels an event.
