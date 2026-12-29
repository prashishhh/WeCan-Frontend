import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/own_profile.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';
import 'package:we_can/features/discovery/domain/profile_repository.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/photo_expiry.dart';
import 'package:we_can/features/users/domain/account_names.dart';

/// How the person's own profile stands.
enum ProfileStanding {
  /// Everything but the photo is there, or nothing at all.
  needsPhoto,

  /// Some answers are there and some are not.
  halfWay,

  /// The team could not use the photo, and nothing else is missing.
  photoRefused,

  /// Only the check by the team is missing.
  checking,

  /// Everything is there, and others cannot see it.
  hidden,
  visible,
}

/// Everything the pages of the person's own profile show.
final class ProfileData {
  const ProfileData({
    required this.profile,
    required this.photos,
    required this.names,
    required this.interests,
    required this.languages,
  });

  final OwnProfile profile;
  final List<ProfilePhoto> photos;
  final AccountNames names;

  /// What can be chosen.
  final List<Choice> interests;
  final List<Choice> languages;

  ProfileAnswers get answers => profile.answers;

  /// What the person still has to do. Unlike the backend's list it leaves
  /// out a photo that waits for the team.
  List<ProfileStep> get open => [
    for (final step in profile.missing)
      if (step != ProfileStep.photo || !photos.waitForFace) step,
  ];

  /// Why the team refused the last photo. Null when it did not, or when
  /// there is another one.
  PhotoRefusal? get refusal => photos.faces.isNotEmpty || photos.waitForFace
      ? null
      : photos.where((photo) => photo.isRefused).lastOrNull?.refusal;

  ProfileStanding get standing {
    final open = this.open;
    if (open.isEmpty) {
      return profile.missing.isNotEmpty
          ? ProfileStanding.checking
          : profile.isVisible
          ? ProfileStanding.visible
          : ProfileStanding.hidden;
    }
    if (open.length == 1 && open.single == ProfileStep.photo) {
      return refusal == null
          ? ProfileStanding.needsPhoto
          : ProfileStanding.photoRefused;
    }
    return open.length == ProfileStep.values.length
        ? ProfileStanding.needsPhoto
        : ProfileStanding.halfWay;
  }

  /// The photos at the top of the page: what others see, or what they would
  /// see once it is checked.
  List<ProfilePhoto> get shown => photos.faces.isNotEmpty
      ? [
          for (final photo in photos)
            if (photo.isApproved) photo,
        ]
      : photos.placed;

  ProfileData _with({OwnProfile? profile, List<ProfilePhoto>? photos}) =>
      ProfileData(
        profile: profile ?? this.profile,
        photos: photos ?? this.photos,
        names: names,
        interests: interests,
        languages: languages,
      );
}

/// Supplies the person's own profile, and changes it.
final profileControllerProvider =
    AsyncNotifierProvider.autoDispose<ProfileController, ProfileData>(
      ProfileController.new,
      // A failure is shown with a button to try again, never retried unseen.
      retry: (_, _) => null,
    );

class ProfileController extends AsyncNotifier<ProfileData> {
  ProfileRepository get _repository => ref.read(profileRepositoryProvider);

  @override
  Future<ProfileData> build() async {
    final names = ref.watch(ownNamesProvider.future);
    final profile = _repository.profile();
    final photos = _repository.photos();
    final interests = _repository.interests();
    final languages = _repository.languages();
    // Together, so the first failure speaks for all of them.
    await Future.wait<Object>([names, profile, photos, interests, languages]);
    final data = ProfileData(
      profile: await profile,
      photos: await photos,
      names: await names,
      interests: await interests,
      languages: await languages,
    );
    if (!ref.mounted) return data;
    reloadWhenPhotosExpire(
      ref,
      _expiry(data.photos),
      ref.read(clockProvider)(),
    );
    return data;
  }

  static DateTime? _expiry(List<ProfilePhoto> photos) => photos.isEmpty
      ? null
      : photos
            .map((photo) => photo.links.expiresAt)
            .reduce((a, b) => a.isBefore(b) ? a : b);

  void _show({OwnProfile? profile, List<ProfilePhoto>? photos}) {
    if (!ref.mounted) return;
    if (state.value case final data?) {
      state = AsyncData(data._with(profile: profile, photos: photos));
    }
    ref.invalidate(homeControllerProvider);
  }

  Future<void> save(ProfileAnswers answers) async =>
      _show(profile: await _repository.save(answers));

  Future<void> show(String consentId) async {
    await _repository.show(consentId: consentId);
    await _readProfile();
  }

  Future<void> hide() async {
    await _repository.hide();
    await _readProfile();
  }

  /// Sends a picture. An answer that got lost on the way does not count as
  /// a failure when the photo turns out to be there.
  Future<void> addPhoto(
    String path, {
    String? replaces,
    void Function(double part)? onSent,
    Future<void>? cancel,
  }) async {
    final repository = _repository;
    final before = {for (final photo in await repository.photos()) photo.id};
    try {
      await _changePhotos(
        () => repository.addPhoto(
          path,
          replaces: replaces,
          onSent: onSent,
          cancel: cancel,
        ),
      );
    } on AppException catch (error) {
      if (!_mayHaveArrived(error.failure)) rethrow;
      final List<ProfilePhoto> now;
      try {
        now = await repository.photos();
      } on AppException {
        throw error;
      }
      if (now.every((photo) => before.contains(photo.id))) rethrow;
      await _changePhotos(() async => now);
    }
  }

  static bool _mayHaveArrived(AppFailure failure) => switch (failure) {
    AppFailure.networkUnavailable ||
    AppFailure.timeout ||
    AppFailure.cancelled ||
    AppFailure.server => true,
    _ => false,
  };

  Future<void> orderPhotos(List<String> ids) =>
      _changePhotos(() => _repository.orderPhotos(ids));

  Future<void> removePhoto(String id) =>
      _changePhotos(() => _repository.removePhoto(id));

  /// A change of the photos can change what is missing, and even hide the
  /// profile.
  Future<void> _changePhotos(Future<List<ProfilePhoto>> Function() send) async {
    _show(photos: await send());
    await _readProfile();
  }

  /// The change itself went through, so a failure here only leaves the page
  /// as it was until it loads again.
  Future<void> _readProfile() async {
    try {
      _show(profile: await _repository.profile());
    } on AppException {
      if (ref.mounted) ref.invalidateSelf();
    }
  }

  /// Loads again. What is on screen stays there meanwhile, also when this
  /// fails.
  Future<void> reload() async {
    ref.invalidateSelf();
    try {
      await future;
    } on AppException {
      // The page keeps what it had. The next press reports a failure.
    }
  }
}
