import 'dart:async';

import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_profile.dart';
import 'package:we_can/features/discovery/data/demo_profile_choices.dart';
import 'package:we_can/features/discovery/data/demo_text_check.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/own_profile.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';
import 'package:we_can/features/discovery/domain/profile_repository.dart';

/// Keeps the sample profile, with the backend's refusals. A picked picture
/// stays on the phone, and nobody looks at it.
final class DemoProfileRepository implements ProfileRepository {
  DemoProfileRepository(this._discovery);

  final DemoDiscoveryRepository _discovery;
  var _sent = 0;

  DemoProfile get _profile => _discovery.profile;

  static final _consent = (
    id: 'demo',
    url: Uri.https('wecan.example', 'legal/discovery'),
  );

  Future<void> _wait() => Future<void>.delayed(_discovery.delay);

  static AppException _refuse(String code, {int status = 409}) =>
      AppException(AppFailure.validation, statusCode: status, code: code);

  static const _gone = AppException(
    AppFailure.notFound,
    statusCode: 404,
    code: 'not_found',
  );

  @override
  Future<OwnProfile> profile() async {
    await _wait();
    return _read();
  }

  OwnProfile _read() => OwnProfile(
    answers: _profile.answers,
    age: DemoProfile.age,
    missing: _profile.missing,
    isVisible: _profile.isVisible,
    consent: _consent,
  );

  @override
  Future<OwnProfile> save(ProfileAnswers answers) async {
    await _wait();
    final bio = answers.bio.trim();
    if (demoContactDetails.hasMatch(bio)) {
      throw _refuse('contact_details_not_allowed', status: 400);
    }
    if (bio.isNotEmpty &&
        (bio.length < ProfileAnswers.shortestBio ||
            bio.length > ProfileAnswers.longestBio)) {
      throw _refuse('invalid_bio', status: 400);
    }
    final next = answers.copyWith(bio: bio);
    if (_profile.isVisible && _profile.missingIn(next).isNotEmpty) {
      throw _refuse('profile_incomplete');
    }
    _profile.answers = next;
    return _read();
  }

  @override
  Future<void> show({required String consentId}) async {
    await _wait();
    if (_profile.missing.isNotEmpty) throw _refuse('profile_incomplete');
    if (consentId != _consent.id) throw _refuse('consent_outdated');
    _profile.isVisible = true;
  }

  @override
  Future<void> hide() async {
    await _wait();
    _profile.isVisible = false;
    _endSession();
  }

  void _endSession() => _discovery.participation.ownSession = null;

  @override
  Future<List<Choice>> interests() async => demoInterests;

  @override
  Future<List<Choice>> languages() async => demoLanguages;

  @override
  Future<List<ProfilePhoto>> photos() async {
    await _wait();
    return _profile.photos;
  }

  @override
  Future<List<ProfilePhoto>> addPhoto(
    String path, {
    String? replaces,
    void Function(double part)? onSent,
    Future<void>? cancel,
  }) async {
    var isCancelled = false;
    unawaited(cancel?.then((_) => isCancelled = true));
    const steps = 5;
    for (var step = 1; step <= steps; step++) {
      await _wait();
      if (isCancelled) throw const AppException(AppFailure.cancelled);
      onSent?.call(step / steps);
    }
    final photos = _profile.photos;
    if (replaces != null && !photos.any((photo) => photo.id == replaces)) {
      throw _gone;
    }
    if (replaces == null && !photos.hasRoom) throw _refuse('limit_reached');
    if (_profile.uploadsToday >= ProfilePhoto.aDay) {
      throw const AppException(
        AppFailure.rateLimited,
        statusCode: 429,
        code: 'rate_limited',
      );
    }
    final link = Uri.file(path).toString();
    _profile.add(
      'sent-${_sent++}',
      PhotoLinks(
        small: link,
        large: link,
        expiresAt: _discovery.clock().add(const Duration(hours: 1)),
      ),
      replaces: replaces,
    );
    return _profile.photos;
  }

  @override
  Future<List<ProfilePhoto>> orderPhotos(List<String> ids) async {
    await _wait();
    final placed = {for (final photo in _profile.photos.placed) photo.id};
    if (ids.length != placed.length || !placed.containsAll(ids)) {
      throw _refuse('invalid_input', status: 400);
    }
    final approved = [
      for (final id in ids)
        ..._profile.photos.where((photo) => photo.id == id && photo.isApproved),
    ];
    if (approved.isNotEmpty && !approved.first.showsFace) {
      throw _refuse('first_photo_needs_face');
    }
    _profile.order(ids);
    return _profile.photos;
  }

  @override
  Future<List<ProfilePhoto>> removePhoto(String id) async {
    await _wait();
    if (!_profile.photos.any((photo) => photo.id == id)) throw _gone;
    _profile.remove(id);
    if (!_profile.isVisible) _endSession();
    return _profile.photos;
  }
}
