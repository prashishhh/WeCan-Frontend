import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// Everything the home page shows.
final class HomeData {
  const HomeData({required this.home, required this.plans, this.ownPhoto});

  final DiscoveryHome home;

  /// The next plans, soonest first. Null when they could not be read, so
  /// the page never takes a failure for "nothing planned".
  final List<OwnPlan>? plans;

  /// The person's own photo, small. Null without one.
  final String? ownPhoto;
}

/// The area the person is looking at instead of their own. Null means their
/// own. It lasts until the app closes and never changes the saved area.
final chosenAreaProvider = NotifierProvider<ChosenArea, Area?>(ChosenArea.new);

class ChosenArea extends Notifier<Area?> {
  @override
  Area? build() => null;

  void choose(Area? area) => state = area;
}

/// Supplies the home page's data, and loads it again for another area.
final homeControllerProvider =
    AsyncNotifierProvider.autoDispose<HomeController, HomeData>(
      HomeController.new,
      // A failure is shown with a button to try again, never retried unseen.
      retry: (_, _) => null,
    );

class HomeController extends AsyncNotifier<HomeData> {
  /// One large card and up to two small ones.
  static const _plans = 3;

  static const _shortestReload = Duration(minutes: 5);

  @override
  Future<HomeData> build() async {
    final repository = ref.watch(discoveryRepositoryProvider);
    if (repository == null) {
      throw StateError('DiscoveryRepository must be supplied by the app.');
    }
    final area = ref.watch(chosenAreaProvider);
    final now = ref.watch(clockProvider);
    // All three start together; only the first screen itself can fail.
    final ownPlans = _optional(repository.ownPlans());
    final ownPhoto = _optional(repository.ownPhoto());
    final home = await repository.home(area: area);
    final plans = await ownPlans;
    final photo = await ownPhoto;
    _reloadWhenPhotosExpire(home.photosExpireAt, now());
    return HomeData(
      home: home,
      plans: plans == null
          ? null
          : OwnPlan.upcoming(plans, now: now(), limit: _plans),
      ownPhoto: photo?.small,
    );
  }

  /// Picture links stop working after about an hour. A page that is still
  /// open then loads again, unseen, to get new ones.
  void _reloadWhenPhotosExpire(DateTime? expiresAt, DateTime now) {
    if (expiresAt == null || !ref.mounted) return;
    final left = expiresAt.difference(now);
    // The wait has a floor, so a phone with a wrong clock does not load
    // over and over.
    final timer = Timer(
      left > _shortestReload ? left : _shortestReload,
      ref.invalidateSelf,
    );
    ref.onDispose(timer.cancel);
  }

  /// Loads again. What is on screen stays there meanwhile, also when it
  /// fails. Returns whether it worked.
  Future<bool> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
      return true;
    } on AppException {
      return false;
    }
  }

  /// The page is still useful without its smaller parts, so their failure
  /// becomes null. An ended session also fails the first screen, which
  /// reports it.
  static Future<T?> _optional<T>(Future<T?> part) async {
    try {
      return await part;
    } on AppException {
      return null;
    }
  }
}
