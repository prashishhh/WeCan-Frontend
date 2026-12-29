import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/opportunity/opportunity_page.dart';

import 'opportunity_world.dart';
import 'page_harness.dart';

void main() {
  late OpportunityWorld world;

  setUpAll(loadFonts);
  setUp(() => world = OpportunityWorld());

  Future<void> show(WidgetTester tester, String id, {Look? look}) => world.show(
    tester,
    OpportunityPage(
      id: id,
      onOpen: world.opened.add,
      onSeeOthers: () => world.asked.add('others'),
      onClose: () => world.asked.add('close'),
      onSessionEnded: () => world.asked.add('session'),
    ),
    look: look,
  );

  Future<void> apply(WidgetTester tester, String words) async {
    await tester.choose('Apply');
    await tester.write(words);
    await tester.choose('Send');
  }

  void refuse(String call, String code, {Duration? retryAfter}) =>
      world.opportunities.failures[call] = AppException(
        code == 'rate_limited' ? AppFailure.rateLimited : AppFailure.validation,
        code: code,
        retryAfter: retryAfter,
      );

  group('looks right', () {
    for (final look in looks) {
      testWidgets(look.name, (tester) async {
        final semantics = tester.ensureSemantics();
        for (final id in [
          'guitar',
          'river-clean-up',
          'study-group',
          'mural',
          'film',
          'newari',
          'photo-walks',
          'repair-cafe',
          'badminton-beginners',
          'gone',
        ]) {
          await show(tester, id, look: look);
          expect(tester.takeException(), isNull, reason: id);
          await tester.expectEasyToTap();
        }
        semantics.dispose();
      });
    }
  });

  group('Applying', () {
    testWidgets('sends the words, and can be taken back', (tester) async {
      await show(tester, 'guitar');
      await apply(tester, '  I know three chords ');
      expect(world.opportunities.changes, [
        'apply guitar: I know three chords',
      ]);
      expect(find.text('You applied'), findsOneWidget);
      await tester.choose('Take back');
      await tester.choose('Take it back');
      expect(world.opportunities.changes.last, 'withdraw guitar');
      expect(find.text('Apply'), findsOneWidget);
    });

    testWidgets('needs words', (tester) async {
      await show(tester, 'guitar');
      await tester.choose('Apply');
      await tester.choose('Send');
      expect(world.opportunities.changes, isEmpty);
    });

    testWidgets('keeps the words when they are refused', (tester) async {
      await show(tester, 'guitar');
      refuse('apply', 'text_not_allowed');
      await apply(tester, 'Hello');
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('Please choose other words.'), findsOneWidget);
    });

    testWidgets('leads to the profile when it is not finished', (tester) async {
      await show(tester, 'guitar');
      refuse('apply', 'profile_incomplete');
      await apply(tester, 'Hello');
      await tester.choose('Finish my profile');
      expect(world.opened.single, isA<FinishProfileDestination>());
      await tester.choose('Apply');
      expect(find.text('Hello'), findsOneWidget);
    });

    testWidgets('says when it just closed', (tester) async {
      await show(tester, 'guitar');
      refuse('apply', 'listing_closed');
      await apply(tester, 'Hello');
      expect(find.text('This just closed'), findsOneWidget);
      await tester.choose('See other opportunities');
      expect(world.asked, ['others']);
    });

    testWidgets('says when it is enough for a day', (tester) async {
      await show(tester, 'guitar');
      refuse('apply', 'rate_limited', retryAfter: const Duration(hours: 23));
      await apply(tester, 'Hello');
      expect(find.textContaining('tomorrow, 9:00'), findsOneWidget);
      await tester.choose('Save this one for later');
      expect(find.bySemanticsLabel('Saved. Remove'), findsOneWidget);
    });
  });

  testWidgets('an accepted one opens the chat', (tester) async {
    await show(tester, 'mural');
    await tester.choose('Open chat');
    expect(world.opened.single, isA<ChatDestination>());
  });

  testWidgets('it can be reported from the menu', (tester) async {
    await show(tester, 'guitar');
    await tester.choose('More about this');
    await tester.choose('Report');
    expect(find.text('Harassment'), findsOneWidget);
  });

  testWidgets('the name leads to the profile', (tester) async {
    await show(tester, 'guitar');
    await tester.choose('Priya');
    expect(
      (world.opened.single as RefDestination).ref,
      const ItemRef(ItemType.person, 'priya'),
    );
  });

  testWidgets('one that is gone leads to the others', (tester) async {
    await show(tester, 'gone');
    expect(find.text('Not available'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    await tester.choose('See other opportunities');
    expect(world.asked, ['others']);
  });

  group('Their own', () {
    testWidgets('leads to who applied', (tester) async {
      await show(tester, 'film');
      await tester.choose('See who applied');
      expect(
        (world.opened.single as OpportunityPartDestination).part,
        OpportunityPart.applicants,
      );
    });

    testWidgets('draft goes to the team', (tester) async {
      await show(tester, 'newari');
      await tester.choose('Send to our team');
      expect(world.opportunities.changes, ['publish newari']);
      expect(find.text('Our team is checking it'), findsOneWidget);
    });

    testWidgets('draft can be thrown away', (tester) async {
      await show(tester, 'newari');
      await tester.choose('More about this');
      await tester.choose('Delete draft');
      await tester.choose('Delete draft');
      expect(world.opportunities.changes, ['close newari']);
      expect(world.asked, ['close']);
    });

    testWidgets('closes for good after a question', (tester) async {
      await show(tester, 'film');
      await tester.choose('More about this');
      await tester.choose('Close it');
      expect(find.text('Close it now?'), findsOneWidget);
      await tester.choose('Close it');
      expect(world.opportunities.changes, ['close film']);
      expect(find.text('Closed'), findsWidgets);
    });

    testWidgets('stays open longer', (tester) async {
      await show(tester, 'film');
      await tester.choose('More about this');
      await tester.choose('Keep it open longer');
      await tester.choose('Choose this day');
      expect(world.opportunities.changes, ['update film']);
      expect(find.textContaining('It stays open until'), findsOneWidget);
    });
  });
}
