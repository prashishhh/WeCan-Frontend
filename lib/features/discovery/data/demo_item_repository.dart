import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_community_repository.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_groups.dart';
import 'package:we_can/features/discovery/data/demo_own_plans.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/community_form.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/item_repository.dart';
import 'package:we_can/features/discovery/domain/now_report_target.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/report_reason.dart';
import 'package:we_can/features/discovery/domain/safety_repository.dart';

/// Sample pages for the cards of [DemoDiscoveryRepository]. Everything
/// invented, and nothing leaves the phone.
///
/// The host of the badminton game answers each person, so every way of
/// joining can be tried.
final class DemoItemRepository implements ItemRepository, SafetyRepository {
  DemoItemRepository(this._discovery)
    : _communities = DemoCommunityRepository(_discovery);

  final DemoDiscoveryRepository _discovery;
  final DemoCommunityRepository _communities;

  static const _gone = AppException(
    AppFailure.notFound,
    statusCode: 404,
    code: 'not_found',
  );

  DemoParticipation get _state => _discovery.participation;

  static const _area = Area(
    code: 'bharatpur',
    name: 'Bharatpur',
    district: 'Chitwan',
  );

  /// Activities whose host answers each person.
  static const _byApproval = {'badminton', 'football'};

  static const _about = {
    'spice': 'A slow hour through the old market, tasting as we go.',
    'badminton': 'Friendly games, any level. Bring your own racket.',
    'water': 'Bring snacks. We stay until the light goes.',
    'mic': 'Songs, poems and jokes. Ten minutes each.',
    'hike': 'Up in the dark, tea at the top, home by noon.',
    'craft': 'Learn to dye and spin silk with people who do it daily.',
    'reading': 'Read with children for two hours every Saturday morning.',
    'guitar': 'I teach guitar and would love to practise English with you.',
    'sketching': 'Bring a pencil. No talent needed.',
    'football': 'One place left. Boots or trainers, both are fine.',
    'book-swap': 'Bring one book, take another home.',
    'ride': 'Twenty flat kilometres along the river, with a tea stop.',
    'mural': 'A blank wall, a permit and paint. Looking for two more hands.',
    'study-group': 'Quiet work together, three evenings a week.',
    'river-clean-up': 'Gloves and bags are provided. Just bring yourself.',
  };

  static const _meetingPlaces = {
    'spice': 'North Gate of the market',
    'badminton': 'Court 2, City Sports Hall',
    'water': 'The steps by the river',
  };

  /// Who organizes the sample events.
  static const organizers = {
    'mic': 'Priya',
    'hike': 'Kiran',
    'craft': 'Asha',
    'book-swap': 'Riya',
    'ride': 'Bikash',
    'poetry': 'Priya',
  };

  Future<void> _wait() => Future<void>.delayed(_discovery.delay);

  Future<void> _change(void Function() change) async {
    await _wait();
    _discovery.needProfile();
    change();
  }

  @override
  Future<ItemPageData> page(ItemRef ref) async {
    await _wait();
    final item = _discovery.find(ref);
    final details = switch (item) {
      Person() || null => throw _gone,
      Activity() => _activity(item, ref),
      Event() => _event(item, ref),
      Community() => _community(item, ref),
      Place() => _place(item),
      Opportunity() => _opportunity(item, ref),
    };
    return ItemPageData(
      details: details,
      isSaved: ref.canBeSaved ? _state.saved.contains(ref) : null,
    );
  }

