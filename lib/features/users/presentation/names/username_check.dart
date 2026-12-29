import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';
import 'package:we_can/features/registration/domain/username_rules.dart';
import 'package:we_can/features/users/presentation/users_providers.dart';

/// What is known about the username being typed.
sealed class UsernameCheck {
  const UsernameCheck();
}

/// Nothing new is typed.
final class UsernameUnchanged extends UsernameCheck {
  const UsernameUnchanged();
}

/// It breaks a rule, so the server is not asked.
final class UsernameBreaksRule extends UsernameCheck {
  const UsernameBreaksRule(this.rule);

  final UsernameRule rule;
}

final class UsernameChecking extends UsernameCheck {
  const UsernameChecking();
}

final class UsernameAnswered extends UsernameCheck {
  const UsernameAnswered(this.answer);

  final UsernameAvailability answer;
}

/// The server asked to slow down. The check goes on by itself.
final class UsernamePaused extends UsernameCheck {
  const UsernamePaused();
}

/// The check did not get through. Saving still finds out.
final class UsernameUnchecked extends UsernameCheck {
  const UsernameUnchecked(this.error);

  final AppException error;
}

/// Checks the username being typed.
final usernameCheckProvider =
    NotifierProvider.autoDispose<UsernameCheckController, UsernameCheck>(
      UsernameCheckController.new,
    );

/// Asks 400 ms after typing stops. A newer letter drops the request that
/// is still running, so only the latest answer counts.
class UsernameCheckController extends Notifier<UsernameCheck> {
  static const quiet = Duration(milliseconds: 400);
  static const _pause = Duration(seconds: 5);

  Timer? _timer;
  Completer<void>? _running;
  DateTime? _pausedUntil;

  @override
  UsernameCheck build() {
    ref.onDispose(_stop);
    return const UsernameUnchanged();
  }

  void _stop() {
    _timer?.cancel();
    final running = _running;
    if (running != null && !running.isCompleted) running.complete();
    _running = null;
  }

  /// Takes what is typed. [current] is the name the person has.
  void type(String username, {required String current}) {
    _stop();
    if (username.isEmpty || username == current) {
      state = const UsernameUnchanged();
      return;
    }
    if (UsernameRules.check(username) case final rule?) {
      state = UsernameBreaksRule(rule);
      return;
    }
    final now = ref.read(clockProvider)();
    final pausedUntil = _pausedUntil;
    final isPaused = pausedUntil != null && now.isBefore(pausedUntil);
    state = isPaused ? const UsernamePaused() : const UsernameChecking();
    _timer = Timer(
      isPaused ? pausedUntil.difference(now) + quiet : quiet,
      () => _ask(username),
    );
  }

  /// What saving found out.
  void refuse(UsernameAvailability answer) {
    _stop();
    state = UsernameAnswered(answer);
  }

  Future<void> _ask(String username) async {
    final running = _running = Completer<void>();
    state = const UsernameChecking();
    try {
      final answer = await ref
          .read(accountNamesRepositoryProvider)
          .checkUsername(username, cancel: running.future);
      if (!ref.mounted || running.isCompleted) return;
      state = UsernameAnswered(answer);
    } on AppException catch (error) {
      if (!ref.mounted || running.isCompleted) return;
      if (error.failure == AppFailure.rateLimited) {
        final pause = error.retryAfter ?? _pause;
        _pausedUntil = ref.read(clockProvider)().add(pause);
        state = const UsernamePaused();
        _timer = Timer(pause + quiet, () => _ask(username));
      } else {
        state = UsernameUnchecked(error);
      }
    }
  }
}
