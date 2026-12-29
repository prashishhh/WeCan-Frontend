import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/opportunity/applicants/applicants_page.dart';

import 'opportunity_world.dart';
import 'page_harness.dart';

void main() {
  late OpportunityWorld world;

  setUpAll(loadFonts);
  setUp(() => world = OpportunityWorld());

  Future<void> show(WidgetTester tester, String id, {Look? look}) => world.show(
    tester,
    ApplicantsPage(
      opportunityId: id,
      onOpen: world.opened.add,
      onBack: () => world.asked.add('back'),
      onSessionEnded: () => world.asked.add('session'),
    ),
    look: look,
  );

  Future<void> openNima(WidgetTester tester) async {
    final words = find.textContaining('very shy goat').first;
    await tester.ensureVisible(words);
    await tester.pumpAndSettle();
    await tester.tap(words);
    await tester.pumpAndSettle();
  }

  for (final look in looks) {
    testWidgets('looks right ${look.name}', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final id in ['film', 'badminton-beginners']) {
        await show(tester, id, look: look);
        for (final tab in ['Accepted', 'Declined', 'Waiting']) {
          await tester.choose(tab);
          expect(tester.takeException(), isNull, reason: '$id $tab');
          await tester.expectEasyToTap();
        }
      }
      await show(tester, 'film', look: look);
      await openNima(tester);
      expect(tester.takeException(), isNull);
      await tester.expectEasyToTap();
      semantics.dispose();
    });
  }

  testWidgets('accepting opens a chat', (tester) async {
    await show(tester, 'film');
    expect(find.text('3 people wrote'), findsOneWidget);
    await openNima(tester);
    await tester.choose('Accept');
    expect(world.opportunities.changes, ['accept film-nima']);
    await tester.choose('Accepted');
    expect(find.text('1 person is in'), findsOneWidget);
    await tester.choose('Open chat');
    expect(world.opened.whereType<ChatDestination>(), isNotEmpty);
  });

  testWidgets('declining asks first', (tester) async {
    await show(tester, 'film');
    await openNima(tester);
    await tester.choose('Decline');
    expect(world.opportunities.changes, isEmpty);
    expect(find.text('Decline Nima?'), findsOneWidget);
    await tester.choose('Decline');
    expect(world.opportunities.changes, ['decline film-nima']);
    expect(find.text('2 people wrote'), findsOneWidget);
  });

  testWidgets('somebody who took it back is gone', (tester) async {
    await show(tester, 'film');
    world.opportunities.failures['accept'] = const AppException(
      AppFailure.validation,
      code: 'application_closed',
    );
    await openNima(tester);
    await tester.choose('Accept');
    expect(find.text('This one is gone'), findsOneWidget);
  });
}
