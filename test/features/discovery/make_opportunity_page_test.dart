import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/edit_opportunity_page.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/make_opportunity_page.dart';

import 'opportunity_world.dart';
import 'page_harness.dart';

void main() {
  late OpportunityWorld world;

  setUpAll(loadFonts);
  setUp(() => world = OpportunityWorld());

  Future<void> make(WidgetTester tester, {Look? look}) => world.show(
    tester,
    MakeOpportunityPage(
      onClose: () => world.asked.add('close'),
      onSee: (id) => world.asked.add('see $id'),
      onSeeYours: () => world.asked.add('yours'),
      onFinishProfile: () => world.asked.add('profile'),
      onSessionEnded: () => world.asked.add('session'),
    ),
    look: look,
  );

  Future<void> edit(WidgetTester tester, String id, {Look? look}) => world.show(
    tester,
    EditOpportunityPage(
      id: id,
      onClose: () => world.asked.add('close'),
      onFinishProfile: () => world.asked.add('profile'),
      onSessionEnded: () => world.asked.add('session'),
    ),
    look: look,
  );

  /// Answers everything, and stops at what others will see.
  Future<void> fill(
    WidgetTester tester, {
    String words = 'One evening a week.',
    Future<void> Function()? onEachPage,
  }) async {
    Future<void> next(String label) async {
      await onEachPage?.call();
      await tester.choose(label);
    }

    await tester.choose('Study');
    await next('Next');
    await tester.write('Learn chess together');
    await tester.write(words, field: 1);
    await next('Next');
    await tester.choose('Add a skill');
    await tester.write('mus');
    await tester.choose('Music');
    await next('Done, 1 chosen');
    await next('Next');
    await onEachPage?.call();
    await tester.choose('Weekend Cyclists');
    await tester.choose('See how it looks');
    await onEachPage?.call();
  }

  void refuse(String call, String code, {String? field, Duration? after}) =>
      world.opportunities.failures[call] = AppException(
        after == null ? AppFailure.validation : AppFailure.rateLimited,
        code: code,
        field: field,
        retryAfter: after,
      );

  for (final look in looks) {
    testWidgets('every step looks right ${look.name}', (tester) async {
      final semantics = tester.ensureSemantics();
      Future<void> check() async {
        expect(tester.takeException(), isNull);
        await tester.expectEasyToTap();
      }

      await make(tester, look: look);
      await fill(tester, onEachPage: check);
      await tester.choose('Send to our team');
      await check();
      for (final id in ['film', 'repair-cafe']) {
        await edit(tester, id, look: look);
        await check();
      }
      semantics.dispose();
    });
  }

  testWidgets('it goes to the team as it was written', (tester) async {
    await make(tester);
    await fill(tester);
    expect(find.text('What others see'), findsOneWidget);
    expect(find.text('Weekend Cyclists'), findsOneWidget);
    await tester.choose('Send to our team');
    expect(find.text('Our team is checking it'), findsOneWidget);
    expect(world.store.kept, isNull);
    final own = (await tester.runAsync(world.opportunities.own))!;
    expect(own.items.first.title, 'Learn chess together');
    expect(own.items.first.status, OpportunityStatus.waitingForCheck);
    await tester.choose('See your opportunity');
    expect(world.asked.single, startsWith('see '));
  });

  testWidgets('it can stay a draft', (tester) async {
    await make(tester);
    await fill(tester);
    await tester.choose('Save as draft');
    expect(find.text('Saved for later'), findsOneWidget);
    expect(world.opportunities.changes, ['create Learn chess together']);
    await tester.choose('Done');
    expect(world.asked, ['close']);
  });

  testWidgets('what was refused can be changed right there', (tester) async {
    await make(tester);
    await fill(tester, words: 'Call me on 9812345678');
    await tester.choose('Send to our team');
    expect(find.text('Opportunity, 2 of 4'), findsOneWidget);
    expect(
      find.text('Leave out phone numbers, emails and links'),
      findsOneWidget,
    );
    await tester.write('Come by.', field: 1);
    expect(
      find.text('Leave out phone numbers, emails and links'),
      findsNothing,
    );
  });

  testWidgets('nothing is made twice when sending it on fails', (tester) async {
    await make(tester);
    await fill(tester);
    world.opportunities.failures['publish'] = const AppException(
      AppFailure.networkUnavailable,
    );
    await tester.choose('Send to our team');
    expect(find.text('That did not go through'), findsOneWidget);
    world.opportunities.failures.clear();
    await tester.choose('Try again');
    expect(find.text('Our team is checking it'), findsOneWidget);
    expect(
      world.opportunities.changes.where((one) => one.startsWith('create')),
      hasLength(1),
    );
  });

  testWidgets('a fourth one in a day has to wait', (tester) async {
    await make(tester);
    await fill(tester);
    refuse('create', 'rate_limited', after: const Duration(hours: 23));
    await tester.choose('Send to our team');
    expect(find.text('Three is enough for today'), findsOneWidget);
    expect(find.textContaining('tomorrow, 9:00'), findsOneWidget);
    expect(world.store.kept?.title, 'Learn chess together');
    await tester.choose('See yours');
    expect(world.asked, ['yours']);
  });

  testWidgets('an unfinished profile comes first', (tester) async {
    await make(tester);
    await fill(tester);
    refuse('publish', 'profile_incomplete');
    await tester.choose('Send to our team');
    await tester.choose('Finish my profile');
    expect(world.asked, ['profile']);
  });

  testWidgets('leaving keeps the words for the next time', (tester) async {
    await make(tester);
    await tester.choose('Study');
    await tester.choose('Next');
    await tester.write('Learn chess together');
    await tester.choose('Back');
    await tester.choose('Close');
    await tester.choose('Keep it and leave');
    expect(world.asked, ['close']);
    expect(world.store.kept?.title, 'Learn chess together');
    await make(tester);
    await tester.pumpAndSettle();
    expect(find.text('Opportunity, 1 of 4'), findsOneWidget);
  });

  testWidgets('leaving can throw the words away', (tester) async {
    await make(tester);
    await tester.choose('Study');
    await tester.choose('Close');
    await tester.choose('Throw it away');
    expect(world.asked, ['close']);
    expect(world.store.kept, isNull);
  });

  group('Editing', () {
    testWidgets('new words are checked first', (tester) async {
      await edit(tester, 'film');
      await tester.write('A film about our river');
      await tester.choose('Save');
      expect(find.text('Our team is checking your change'), findsOneWidget);
    });

    testWidgets('a draft is simply saved', (tester) async {
      await edit(tester, 'newari');
      await tester.choose('Kind');
      await tester.choose('Networking');
      await tester.choose('Done');
      await tester.choose('Save');
      expect(world.opportunities.changes, ['update newari']);
      expect(world.asked, ['close']);
    });

    testWidgets('one that was sent back goes to the team again', (
      tester,
    ) async {
      await edit(tester, 'repair-cafe');
      await tester.write('Two hours a month.', field: 1);
      await tester.choose('Send again');
      expect(world.opportunities.changes, [
        'update repair-cafe',
        'publish repair-cafe',
      ]);
      expect(find.text('Our team is checking it'), findsOneWidget);
    });

    testWidgets('leaving with changes asks', (tester) async {
      await edit(tester, 'film');
      await tester.write('A film about our river');
      await tester.choose('Close');
      expect(find.text('Leave without saving?'), findsOneWidget);
      await tester.choose('Leave');
      expect(world.asked, ['close']);
      expect(world.opportunities.changes, isEmpty);
    });
  });
}
