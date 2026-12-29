import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/opportunity_form_codec.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/opportunity_filter.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/opportunity_publisher.dart';

import 'opportunity_world.dart';
import 'page_harness.dart';

void main() {
  const study = Choice(code: 'study', name: 'Study');
  const online = OpportunityForm(
    title: 'Learn chess together',
    description: 'One evening a week.',
    category: study,
    arrangement: WorkArrangement.remote,
  );

  group('A form', () {
    test('needs a kind, words and, unless it is online, a place', () {
      expect(online.isComplete, isTrue);
      expect(online.copyWith(title: '  ').isComplete, isFalse);
      expect(
        online.copyWith(arrangement: WorkArrangement.both).isComplete,
        isFalse,
      );
      expect(const OpportunityForm().isEmpty, isTrue);
    });

    test('is open until its last day, and always without one', () {
      expect(online.isOpenAt(harnessNow), isTrue);
      final past = online.copyWith(
        deadline: (value: harnessNow.subtract(const Duration(days: 1))),
      );
      expect(past.isOpenAt(harnessNow), isFalse);
      expect(past.copyWith(deadline: (value: null)).deadline, isNull);
    });

    test('comes back from the phone as it was', () {
      final form = online
          .copyWith(
            skills: const [Choice(code: 'music', name: 'Music')],
            deadline: (value: harnessNow),
            community: (value: (id: 'cyclists', name: 'Weekend Cyclists')),
          )
          .saved('draft-1');
      final back = OpportunityFormCodec.decode(
        OpportunityFormCodec.encode(form),
      );
      expect(
        OpportunityFormCodec.encode(back),
        OpportunityFormCodec.encode(form),
      );
      expect(back.savedId, 'draft-1');
      expect(back.deadline, harnessNow);
    });
  });

  group('A filter', () {
    test('counts what is chosen and equals the same choice', () {
      final filter = OpportunityFilter.none
          .toggleCategory('study')
          .toggleSkill('music')
          .withArrangement(WorkArrangement.remote);
      expect(filter.count, 3);
      expect(
        filter
            .toggleCategory('study')
            .toggleSkill('music')
            .withArrangement(null),
        OpportunityFilter.none,
      );
    });

    test('takes no more than the backend does', () {
      var filter = OpportunityFilter.none;
      for (var i = 0; i < OpportunityFilter.most + 3; i++) {
        filter = filter.toggleSkill('skill-$i');
      }
      expect(filter.skills, hasLength(OpportunityFilter.most));
    });
  });

  group('Saving', () {
    late OpportunityWorld world;
    late FakeOpportunities backend;
    setUp(() {
      world = OpportunityWorld();
      backend = world.opportunities;
    });

    test('makes one draft, and changes that one afterwards', () async {
      final saved = await saveOpportunity(backend, online, onSending: (_) {});
      expect(saved.savedId, isNotNull);
      expect(saved.isChanged, isFalse);
      await saveOpportunity(backend, saved, onSending: (_) {});
      expect(backend.changes, hasLength(1));
      await saveOpportunity(
        backend,
        saved.copyWith(title: 'Learn chess'),
        onSending: (_) {},
      );
      expect(backend.changes.last, 'update ${saved.savedId}');
    });

    test('finds the draft again when its answer got lost', () async {
      var kept = online;
      final id = await backend.create(online);
      backend.failures['create'] = const AppException(AppFailure.timeout);
      await expectLater(
        saveOpportunity(backend, kept, onSending: (form) => kept = form),
        throwsA(isA<AppException>()),
      );
      expect(kept.wasSent, isTrue);
      backend.changes.clear();
      final saved = await saveOpportunity(backend, kept, onSending: (_) {});
      expect(saved.savedId, id);
      expect(backend.changes, ['update $id']);
    });
  });

  group('The sample backend', () {
    late FakeOpportunities backend;
    setUp(() => backend = OpportunityWorld().opportunities);

    Matcher refuses(String code, [String? field]) => throwsA(
      isA<AppException>()
          .having((error) => error.code, 'code', code)
          .having((error) => error.field, 'field', field),
    );

    test('takes three in a day', () async {
      for (var i = 0; i < OpportunityLimits.aDay; i++) {
        await backend.create(online);
      }
      await expectLater(backend.create(online), refuses('rate_limited'));
    });

    test('refuses contact details in the words', () async {
      await expectLater(
        backend.create(online.copyWith(description: 'Call 9812345678')),
        refuses('contact_details_not_allowed', 'description'),
      );
    });

    test('lets somebody apply three times when they take it back', () async {
      for (var i = 0; i < 3; i++) {
        await backend.apply('guitar', introduction: 'Hello');
        await backend.withdraw('guitar', applicationId: 'guitar');
      }
      await expectLater(
        backend.apply('guitar', introduction: 'Hello'),
        refuses('already_applied'),
      );
    });

    test('checks new words, but not a new last day', () async {
      final form = await backend.answers('film');
      final later = harnessNow.add(const Duration(days: 90));
      expect(
        await backend.update('film', form.copyWith(deadline: (value: later))),
        isFalse,
      );
      expect(
        await backend.update('film', form.copyWith(title: 'A river film')),
        isTrue,
      );
      final waiting = await backend.answers('photo-walks');
      await expectLater(
        backend.update('photo-walks', waiting),
        refuses('waiting_for_check'),
      );
    });

    test('answers each person once', () async {
      await backend.accept('film', 'film-nima');
      await expectLater(
        backend.decline('film', 'film-nima'),
        refuses('application_closed'),
      );
      final inside = await backend.applicants(
        'film',
        ApplicationStatus.accepted,
      );
      expect(inside.items.single.conversationId, isNotNull);
    });
  });
}
