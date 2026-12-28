import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/registration/presentation/start/widgets/legal_notice.dart';

/// Records the pages it was asked to open.
final class _FakeLinkOpener implements ExternalLinkOpener {
  _FakeLinkOpener({this.succeeds = true});

  final bool succeeds;
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return succeeds;
  }

  @override
  Future<bool> openChecked(Uri url) => open(url);
}

final _config = AppConfig.fromValues();

Future<void> _pump(WidgetTester tester, _FakeLinkOpener links) {
  // A phone-sized screen, matching where the notice is used.
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(_config),
        externalLinkOpenerProvider.overrideWithValue(links),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: Center(child: LegalNotice())),
      ),
    ),
  );
}

void main() {
  testWidgets('legal links open the configured pages', (tester) async {
    final links = _FakeLinkOpener();
    await _pump(tester, links);
    await tester.tapOnText(find.textRange.ofSubstring('Privacy Policy'));
    await tester.tapOnText(find.textRange.ofSubstring('Terms of Service'));
    await tester.pump();
    expect(links.opened, [_config.privacyPolicyUrl, _config.termsOfServiceUrl]);
  });

  testWidgets('a link that fails to open explains itself', (tester) async {
    await _pump(tester, _FakeLinkOpener(succeeds: false));
    await tester.tapOnText(find.textRange.ofSubstring('Privacy Policy'));
    await tester.pump();
    expect(
      find.text("Couldn't open the page. Please try again."),
      findsOneWidget,
    );
  });
}
