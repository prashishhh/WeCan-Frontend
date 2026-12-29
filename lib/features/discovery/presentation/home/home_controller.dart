import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';
import 'package:we_can/features/discovery/presentation/area/chosen_area.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/photo_expiry.dart';

/// Everything the home page shows.
final class HomeData {
  const HomeData({
    required this.home,
    required this.plans,
    this.ownPhoto,
    this.photoIsChecked = false,
  });

  final DiscoveryHome home;

  /// The next plans, soonest first. Null when they could not be read, so
  /// the page never takes a failure for "nothing planned".
  final List<OwnPlan>? plans;

  /// The person's own photo, small. Null without one.
  final String? ownPhoto;

  /// Whether the team is looking at the photo the profile needs. The
  /// backend still calls it missing then, although there is nothing left to
  /// do about it.
  final bool photoIsChecked;

  /// What the person still has to do for their profile.
  List<ProfileStep> get openSteps => [
    for (final step in home.missing)
      if (step != ProfileStep.photo || !photoIsChecked) step,
  ];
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
    final photos = home.missing.contains(ProfileStep.photo)
        ? await _optional(ref.read(profileRepositoryProvider).photos())
        : null;
    reloadWhenPhotosExpire(ref, home.photosExpireAt, now());
    return HomeData(
      home: home,
      plans: plans == null
          ? null
          : OwnPlan.upcoming(plans, now: now(), limit: _plans),
      ownPhoto: photo?.small,
      photoIsChecked: photos?.waitForFace ?? false,
    );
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
