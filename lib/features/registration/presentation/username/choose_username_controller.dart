import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';
import 'package:we_can/features/registration/domain/username_rules.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';

/// Supplies the state of the "Pick a username" screen.
final chooseUsernameControllerProvider =
    NotifierProvider.autoDispose<ChooseUsernameController, ChooseUsernameState>(
      ChooseUsernameController.new,
    );

/// What the line under the username field says.
enum UsernameStatus {
  /// Nothing typed yet.
  empty,

  /// The name breaks a rule on the device; see [ChooseUsernameState.rule].
  brokenRule,

  /// Waiting for the server.
  checking,
  available,
  taken,

  /// Reserved or refused by the server.
  notAllowed,

  /// Someone took it between the check and Continue.
  justTaken,

  /// The server asked to slow down.
  tooManyChecks,

  /// No connection or a server failure.
  connection,
}

/// Where saving led, for the screen to act on once.
enum ChooseUsernameOutcome {
  /// Saved; the agreements step comes next.
  saved,

  /// Personal details are missing on the server.
  stepRequired,

  /// The registration token expired; verify again.
  sessionExpired,
}

/// Everything the username screen shows.
final class ChooseUsernameState {
  const ChooseUsernameState({
    this.username = '',
    this.status = UsernameStatus.empty,
    this.rule,
    this.suggestions = const [],
    this.saving = false,
    this.outcome,
    this.nextStep,
    this.saveProblem,
  });

  /// The name as typed, already in lower case.
  final String username;
  final UsernameStatus status;
  final UsernameRule? rule;
  final List<String> suggestions;
  final bool saving;
  final ChooseUsernameOutcome? outcome;

  /// The step the server named after saving, such as `consents`.
  final String? nextStep;

  /// Why the last Continue failed when the name itself is still fine:
  /// [UsernameStatus.connection] or [UsernameStatus.tooManyChecks].
  final UsernameStatus? saveProblem;

  /// Continue works only for a name the server has just called available.
  bool get canContinue => status == UsernameStatus.available && !saving;

  ChooseUsernameState copyWith({
    String? username,
    UsernameStatus? status,
    UsernameRule? rule,
    bool clearRule = false,
    List<String>? suggestions,
    bool? saving,
    ChooseUsernameOutcome? outcome,
    String? nextStep,
    UsernameStatus? saveProblem,
    bool clearSaveProblem = false,
  }) => ChooseUsernameState(
    username: username ?? this.username,
    status: status ?? this.status,
    rule: clearRule ? null : rule ?? this.rule,
    suggestions: suggestions ?? this.suggestions,
    saving: saving ?? this.saving,
    outcome: outcome ?? this.outcome,
    nextStep: nextStep ?? this.nextStep,
    saveProblem: clearSaveProblem ? null : saveProblem ?? this.saveProblem,
  );
}

/// Checks usernames as they are typed and saves the chosen one.
///
/// A check starts 400 ms after typing stops; a newer keystroke cancels the
/// request still running, so only the latest answer is shown. After "too
/// many requests" checks pause for the time the server asked.
final class ChooseUsernameController extends Notifier<ChooseUsernameState> {
  /// Quiet time after the last keystroke before the server is asked.
  static const debounce = Duration(milliseconds: 400);

  Timer? _timer;
  Completer<void>? _inFlight;
  DateTime? _pausedUntil;

