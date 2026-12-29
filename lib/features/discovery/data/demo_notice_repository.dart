import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/domain/account_notice.dart';
import 'package:we_can/features/discovery/domain/notice_repository.dart';
import 'package:we_can/features/discovery/domain/report_reason.dart';

/// Two invented decisions, which the sample notifications lead to.
final class DemoNoticeRepository implements NoticeRepository {
  const DemoNoticeRepository(this._discovery);

  final DemoDiscoveryRepository _discovery;

  static const warning = 'sample-warning';
  static const removal = 'sample-removal';

  /// How long ago each was decided.
  static const age = {warning: Duration(days: 40), removal: Duration(days: 33)};

  @override
  Future<AccountNotice> notice(String id) async {
    await Future<void>.delayed(_discovery.delay);
    final age = DemoNoticeRepository.age[id];
    if (age == null) {
      throw const AppException(
        AppFailure.notFound,
        statusCode: 404,
        code: 'not_found',
      );
    }
    final isRemoval = id == removal;
    return AccountNotice(
      id: id,
      kind: isRemoval ? NoticeKind.contentRemoved : NoticeKind.warning,
      createdAt: _discovery.clock().subtract(age),
      rule: isRemoval
          ? ReportReason.objectionableContent
          : ReportReason.harassment,
      removed: isRemoval ? RemovedContent.communityPost : null,
    );
  }
}
