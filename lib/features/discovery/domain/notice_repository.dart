import 'package:we_can/features/discovery/domain/account_notice.dart';

/// Reads what the team decided about the person.
abstract interface class NoticeRepository {
  /// Failures are thrown as `AppException`, `AppFailure.notFound` for a
  /// notice that is not theirs or gone.
  Future<AccountNotice> notice(String id);
}