  ActivityDetails _activity(Activity activity, ItemRef ref) {
    final plan = DemoOwnPlans(_discovery).find(ref);
    final isMember = plan != null && plan.role.isIn;
    final made = _state.made[activity.id]?.form;
    final place = made == null
        ? _meetingPlaces[activity.id]
        : _orNull(made.placeText);
    return ActivityDetails(
      item: activity,
      hostId: made != null ? DemoGroups.own : activity.hostName.toLowerCase(),
      endsAt: DemoOwnPlans(_discovery).endOf(activity.id, activity.startsAt),
      isPlacePublic: made?.isPlacePublic ?? false,
      conversationId: plan?.conversationId,
      waiting: plan?.waiting ?? 0,
      area: made?.area ?? _area,
      description: made?.description ?? _about[activity.id] ?? '',
      joining:
          made?.joining ??
          (_byApproval.contains(activity.id)
              ? JoiningRule.approval
              : JoiningRule.open),
      status: plan?.status ?? PlanStatus.published,
      role: plan?.role,
      hasMeetingPlace: place != null,
      meetingPlace: isMember ? place : null,
      costNote: made != null
          ? _orNull(made.costNote)
          : activity.id == 'badminton'
          ? 'Rs 150 each for the court'
          : null,
    );
  }

  static String? _orNull(String? text) =>
      text == null || text.trim().isEmpty ? null : text.trim();

  /// What the sample events are about.
  static const _eventCategories = {
    'mic': 'music',
    'hike': 'hiking-and-trekking',
    'craft': 'arts-and-culture',
    'book-swap': 'studying',
    'ride': 'cycling',
  };

  EventDetails _event(Event event, ItemRef ref) {
    final plans = DemoOwnPlans(_discovery);
    final plan = plans.find(ref);
    final own = _state.made[event.id];
    final made = own?.form;
    final link = _orNull(made?.onlineLink);
    final category = made?.category ?? _eventCategories[event.id] ?? 'other';
    final (registered, capacity) = plans.seatsOf(event.id);
    return EventDetails(
      item: event,
      category: DemoDiscoveryRepository.interests.firstWhere(
        (one) => one.code == category,
      ),
      area: made?.area ?? _area,
      description: made?.description ?? _about[event.id] ?? '',
      endsAt: plans.endOf(event.id, event.startsAt),
      organizerName: own != null
          ? DemoOwnPlans.ownName
          : organizers[event.id] ?? '',
      status: plan?.status ?? PlanStatus.published,
      capacity: capacity,
      registered: registered,
      role: plan?.role,
      venue: made != null
          ? _orNull(made.placeText)
          : event.id == 'mic'
          ? 'Riverside Café, River Road'
          : 'City Park',
      isOnline: link != null,
      onlineLink: link == null ? null : Uri.parse(link),
      registrationEndsAt: made?.registrationEndsAt ?? event.startsAt,
      newCover: own?.newCover,
      refusal: own?.refusal,
      hasWaitingChange: own?.change != null,
    );
  }

  CommunityDetails _community(Community community, ItemRef ref) {
    final own = _discovery.communities[community.id]!;
    final CommunityForm(:description, :rules, :scope, :visibility) = own.form;
    final me = own.people[DemoGroups.own];
    if (me?.list == CommunityPeopleList.banned) throw _gone;
    final isIn = me?.list == CommunityPeopleList.accepted;
    final canManage = isIn && me!.role.canManage;
    final owner = own.owner;
    final change = own.change;
    return CommunityDetails(
      item: community,
      description: description,
      rules: rules,
      scope: scope,
      visibility: visibility,
      area: own.form.sentArea,
      joining: own.form.joining,
      status: own.status,
      membership: switch (me?.list) {
        CommunityPeopleList.accepted => MembershipStatus.accepted,
        CommunityPeopleList.pending => MembershipStatus.pending,
        CommunityPeopleList.invited => MembershipStatus.invited,
        CommunityPeopleList.banned || null => null,
      },
      role: isIn ? me!.role : null,
      owner: owner == null ? null : DemoGroups(_discovery).person(owner),
      waitingRequests: canManage
          ? own.people.values
                .where((one) => one.list == CommunityPeopleList.pending)
                .length
          : 0,
      closesAt: own.closesAt,
      refusal: own.refusal,
      change: !canManage || change == null
          ? null
          : CommunityChange(
              name: change.name,
              description: change.description,
              rules: change.rules,
              category: change.category ?? 'other',
              scope: change.scope,
              visibility: change.visibility,
              area: change.sentArea,
            ),
      newCover: canManage ? own.newCover : null,
    );
  }

