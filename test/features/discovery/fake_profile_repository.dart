import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/own_profile.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';
import 'package:we_can/features/discovery/domain/profile_repository.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';

/// One photo of a test, with links that never load.
ProfilePhoto samplePhoto(
  String id, {
  PhotoState state = PhotoState.approved,
  bool showsFace = true,
  bool isMain = false,
  PhotoRefusal? refusal,
  String? replaces,
}) => ProfilePhoto(
  id: id,
  state: state,
  showsFace: showsFace,
  isMain: isMain,
  refusal: refusal,
  replaces: replaces,
  links: PhotoLinks(
    small: 'assets/demo/cafe.jpg',
    large: 'assets/demo/cafe.jpg',
    expiresAt: DateTime.utc(2100),
  ),
);

/// Answers at once with what a test puts in it.
final class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({
    this.answers = const ProfileAnswers(),
    this.missing = const [],
    this.isVisible = false,
    List<ProfilePhoto> photos = const [],
    ConsentDocument? consent,
  }) : kept = [...photos],
       consent = consent ?? sampleConsent;

  static final sampleConsent = (
    id: 'c1',
    url: Uri.https('we-can.test', 'discovery'),
  );

  ProfileAnswers answers;
  List<ProfileStep> missing;
  bool isVisible;
  List<ProfilePhoto> kept;
  ConsentDocument? consent;

  /// Thrown by the next change, once.
  AppException? refusal;
  AppException? failure;

  /// Runs when a picture is sent, instead of adding it.
  Future<void> Function(Future<void>? cancel)? onAdd;
  final log = <String>[];

  void _change(String what) {
    log.add(what);
    if (refusal case final refusal?) {
      this.refusal = null;
      throw refusal;
    }
  }

  @override
  Future<OwnProfile> profile() async {
    if (failure case final failure?) throw failure;
    return OwnProfile(
      answers: answers,
      age: 29,
      missing: missing,
      isVisible: isVisible,
      consent: consent,
    );
  }

  @override
  Future<OwnProfile> save(ProfileAnswers answers) async {
    _change('save');
    this.answers = answers;
    missing = [
      for (final step in ProfileStep.values)
        if (step == ProfileStep.photo
            ? missing.contains(step)
            : !answers.answers(step))
          step,
    ];
    return profile();
  }

  @override
  Future<void> show({required String consentId}) async {
    _change('show $consentId');
    isVisible = true;
  }

  @override
  Future<void> hide() async {
    _change('hide');
    isVisible = false;
  }

  @override
  Future<List<Choice>> interests() async => const [
    Choice(code: 'hiking', name: 'Hiking'),
    Choice(code: 'music', name: 'Music'),
  ];

  @override
  Future<List<Choice>> languages() async => const [
    Choice(code: 'ne', name: 'Nepali'),
    Choice(code: 'en', name: 'English'),
  ];

  @override
  Future<List<ProfilePhoto>> photos() async => [...kept];

  @override
  Future<List<ProfilePhoto>> addPhoto(
    String path, {
    String? replaces,
    void Function(double part)? onSent,
    Future<void>? cancel,
  }) async {
    _change('add ${replaces ?? 'new'}');
    if (onAdd case final onAdd?) {
      await onAdd(cancel);
    } else {
      kept.add(samplePhoto('sent', state: PhotoState.waiting));
    }
    return photos();
  }

  @override
  Future<List<ProfilePhoto>> orderPhotos(List<String> ids) async {
    _change('order ${ids.join(',')}');
    kept.sort((a, b) => ids.indexOf(a.id).compareTo(ids.indexOf(b.id)));
    return photos();
  }

  @override
  Future<List<ProfilePhoto>> removePhoto(String id) async {
    _change('remove $id');
    kept.removeWhere((photo) => photo.id == id);
    return photos();
  }
}
