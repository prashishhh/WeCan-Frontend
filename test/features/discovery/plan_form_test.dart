import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/plan_form_codec.dart';
import 'package:we_can/features/discovery/data/secure_plan_form_store.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_maker.dart';

import 'fake_plan_maker.dart';

void main() {
  final now = DateTime.utc(2026, 12, 27, 4);
  final start = now.add(const Duration(days: 1));

  PlanForm form({PlanType type = PlanType.activity}) => PlanForm(
    type: type,
    clientId: 'client',
    title: 'Board games',
    description: 'Bring one',
    category: 'board-games',
    area: const Area(code: 'bharatpur', name: 'Bharatpur', district: 'Chitwan'),
    startsAt: start,
    endsAt: start.add(const Duration(hours: 2)),
    capacity: 6,
  );

  group('the time of a plan', () {
    PlanTimeProblem? problem(
      PlanType type, {
      Duration starts = const Duration(days: 1),
      Duration lasts = const Duration(hours: 2),
      Duration? closes,
    }) => form(type: type)
        .copyWith(
          startsAt: now.add(starts),
          endsAt: now.add(starts + lasts),
          registrationEndsAt: (value: closes == null ? null : now.add(closes)),
        )
        .timeProblem(now);

    test('is fine within the limits of its kind', () {
      expect(problem(PlanType.activity), isNull);
      expect(
        problem(PlanType.activity, starts: const Duration(days: 90)),
        isNull,
      );
      expect(
        problem(PlanType.activity, starts: const Duration(days: 91)),
        PlanTimeProblem.tooFar,
      );
      expect(
        problem(PlanType.event, starts: const Duration(days: 180)),
        isNull,
      );
      expect(
        problem(PlanType.activity, lasts: const Duration(days: 7)),
        isNull,
      );
      expect(
        problem(PlanType.activity, lasts: const Duration(days: 8)),
        PlanTimeProblem.tooLong,
      );
      expect(problem(PlanType.event, lasts: const Duration(days: 14)), isNull);
    });

    test('has to come, and to end after it starts', () {
      expect(
        problem(PlanType.activity, starts: Duration.zero),
        PlanTimeProblem.past,
      );
      expect(
        problem(PlanType.activity, lasts: Duration.zero),
        PlanTimeProblem.endsTooEarly,
      );
    });

    test('closes registration before the start', () {
      PlanTimeProblem? closing(Duration closes) =>
          problem(PlanType.event, closes: closes);
      expect(closing(const Duration(hours: 20)), isNull);
      expect(closing(const Duration(days: 1)), isNull);
      expect(
        closing(const Duration(days: 2)),
        PlanTimeProblem.registrationEnds,
      );
      expect(closing(Duration.zero), PlanTimeProblem.registrationEnds);
    });
  });

  test('an event needs a place or a link, an activity can wait', () {
    expect(form().hasWhere, isTrue);
    final event = form(type: PlanType.event);
    expect(event.hasWhere, isFalse);
    expect(event.copyWith(placeText: 'City Park').hasWhere, isTrue);
    expect(event.copyWith(onlineLink: 'https://we.example/a').hasWhere, isTrue);
  });

  test('only a plain https address is a link', () {
    bool isFine(String link) => form().copyWith(onlineLink: link).isLinkFine;
    expect(isFine(''), isTrue);
    expect(isFine(' https://meet.example/abc '), isTrue);
    for (final link in [
      'http://meet.example',
      'meet.example',
      'https://',
      'https://localhost/a',
      'https://me:secret@meet.example',
      'https://meet.example/a b',
      'javascript:alert(1)',
    ]) {
      expect(isFine(link), isFalse, reason: link);
    }
  });

  test('a plan for members names their community', () {
    final members = form().copyWith(visibility: PlanVisibility.community);
    expect(members.hasWho, isFalse);
    expect(
      members.copyWith(community: (value: (id: 'c', name: 'Riders'))).hasWho,
      isTrue,
    );
    expect(form().copyWith(capacity: 1).hasWho, isFalse);
    expect(form().copyWith(capacity: 51).hasWho, isFalse);
  });

  group('saving a plan', () {
    late FakePlanMaker maker;
    late List<PlanForm> kept;

    setUp(() {
      maker = FakePlanMaker();
      kept = [];
    });

    Future<PlanForm> save(PlanForm form) =>
        savePlan(maker, form, onSending: kept.add);

    test('makes one draft and then changes it', () async {
      final saved = await save(form());
      expect(saved.savedId, 'plan');
      await save(saved);
      expect(maker.calls, ['create client Board games']);
      await save(saved.copyWith(title: 'Chess'));
      expect(maker.calls.last, 'update plan Chess');
    });

    test('goes on from a draft whose answer got lost', () async {
      maker.createFailure = const AppException(AppFailure.timeout);
      await expectLater(save(form()), throwsA(isA<AppException>()));
      // The kept answers know that a draft may exist.
      final again = kept.single.copyWith(title: 'Chess');
      maker.createFailure = null;
      final saved = await save(again);
      expect(maker.calls, [
        'create client Board games',
        'create client Chess',
        'update plan Chess',
      ]);
      expect(saved.isChanged, isFalse);
    });
  });

  group('on the phone', () {
    final full = form(type: PlanType.event).copyWith(
      placeText: 'Riverside Café',
      place: (value: (id: 'riverside', name: 'Riverside Café')),
      isPlacePublic: true,
      onlineLink: 'https://meet.example',
      joining: JoiningRule.approval,
      visibility: PlanVisibility.community,
      community: (value: (id: 'c', name: 'Riders')),
      costNote: 'Tea',
      registrationEndsAt: (value: start),
    );

    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test('a plan is read as it was written', () async {
      final store = SecurePlanFormStore();
      expect(await store.read(), isNull);
      for (final one in [form(), full, full.saved('plan')]) {
        await store.save(one);
        final read = await store.read();
        expect(PlanFormCodec.encode(read!), PlanFormCodec.encode(one));
      }
      await store.clear();
      expect(await store.read(), isNull);
    });

    test('what cannot be read counts as nothing', () async {
      for (final text in ['', '{}', '[]', '{"type":"party"}']) {
        FlutterSecureStorage.setMockInitialValues({
          SecurePlanFormStore.key: text,
        });
        expect(await SecurePlanFormStore().read(), isNull, reason: text);
      }
    });

    test('a storage that fails is no obstacle', () async {
      final store = SecurePlanFormStore(const _BrokenStorage());
      expect(await store.read(), isNull);
      await store.save(form());
      await store.clear();
    });
  });
}

final class _BrokenStorage extends FlutterSecureStorage {
  const _BrokenStorage();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw PlatformException(code: 'broken');
}
