import 'package:we_can/features/discovery/domain/own_profile.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';

/// The person's own profile in the demo. The home page, WE CAN NOW and the
/// profile's own pages share it. It is forgotten when the app closes.
final class DemoProfile {
  DemoProfile({
    required this.clock,
    required this.onChecked,
    this.answers = const ProfileAnswers(),
    this.isVisible = false,
    List<ProfilePhoto> photos = const [],
  }) : _photos = [...photos];

  final DateTime Function() clock;

  /// Called when the pretended team approved a photo.
  final void Function() onChecked;
  final List<ProfilePhoto> _photos;

  /// When each photo that waits was sent.
  final _sentAt = <String, DateTime>{};

  /// When the photos of the last day were sent, for the daily limit.
  final _uploads = <DateTime>[];
  ProfileAnswers answers;
  bool isVisible;

  /// Whether the pretended team approved a photo since the app opened.
  bool wasChecked = false;

  static const age = 26;

  /// How long the pretended team needs. The real one takes up to a day.
  static const checkTakes = Duration(seconds: 20);

  /// Whoever waits has their photo approved once [checkTakes] is over.
  List<ProfilePhoto> get photos {
    final now = clock();
    for (final MapEntry(key: id, value: sentAt) in _sentAt.entries.toList()) {
      if (now.difference(sentAt) < checkTakes) continue;
      _sentAt.remove(id);
      _approve(id);
    }
    return List.unmodifiable(_photos);
  }

  void _approve(String id) {
    final index = _photos.indexWhere((photo) => photo.id == id);
    if (index < 0) return;
    final sent = _photos.removeAt(index);
    final old = _photos.indexWhere((photo) => photo.id == sent.replaces);
    if (old >= 0) _photos.removeAt(old);
    _photos.insert(
      old >= 0 ? old.clamp(0, _photos.length) : index,
      ProfilePhoto(
        id: sent.id,
        state: PhotoState.approved,
        links: sent.links,
        showsFace: true,
      ),
    );
    wasChecked = true;
    onChecked();
    _nameMain();
  }

  /// The first approved photo is the main one.
  void _nameMain() {
    final main = _photos.where((photo) => photo.isApproved).firstOrNull?.id;
    for (final (index, photo) in _photos.indexed) {
      _photos[index] = ProfilePhoto(
        id: photo.id,
        state: photo.state,
        links: photo.links,
        isMain: photo.id == main,
        showsFace: photo.showsFace,
        refusal: photo.refusal,
        replaces: photo.replaces,
      );
    }
  }

  int get uploadsToday {
    final now = clock();
    _uploads.removeWhere(
      (sentAt) => now.difference(sentAt) >= const Duration(days: 1),
    );
    return _uploads.length;
  }

  void add(String id, PhotoLinks links, {String? replaces}) {
    final now = clock();
    // A photo that nobody saw yet, or that was refused, simply goes.
    final old = _photos.indexWhere((photo) => photo.id == replaces);
    final staysMeanwhile = old >= 0 && _photos[old].isApproved;
    if (old >= 0 && !staysMeanwhile) _photos.removeAt(old);
    _photos
      ..removeWhere(
        (photo) => photo.replaces != null && photo.replaces == replaces,
      )
      ..insert(
        old >= 0 && !staysMeanwhile ? old : _photos.length,
        ProfilePhoto(
          id: id,
          state: PhotoState.waiting,
          links: links,
          replaces: staysMeanwhile ? replaces : null,
        ),
      );
    _sentAt[id] = now;
    _uploads.add(now);
    _nameMain();
  }

  void order(List<String> ids) {
    _photos.sort((a, b) => _place(ids, a).compareTo(_place(ids, b)));
    _nameMain();
  }

  static int _place(List<String> ids, ProfilePhoto photo) {
    final place = ids.indexOf(photo.id);
    return place < 0 ? ids.length : place;
  }

  void remove(String id) {
    _photos.removeWhere((photo) => photo.id == id || photo.replaces == id);
    _sentAt.remove(id);
    _nameMain();
    if (_photos.faces.isEmpty) isVisible = false;
  }

  List<ProfileStep> get missing => missingIn(answers);

  List<ProfileStep> missingIn(ProfileAnswers answers) => [
    for (final step in ProfileStep.values)
      if (step == ProfileStep.photo
          ? photos.faces.isEmpty
          : !answers.answers(step))
        step,
  ];

  /// What others see first.
  PhotoLinks? get mainPhoto =>
      photos.where((photo) => photo.isMain).firstOrNull?.links;
}