  PlaceDetails _place(Place place) => PlaceDetails(
    item: place,
    // Every sample place leads to the centre of its city.
    latitude: switch (place.area.code) {
      'kathmandu' => 27.7172,
      'pokhara' => 28.2096,
      _ => 27.6833,
    },
    longitude: switch (place.area.code) {
      'kathmandu' => 85.3240,
      'pokhara' => 83.9856,
      _ => 84.4333,
    },
    openingHours: switch (place.id) {
      'riverside' => '08:00-20:00',
      'public-library' => 'Su-Fr 10:00-17:00',
      _ => null,
    },
    facilities: switch (place.id) {
      'riverside' => const [PlaceFacility.wifi, PlaceFacility.outdoorSeating],
      'city-park' => const [PlaceFacility.toilets, PlaceFacility.wheelchair],
      'public-library' => const [PlaceFacility.wifi, PlaceFacility.toilets],
      _ => const [],
    },
    coverCredit: place.cover == null
        ? null
        : (
            text: 'Sample photo, flutter_gallery_assets',
            url: Uri.https('pub.dev', 'packages/flutter_gallery_assets'),
          ),
    creditsOpenStreetMap: true,
  );

  OpportunityDetails _opportunity(Opportunity opportunity, ItemRef ref) =>
      OpportunityDetails(
        item: opportunity,
        description: _about[opportunity.id] ?? '',
        skills: opportunity.id == 'guitar'
            ? const [Choice(code: 'english', name: 'English')]
            : const [],
        workArrangement: WorkArrangement.inPerson,
        area: _area,
        isOpen: true,
        isOwn: false,
        application: _state.asked.contains(ref)
            ? ApplicationStatus.pending
            : null,
        applicationId: _state.asked.contains(ref) ? opportunity.id : null,
      );

  @override
  Future<void> setSaved(ItemRef ref, {required bool saved}) async {
    saved ? _state.saved.add(ref) : _state.saved.remove(ref);
  }

  @override
  Future<void> join(ItemRef ref) => ref.type == ItemType.community
      ? _communities.join(ref.id)
      : _change(() {
          _state.invitations.remove(ref);
          (_byApproval.contains(ref.id) ? _state.asked : _state.joined).add(
            ref,
          );
        });

  @override
  Future<void> leave(ItemRef ref) => ref.type == ItemType.community
      ? _communities.leave(ref.id)
      : _change(() {
          _state.joined.remove(ref);
          _state.asked.remove(ref);
          _state.invitations.remove(ref);
        });

  @override
  Future<void> apply(String opportunityId, {required String introduction}) =>
      _change(
        () => _state.asked.add(ItemRef(ItemType.opportunity, opportunityId)),
      );

  @override
  Future<void> withdrawApplication(
    String opportunityId, {
    required String applicationId,
  }) => _change(
    () => _state.asked.remove(ItemRef(ItemType.opportunity, opportunityId)),
  );

  @override
  Future<void> report(ItemRef ref, ReportReason reason) => _wait();

  @override
  Future<void> reportNow(NowReportTarget target, ReportReason reason) =>
      _wait();

  @override
  Future<void> reportMessage(String messageId, ReportReason reason) => _wait();

  @override
  Future<void> reportPhoto(String photoId, ReportReason reason) => _wait();

  @override
  Future<void> reportPost(String postId, ReportReason reason) => _wait();

  @override
  Future<void> reportReply(String replyId, ReportReason reason) => _wait();

  @override
  Future<void> reportRequest(String requestId, ReportReason reason) => _wait();

  @override
  Future<void> block(String userId) async {
    await _wait();
    _state.block(userId);
  }
}
