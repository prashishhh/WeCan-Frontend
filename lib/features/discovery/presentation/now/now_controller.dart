import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';

/// What the person's own WE CAN NOW page shows.
final class NowData {
  const NowData({required this.own, required this.categories});

  final OwnNow own;

  /// Empty when they could not be read. A category is optional, so the page
  /// then goes without.
  final List<Choice> categories;
}

/// Supplies the person's own session, and changes it.
final nowControllerProvider =
    AsyncNotifierProvider.autoDispose<NowController, NowData>(
      NowController.new,
      // A failure is shown with a button to try again, never retried unseen.
      retry: (_, _) => null,
    );

class NowController extends AsyncNotifier<NowData> {
  NowRepository get _repository => ref.read(nowRepositoryProvider);

  @override
  Future<NowData> build() async {
    final categories = _categories();
    final own = await _repository.own();
    return NowData(own: own, categories: await categories);
  }

  Future<List<Choice>> _categories() async {
    try {
      return await _repository.categories();
    } on AppException {
      return const [];
    }
  }

  /// Says that the person is free. The page closes afterwards, and the home
  /// page behind it shows the session.
  Future<void> start(NowChoices choices) async {
    await _repository.start(choices);
    if (ref.mounted) ref.invalidate(homeControllerProvider);
  }

  Future<void> pause(String sessionId) =>
      _change(() => _repository.pause(sessionId));

  Future<void> resume(String sessionId) =>
      _change(() => _repository.resume(sessionId));

  Future<void> end(String sessionId) =>
      _change(() => _repository.end(sessionId));

  Future<void> _change(Future<void> Function() send) async {
    await send();
    if (ref.mounted) await reload();
  }

  /// Loads the session and the home page behind it again. What is on screen
  /// stays there, also when this fails.
  Future<void> reload() async {
    ref
      ..invalidate(homeControllerProvider)
      ..invalidateSelf();
    try {
      await future;
    } on AppException {
      // The page keeps what it had. The next press reports a failure.
    }
  }
}
