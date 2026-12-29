import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_groups.dart';
import 'package:we_can/features/discovery/data/demo_opportunity.dart';
import 'package:we_can/features/discovery/data/demo_participation.dart';
import 'package:we_can/features/discovery/data/demo_skills.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';

/// The sample opportunities: those of invented people, and the person's own.
final class DemoOpportunities {
  const DemoOpportunities(this._discovery);

  final DemoDiscoveryRepository _discovery;

  DemoParticipation get _state => _discovery.participation;
  DemoGroups get _groups => DemoGroups(_discovery);

  static Choice _category(String code) => DemoDiscoveryRepository
      .opportunityCategories
      .firstWhere((one) => one.code == code);

  /// What others can find now, the newest first.
  List<Opportunity> get published => [
    for (final MapEntry(key: id, value: one) in _state.opportunities.entries)
      if (one.status == OpportunityStatus.published) cardOf(id, one),
    for (final (item, _) in _others)
      if (!_state.blocked.contains(item.publisher.userId)) item,
  ];

  /// Those of the person that others do not find.
  List<Opportunity> get hidden => [
    for (final MapEntry(key: id, value: one) in _state.opportunities.entries)
      if (one.status != OpportunityStatus.published) cardOf(id, one),
  ];

  Opportunity cardOf(String id, DemoOpportunity one) => Opportunity(
    id: id,
    title: one.form.title.trim(),
    category: one.form.category!,
    publisher: _groups.person(DemoGroups.own),
    arrangement: one.form.arrangement,
    area: one.form.area,
    skills: one.form.skills,
    community: one.form.community,
    closesAt: one.closesAt,
  );

  OpportunityDetails detailsOf(Opportunity item) {
    final own = _state.opportunities[item.id];
    if (own != null) {
      return OpportunityDetails(
        item: item,
        description: own.form.description.trim(),
        status: own.status,
        isOwn: true,
        deadline: own.form.deadline,
        refusal: own.refusal,
        hasWaitingChange: own.change != null,
      );
    }
    final sent = _state.applications[item.id];
    return OpportunityDetails(
      item: item,
      description: _others.firstWhere((one) => one.$1.id == item.id).$2,
      status: OpportunityStatus.published,
      isOwn: false,
      application: sent == null
          ? null
          : (
              id: item.id,
              status: sent.status,
              conversationId: sent.status == ApplicationStatus.accepted
                  ? item.publisher.userId
                  : null,
            ),
    );
  }

  /// The person's own [id], or the backend's answer when it is not theirs.
  DemoOpportunity own(String id) =>
      _state.opportunities[id] ??
      (throw const AppException(
        AppFailure.notFound,
        statusCode: 404,
        code: 'not_found',
      ));

  List<(Opportunity, String)> get _others => [
    (
      Opportunity(
        id: 'reading',
        title: 'Saturday reading club',
        category: _category('volunteering'),
        publisher: _groups.person('bikash'),
        area: DemoDiscoveryRepository.homeArea,
        skills: demoSkillsOf(['teaching', 'child-care']),
        closesAt: _discovery.day(14, 18),
      ),
      'Read with children for two hours every Saturday morning. We sit in '
          'the library, and there is always tea.\n\n'
          'You do not need to be a teacher. Patience is enough.',
    ),
    (
      Opportunity(
        id: 'guitar',
        title: 'Guitar for English lessons',
        category: _category('skill-exchange'),
        publisher: _groups.person('priya'),
        arrangement: WorkArrangement.both,
        area: DemoDiscoveryRepository.homeArea,
        skills: demoSkillsOf(['music', 'teaching']),
        closesAt: _discovery.day(19, 18),
      ),
      'I have played for nine years and can start you from the first chord. '
          'In return I would love to practise English for an hour a week.\n\n'
          'Any level is fine. We could meet at the café by the river, or in '
          'the park when it is dry.',
    ),
    (
      Opportunity(
        id: 'river-clean-up',
        title: 'River clean-up crew',
        category: _category('volunteering'),
        publisher: _groups.person('kiran'),
        area: DemoDiscoveryRepository.homeArea,
        community: (id: 'cyclists', name: 'Weekend Cyclists'),
        closesAt: _discovery.day(58, 18),
      ),
      'Gloves and bags are provided. Just bring yourself, once a month.',
    ),
    (
      Opportunity(
        id: 'mural',
        title: 'Paint a mural together',
        category: _category('creative-partnership'),
        publisher: _groups.person('asha'),
        area: DemoDiscoveryRepository.homeArea,
        skills: demoSkillsOf(['drawing-and-painting']),
        closesAt: _discovery.day(25, 18),
      ),
      'A blank wall, a permit and paint. Looking for two more hands.',
    ),
    (
      Opportunity(
        id: 'study-group',
        title: 'Evening study group',
        category: _category('study'),
        // Turned their profile off, so only the name is known.
        publisher: _groups.person('dipa'),
        arrangement: WorkArrangement.remote,
        closesAt: _discovery.day(50, 18),
      ),
      'Four evenings a week, an hour each, cameras optional. We keep each '
          'other going until the exams in March.',
    ),
  ];
}

