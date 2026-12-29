import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/users/domain/account_deletion.dart';
import 'package:we_can/features/users/domain/account_leaving_repository.dart';

/// Answers like the backend and deletes nothing.
final class DemoAccountLeavingRepository implements AccountLeavingRepository {
  const DemoAccountLeavingRepository({
    required this._clock,
    required this._isRecentlySignedIn,
    this.delay = const Duration(milliseconds: 600),
  });

  final DateTime Function() _clock;
  final bool Function() _isRecentlySignedIn;
  final Duration delay;

  Future<void> _leave() async {
    await Future<void>.delayed(delay);
    if (_isRecentlySignedIn()) return;
    throw const AppException(
      AppFailure.forbidden,
      statusCode: 403,
      code: 'recent_sign_in_required',
    );
  }

  @override
  Future<void> takeBreak() => _leave();

  @override
  Future<AccountDeletion> deleteAccount() async {
    await _leave();
    return AccountDeletion(deletesAt: _clock().add(AccountDeletion.wait));
  }
}
