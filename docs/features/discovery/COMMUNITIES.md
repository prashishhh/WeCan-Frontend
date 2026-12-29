# Discovery — communities

Finding a community, joining it, writing to everybody in it, making plans with it, and looking after one. The backend contract is [COMMUNITIES](https://github.com/prashishhh/WeCan-Backend/blob/main/docs/features/discovery/COMMUNITIES.md).

**Status:** complete with sample data. Connecting it means one class in `data/` for each of `CommunityPosts`, `CommunityPeople` and `CommunityMaker`, `reportPost` and `reportReply` in the one for `SafetyRepository`, `plansOf` in the one for `ListRepository`, and their lines in `lib/app/bootstrap.dart`.

## The pages

| Page | Address | What it does | Backend |
| --- | --- | --- | --- |
| Communities | the Communities tab | What waits for the person, their own, then the others around a city | `GET /discovery/mine?type=community`, `GET /communities` |
| One community | `/items/community/<id>` | Cover, members, the next plan and the posts. Joining, leaving, closing | `GET /communities/{id}`, `/join`, `/leave`, `/close` |
| About | `/communities/<id>/about` | The description, the rules and who looks after it | the same answer |
| Write | `/communities/<id>/write` | A post to everybody in it | `POST /communities/{id}/posts` |
| A post | `/posts/<id>` | The post as the headline, its replies and a new one | the posts and replies routes |
| People | `/communities/<id>/people`, `/requests` | Members and their roles; for the owner and admins also who asked, who is invited and who is banned | `GET /communities/{id}/members`, accept, decline, remove, role, transfer |
| Invite | `/communities/<id>/invite` | People the person is connected with | `POST /communities/{id}/invitations` |
| Plans | `/communities/<id>/plans` | Its coming activities and events | `GET /activities`, `GET /events`, with `community` |
| Make one | `/communities/new`, `/communities/<id>/draft` | Four questions, a look at it, then Send | `POST /communities`, `PUT`, `/publish` |
| Edit | `/communities/<id>/edit` | The answers, each saved by itself on `/edit/<answer>` | `PUT /communities/{id}` |
| Cover photo | `/communities/<id>/cover` | Chooses, changes and removes it | `PUT` and `DELETE /communities/{id}/cover` |

## Rules

- **The rules come before joining.** Somebody reads them on a sheet, and what members will see of them, before "Join" or "Ask to join" is sent.
- **Who reads what** follows the backend. A private community shows its description, and says that only members read the posts. An invited one is not there for anybody else.
- **Posts are text**, up to 2,000 characters, and replies up to 1,000. There are no likes and no scores. A deleted post stays as "This post was deleted" while it has replies.
- **Nothing is written twice.** A post and a reply carry an id from the app, and trying again sends the same one.
- **Making one has no such id.** Nothing is sent before the last page. The backend takes one new community in 24 hours, so when an answer gets lost and the next try is refused for that, the app looks for the draft in the person's own list and goes on from there.
- **When only sending to the team failed**, the next try goes on from the saved draft.
- **The team looks first** at a new community, new words, another kind or place, a new cover, and at opening it to more people. Others see the old version until then, and the pages say so. Joining and a narrower circle change at once.
- **An owner hands over** before they leave. One who is alone closes it. Closing asks first, because it cannot be undone.
- **Saying no** asks first and sends no message. The pages never tell anybody that they were declined, removed or banned.
- **The tab** shows nothing twice: the person's own stand on top and are left out of the city. `cover` and `newPosts` of the own list are optional. Without them a tile shows the first letter.

## Safety and privacy

- Every post, reply, member and community has Report one tap away, and every person Block, except the person's own things.
- Members see each other; others see only the number.
- Phone numbers, emails and links in the name, description and rules are refused. The text stays, and the page says which answer it is about.
- Nothing of a community is stored on the phone or logged: no post, name or member. Text that is being written is lost only after a question.

## When something is refused

| Answer | The app |
| --- | --- |
| 409 `profile_incomplete` | "First, a little about you", and the way to finish the [profile](PROFILE.md) |
| 409 `owner_must_transfer`, `read_only`, `community_closed`, `post_deleted`, 403 `role_required` | Says that something changed, and loads again |
| 409 `already_member`, `already_invited`, `request_already_waiting` | The row shows how it stands |
| 400 `contact_details_not_allowed`, `text_not_allowed` | Says so at the answer, which stays |
| 429 for a new community | "One new community a day", with the time when the backend names it |
| 429 for a post or reply | "You wrote a lot today", and the text stays |
| 404 | "Not available", without a reason |
| No connection, timeout | Says so and offers to try again. What was typed stays |
| 401 | Back to Get started, "session ended" |

## Where things are

```text
lib/features/discovery/
  domain/        CommunityForm, CommunityPost, CommunityMember, CommunityTerms,
                 CommunityPosts, CommunityPeople, CommunityMaker
  data/          DemoCommunity, its samples and DemoCommunityRepository
  presentation/
    communities/        the tab
    community/          one community and About
    community_posts/    writing, a post and its replies
    community_people/   members, requests, roles and invitations
    community_plans/    its activities and events
    make_community/     the four questions, editing and the cover
    cover/              choosing a cover, shared with events
```

## Trying it

Run the demo as the [home page](HOME.md#trying-it) says and open Communities. "Sunday Readers" is the person's own, with three requests. "Weekend Cyclists" has posts to answer. "Women Who Hike" is an invitation, "Morning Swim" a draft. A phone number in the rules is refused. Nobody in the demo finishes the team's check, so a new community keeps waiting.

## Tests

`test/features/discovery/community_rules_test.dart` covers the answers and the backend's rules in the demo. `community_pages_test.dart` covers joining, leaving, posts, people, making and editing with the refusals and lost answers, and shows every page in light, dark, on a small phone and in very large text. `test/flows` finds a community in the tab and asks to join.
