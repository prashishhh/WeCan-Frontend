import 'package:we_can/features/discovery/data/demo_community.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_groups.dart';
import 'package:we_can/features/discovery/domain/community_form.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';

/// The communities of the demo, in the order of the backend's list. They
/// cover every way to stand with one: a member, the owner, invited, a
/// draft, and nothing yet.
List<DemoCommunity> demoCommunitiesOf(DemoDiscoveryRepository discovery) {
  const area = DemoDiscoveryRepository.homeArea;
  const me = DemoGroups.own;
  final now = discovery.clock();
  final isNew = discovery.isNewcomer;
  DateTime ago({int days = 0, int hours = 0, int minutes = 0}) =>
      now.subtract(Duration(days: days, hours: hours, minutes: minutes));
  DemoCommunityMember at(
    CommunityPeopleList list,
    int days, [
    CommunityRole role = CommunityRole.member,
  ]) => (list: list, role: role, since: ago(days: days));
  DemoCommunityMember member(int days, [CommunityRole? role]) =>
      at(CommunityPeopleList.accepted, days, role ?? CommunityRole.member);

  return [
    DemoCommunity(
      'cyclists',
      const CommunityForm(
        name: 'Weekend Cyclists',
        description:
            'Easy rides every Saturday morning. Any bike is fine, and nobody '
            'is left behind.',
        rules:
            'Wear a helmet. Wait at every crossing. Be kind, also about slow '
            'days.',
        category: 'cycling',
        area: area,
      ),
      cover: discovery.photo('bike'),
      others: 41,
      newPosts: isNew ? 0 : 3,
      people: {
        'asha': member(300, CommunityRole.owner),
        'suman': member(280, CommunityRole.admin),
        'nima': member(200, CommunityRole.moderator),
        'kiran': member(150),
        'riya': member(90),
        'bikash': member(60),
        if (!isNew) me: member(3),
      },
      posts: [
        DemoPost(
          id: 'road',
          author: 'asha',
          writtenAt: ago(minutes: 20),
          text: 'The road past the river is open again. Who is in for Sunday?',
          replies: [
            DemoPost(
              id: 'road-1',
              author: 'kiran',
              writtenAt: ago(minutes: 16),
              text: 'Me! Same meeting point as last time?',
            ),
            DemoPost(
              id: 'road-2',
              author: 'asha',
              writtenAt: ago(minutes: 14),
              text: 'Yes, by the old bridge at seven.',
            ),
            DemoPost(
              id: 'road-3',
              author: 'riya',
              writtenAt: ago(minutes: 5),
              text: 'I can bring tea for everybody.',
            ),
          ],
        ),
        DemoPost(
          id: 'pump',
          author: 'suman',
          writtenAt: ago(hours: 3),
          text: 'Somebody left a pump at the last stop. It is at my place.',
        ),
        DemoPost(
          id: 'lights',
          author: 'bikash',
          writtenAt: ago(days: 1, hours: 2),
          text:
              'The mornings are dark now, so please bring a light. I have two '
              'spare ones if you need them.',
        ),
        if (!isNew)
          DemoPost(
            id: 'hello',
            author: me,
            writtenAt: ago(days: 2),
            text: 'Hello everybody! Is my old city bike good enough?',
            replies: [
              DemoPost(
                id: 'hello-1',
                author: 'bikash',
                writtenAt: ago(hours: 2),
                text: 'It is. Mine is older.',
              ),
            ],
          ),
      ],
    ),
    DemoCommunity(
      'bakers',
      const CommunityForm(
        name: 'Home Bakers',
        description: 'Recipes, swaps and the occasional disaster.',
        rules: 'Share what you tried, not only what worked. No selling.',
        category: 'food',
        area: area,
      ),
      others: 62,
      people: {'priya': member(120, CommunityRole.owner), 'nima': member(40)},
      posts: [
        DemoPost(
          id: 'oven',
          author: 'priya',
          writtenAt: ago(hours: 5),
          text: 'My bread is always flat. What am I doing wrong?',
          replies: [
            DemoPost(
              id: 'oven-1',
              author: 'nima',
              writtenAt: ago(hours: 4),
              text: 'Give it more time. Twice as long as you think.',
            ),
          ],
        ),
      ],
    ),
    if (!isNew) ...[
      DemoCommunity(
        'readers',
        const CommunityForm(
          name: 'Sunday Readers',
          description: 'One book a month, and a long table to talk about it.',
          rules: 'No spoilers before Sunday. Every opinion is welcome.',
          category: 'studying',
          area: area,
          joining: JoiningRule.approval,
        ),
        cover: discovery.photo('cafe'),
        others: 7,
        newPosts: 1,
        people: {
          me: member(40, CommunityRole.owner),
          'riya': member(38, CommunityRole.admin),
          'suman': member(30),
          'kiran': member(12),
          'nima': at(CommunityPeopleList.pending, 2),
          'priya': at(CommunityPeopleList.pending, 1),
          'bikash': at(CommunityPeopleList.pending, 0),
          'asha': at(CommunityPeopleList.invited, 1),
          'rohan': at(CommunityPeopleList.banned, 9),
        },
        posts: [
          DemoPost(
            id: 'bus',
            author: 'kiran',
            writtenAt: ago(hours: 1),
            text: 'I finished it on the bus. No spoilers until Sunday!',
          ),
          DemoPost(
            id: 'next-book',
            author: me,
            writtenAt: ago(days: 4),
            text: 'What should we read next month?',
            replies: [
              DemoPost(
                id: 'next-book-1',
                author: 'riya',
                writtenAt: ago(days: 3),
                text: 'Something short, please.',
              ),
            ],
          ),
        ],
      ),
      DemoCommunity(
        'morning-swim',
        const CommunityForm(
          name: 'Morning Swim',
          description: 'A few lengths before work, at your own speed.',
          rules: 'Never swim alone.',
          category: 'sports',
          area: area,
        ),
        status: CommunityStatus.draft,
        people: {me: member(0, CommunityRole.owner)},
      ),
      DemoCommunity(
        'hiking-women',
        const CommunityForm(
          name: 'Women Who Hike',
          description: 'Day hikes for women, with a guide we know.',
          rules: 'Tell the guide if you turn back.',
          category: 'hiking-and-trekking',
          area: area,
          visibility: CommunityVisibility.inviteOnly,
          joining: JoiningRule.approval,
        ),
        others: 30,
        people: {
          'asha': member(210, CommunityRole.owner),
          me: at(CommunityPeopleList.invited, 1),
        },
      ),
    ],
    DemoCommunity(
      'trail-walkers',
      const CommunityForm(
        name: 'Trail Walkers',
        description: 'A day walk on the first Saturday of every month.',
        rules: 'Take your litter home.',
        category: 'hiking-and-trekking',
        area: area,
        joining: JoiningRule.approval,
      ),
      cover: discovery.photo('flags'),
      others: 85,
      people: {'kiran': member(400, CommunityRole.owner)},
      posts: [
        DemoPost(
          id: 'boots',
          author: 'kiran',
          writtenAt: ago(days: 1),
          text: 'Rain is likely on Saturday. Boots, not trainers.',
        ),
      ],
    ),
    DemoCommunity(
      'board-gamers',
      const CommunityForm(
        name: 'Tuesday Board Games',
        description: 'Old favourites and new games, every Tuesday.',
        rules: 'The winner puts the game away.',
        category: 'board-games',
        area: area,
      ),
      others: 30,
      people: {'bikash': member(80, CommunityRole.owner)},
    ),
    DemoCommunity(
      'film-circle',
      const CommunityForm(
        name: 'Film Circle',
        description: 'One film a month, and a long talk after it.',
        rules: 'Phones away while the film runs.',
        category: 'movies',
        scope: CommunityScope.global,
        visibility: CommunityVisibility.private,
        joining: JoiningRule.approval,
      ),
      others: 46,
      people: {'priya': member(500, CommunityRole.owner)},
    ),
  ];
}

/// The plans that belong to a sample community.
const demoCommunityPlans = {
  'cyclists': {'ride', 'hike'},
  'readers': {'book-swap'},
};

/// Names of [DemoCommunity.others], who have no picture.
const demoOtherNames = [
  'Aarav', 'Anita', 'Bimal', 'Deepa', 'Gita', 'Hari', 'Isha', 'Janak', //
  'Kabita', 'Laxmi', 'Manish', 'Nabin', 'Ojaswi', 'Prakash', 'Rita',
  'Sabin', 'Sarita', 'Tara', 'Ujjwal', 'Yamuna',
];