  @override
  ChooseUsernameState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _cancelInFlight();
    });
    Future.microtask(loadSuggestions);
    return const ChooseUsernameState();
  }

  /// Fetches suggestions. Failures leave the row empty; typing still works.
  Future<void> loadSuggestions() async {
    try {
      final names = await ref
          .read(registrationRepositoryProvider)
          .suggestUsernames();
      if (!ref.mounted) return;
      state = state.copyWith(suggestions: names.take(5).toList());
    } on AppException catch (error) {
      if (!ref.mounted) return;
      _maybeExpire(error);
    }
  }

  /// Takes a new value from the field and schedules its check.
  void updateUsername(String value) {
    final name = value.trim().toLowerCase();
    if (name == state.username && state.status != UsernameStatus.justTaken) {
      return;
    }
    _timer?.cancel();
    _cancelInFlight();
    if (state.saveProblem != null) {
      state = state.copyWith(clearSaveProblem: true);
    }
    if (name.isEmpty) {
      state = state.copyWith(
        username: name,
        status: UsernameStatus.empty,
        clearRule: true,
      );
      return;
    }
    final rule = UsernameRules.check(name);
    if (rule != null) {
      state = state.copyWith(
        username: name,
        status: UsernameStatus.brokenRule,
        rule: rule,
      );
      return;
    }
    state = state.copyWith(
      username: name,
      status: UsernameStatus.checking,
      clearRule: true,
    );
    _timer = Timer(_delayBeforeCheck(), () => _check(name));
  }

  Duration _delayBeforeCheck() {
    final paused = _pausedUntil;
    final now = ref.read(clockProvider)();
    if (paused != null && now.isBefore(paused)) {
      return paused.difference(now) + debounce;
    }
    return debounce;
  }

  Future<void> _check(String name) async {
    final cancel = Completer<void>();
    _inFlight = cancel;
    try {
      final result = await ref
          .read(registrationRepositoryProvider)
          .checkUsername(name, cancel: cancel.future);
      if (!ref.mounted || cancel.isCompleted || name != state.username) {
        return;
      }
      state = state.copyWith(
        status: switch (result) {
          UsernameAvailability.available => UsernameStatus.available,
          UsernameAvailability.taken => UsernameStatus.taken,
          UsernameAvailability.notAllowed => UsernameStatus.notAllowed,
        },
      );
    } on AppException catch (error) {
      if (!ref.mounted ||
          error.failure == AppFailure.cancelled ||
          cancel.isCompleted ||
          name != state.username) {
        return;
      }
      if (_maybeExpire(error)) return;
      if (error.failure == AppFailure.rateLimited) {
        final wait = error.retryAfter ?? const Duration(seconds: 5);
        _pausedUntil = ref.read(clockProvider)().add(wait);
        state = state.copyWith(status: UsernameStatus.tooManyChecks);
        // Checks again by itself once the pause is over.
        _timer = Timer(wait + debounce, () => _check(name));
        return;
      }
      state = state.copyWith(status: UsernameStatus.connection);
    } finally {
      if (identical(_inFlight, cancel)) _inFlight = null;
    }
  }

  /// Saves the current name when the server has called it available.
  Future<void> save() async {
    if (!state.canContinue) return;
    final name = state.username;
    state = state.copyWith(saving: true, clearSaveProblem: true);
    try {
      final next = await ref
          .read(registrationRepositoryProvider)
          .saveUsername(name);
      if (!ref.mounted) return;
      state = state.copyWith(
        saving: false,
        outcome: ChooseUsernameOutcome.saved,
        nextStep: next,
      );
    } on AppException catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(saving: false);
      if (_maybeExpire(error)) return;
      switch (error.code) {
        case 'username_unavailable':
          state = state.copyWith(status: UsernameStatus.justTaken);
          unawaited(loadSuggestions());
        case 'name_not_allowed':
          state = state.copyWith(status: UsernameStatus.notAllowed);
        default:
          state = state.copyWith(
            saveProblem: error.failure == AppFailure.rateLimited
                ? UsernameStatus.tooManyChecks
                : UsernameStatus.connection,
          );
      }
    }
  }

  /// Ends the step when the registration token is gone or expired, or when
  /// the server says personal details must come first.
  bool _maybeExpire(AppException error) {
    final outcome = error.failure == AppFailure.unauthorized
        ? ChooseUsernameOutcome.sessionExpired
        : error.code == 'step_required'
        ? ChooseUsernameOutcome.stepRequired
        : null;
    if (outcome == null) return false;
    _timer?.cancel();
    state = state.copyWith(outcome: outcome);
    return true;
  }

  void _cancelInFlight() {
    final inFlight = _inFlight;
    if (inFlight != null && !inFlight.isCompleted) inFlight.complete();
    _inFlight = null;
  }
}
