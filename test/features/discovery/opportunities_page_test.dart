import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/opportunities/opportunities_page.dart';

import 'opportunity_world.dart';
import 'page_harness.dart';

void main() {
  late OpportunityWorld world;

  setUpAll(loadFonts);
  setUp(() => world = OpportunityWorld());

  Future<void> show(WidgetTester tester, {bool yours = false, Look? look}) =>
      world.show(
        tester,
        OpportunitiesPage(
          startsWithYours: yours,
          onOpen: world.opened.add,
          onBack: () => world.asked.add('back'),
          onSessionEnded: () => world.asked.add('session'),
        ),
        look: look,
      );

  for (final look in looks) {
    testWidgets('looks right ${look.name}', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final isNewcomer in [false, true]) {
        world = OpportunityWorld(isNewcomer: isNewcomer);
        await show(tester, look: look);
        await tester.expectEasyToTap();
        await tester.choose('Yours');
        expect(tester.takeException(), isNull);
        await tester.expectEasyToTap();
      }
      await tester.choose('Filter');
      expect(tester.takeException(), isNull);
      await tester.expectEasyToTap();
      semantics.dispose();
    });
  }

  testWidgets('the filter narrows the list, and can be cleared', (
    tester,
  ) async {
    await show(tester);
    await tester.choose('Filter');
    await tester.choose('Skill exchange');
    await tester.choose('Show them');
    expect(find.text('1 filter'), findsOneWidget);
    expect(find.text('Guitar for English lessons'), findsOneWidget);
    expect(find.text('Saturday reading club'), findsNothing);
    await tester.choose('All');
    expect(find.text('Saturday reading club'), findsOneWidget);
  });

  testWidgets('a filter that fits nothing says so', (tester) async {
    await show(tester);
    await tester.choose('Filter');
    await tester.choose('Networking');
    await tester.choose('Show them');
    expect(find.text('Nothing fits right now'), findsOneWidget);
    await tester.choose('Clear the filters');
    expect(find.text('Saturday reading club'), findsOneWidget);
  });

  testWidgets('Yours holds what was made and applied for', (tester) async {
    await show(tester, yours: true);
    expect(find.text('3 people wrote'), findsOneWidget);
    await tester.choose('See who applied');
    expect(world.opened.single, isA<OpportunityPartDestination>());
    await tester.scrollUntilVisible(find.text('Evening study group'), 200);
    expect(find.text('Waiting for an answer'), findsOneWidget);
  });

  testWidgets('a new one starts at the top', (tester) async {
    await show(tester);
    await tester.choose('Make one');
    expect(world.opened.single, isA<MakeOpportunityDestination>());
  });

  testWidgets('without a connection it can be tried again', (tester) async {
    world.opportunities.failures['browse'] = const AppException(
      AppFailure.networkUnavailable,
    );
    await show(tester);
    expect(
      find.text('Opportunities appear when you are connected again.'),
      findsOneWidget,
    );
    world.opportunities.failures.clear();
    await tester.choose('Try again');
    expect(find.text('Saturday reading club'), findsOneWidget);
  });

  testWidgets('an ended session leaves', (tester) async {
    world.opportunities.failures['browse'] = const AppException(
      AppFailure.unauthorized,
    );
    await show(tester);
    expect(world.asked, contains('session'));
  });
}