/// The opportunities the person made before the demo began, one for each way
/// one can stand.
Map<String, DemoOpportunity> demoOwnOpportunities(
  DemoDiscoveryRepository demo,
) {
  final now = demo.clock();
  DateTime ago(int days, [int minutes = 0]) =>
      now.subtract(Duration(days: days, minutes: minutes));
  OpportunityForm form(
    String title,
    String description, {
    required String category,
    WorkArrangement arrangement = WorkArrangement.inPerson,
    List<String> skills = const [],
  }) => OpportunityForm(
    title: title,
    description: description,
    category: DemoOpportunities._category(category),
    arrangement: arrangement,
    area: DemoDiscoveryRepository.homeArea,
    skills: demoSkillsOf(skills),
  );
  return {
    'film': DemoOpportunity(
      form(
        'A film about the river',
        'I want to make a ten-minute film about the people who live by the '
            'river. I have a camera and the idea.\n\n'
            'I am looking for one person who likes to film and one who cares '
            'about sound. We would go out on four Saturdays.',
        category: 'creative-partnership',
        skills: ['video-making', 'sound-recording'],
      ),
      status: OpportunityStatus.published,
      publishedAt: ago(4),
      applicants: {
        'nima': DemoApplicant(
          introduction:
              'I have filmed three weddings and one very shy goat. I know '
              'the fishermen by the bridge, they would talk to us.',
          appliedAt: ago(0, 20),
        ),
        'kiran': DemoApplicant(
          introduction:
              'I record sound for a small radio show. I have two '
              'microphones and free Saturdays.',
          appliedAt: ago(1),
        ),
        'suman': DemoApplicant(
          introduction:
              'I would carry the bags and learn. I have never made a film.',
          appliedAt: ago(2),
        ),
      },
    ),
    'newari': DemoOpportunity(
      form(
        'Learn Newari together',
        'An hour a week, slowly, with songs.',
        category: 'study',
      ),
    ),
    'photo-walks': DemoOpportunity(
      form(
        'Photo walks at sunrise',
        'Two hours before work, with any camera.',
        category: 'networking',
        skills: ['photography'],
      ),
      status: OpportunityStatus.waitingForCheck,
    ),
    'repair-cafe': DemoOpportunity(
      form(
        'Start a repair café',
        'Broken lamps, bikes and radios, and people who like to fix them.',
        category: 'project-collaboration',
        skills: ['repair-work', 'electrical-work'],
      ),
      refusal:
          'Please say how much time it takes, so people know before they '
          'apply.',
    ),
    'badminton-beginners': DemoOpportunity(
      form(
        'Badminton for beginners',
        'I show you the first strokes, you bring the shuttles.',
        category: 'skill-exchange',
        skills: ['sports-coaching'],
      ),
      status: OpportunityStatus.closed,
      publishedAt: ago(40),
      closedAt: ago(6),
      applicants: {
        'riya': DemoApplicant(
          introduction: 'I have a racket and no idea what to do with it.',
          appliedAt: ago(8),
        ),
      },
    ),
  };
}
