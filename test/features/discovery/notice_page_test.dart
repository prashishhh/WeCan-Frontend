import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/features/discovery/domain/account_notice.dart';
import 'package:we_can/features/discovery/domain/notice_repository.dart';
import 'package:we_can/features/discovery/domain/report_reason.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/notices/notice_page.dart';

import 'page_harness.dart';

final class _Notices implements NoticeRepository {
  AccountNotice? answer;
  AppException? failure;

  @override
  Future<AccountNotice> notice(String id) async =>
      failure == null ? answer! : throw failure!;
}

final class _Links implements ExternalLinkOpener {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return true;
  }

  @override
  Future<bool> openChecked(Uri url) => open(url);
}

void main() {
  late _Notices notices;
  late _Links links;
  late List<String> events;
  final config = AppConfig.fromValues();

  setUpAll(loadFonts);
  setUp(() {
    notices = _Notices();
    links = _Links();
    events = [];
  });

  Widget page(NoticeKind kind, {ReportReason? rule, RemovedContent? removed}) {
    notices.answer = AccountNotice(
      id: 'n1',
      kind: kind,
      createdAt: harnessNow,
      rule: rule,
      removed: removed,
    );
    return NoticePage(
      noticeId: 'n1',
      onBack: () => events.add('back'),
      onSessionEnded: () => events.add('ended'),
    );
  }

  Future<void> show(WidgetTester tester, Widget page, [Look? look]) => showPage(
    tester,
    page,
    isDark: look?.isDark ?? false,
    scale: look?.scale ?? 1,
    size: look?.size ?? const Size(390, 844),
    overrides: [
      noticeRepositoryProvider.overrideWithValue(notices),
      externalLinkOpenerProvider.overrideWithValue(links),
      appConfigProvider.overrideWithValue(config),
    ],
  );

  checkLooks({
    'a warning': () => page(NoticeKind.warning, rule: ReportReason.harassment),
    'removed content': () => page(
      NoticeKind.contentRemoved,
      rule: ReportReason.objectionableContent,
      removed: RemovedContent.communityPost,
    ),
  }, show);

  testWidgets('names the rule and leads to all of them', (tester) async {
    await show(tester, page(NoticeKind.warning, rule: ReportReason.harassment));
    expect(find.bySemanticsLabel('A warning for you'), findsOneWidget);
    expect(find.text('Our team decided this on 27 December.'), findsOneWidget);
    await press(tester, find.text('Read the rules'));
    expect(links.opened, [config.termsOfServiceUrl]);
  });

  testWidgets('has words for what the app does not know yet', (tester) async {
    await show(tester, page(NoticeKind.contentRemoved));
    expect(find.bySemanticsLabel('We removed something'), findsOneWidget);
    expect(find.text('Our rules'), findsOneWidget);
  });

  testWidgets('says when it does not load, and tries again', (tester) async {
    final warning = page(NoticeKind.warning);
    notices.failure = const AppException(AppFailure.networkUnavailable);
    await show(tester, warning);
    notices.failure = null;
    await press(tester, find.text('Try again'));
    expect(find.text('Our rules'), findsOneWidget);
  });
}
