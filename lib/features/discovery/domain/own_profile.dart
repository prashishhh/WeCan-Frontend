import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';

/// The document that explains what others see of a profile. Whoever wants to
/// appear agrees to exactly this version.
typedef ConsentDocument = ({String id, Uri url});

/// What the person says about themselves. A save always sends all of it.
final class ProfileAnswers {
  const ProfileAnswers({
    this.intents = const {},
    this.interests = const {},
    this.area,
    this.bio = '',
    this.languages = const {},
    this.showsAge = false,
  });

  final Set<NowIntent> intents;

  /// Codes from the backend's list, see `ProfileRepository.interests`.
  final Set<String> interests;
  final Area? area;

  /// Empty while there is none.
  final String bio;

  /// Codes from the backend's list, see `ProfileRepository.languages`.
  final Set<String> languages;

  /// Whether others see the person's age. They never see the birth date.
  final bool showsAge;

  static const mostInterests = 10;
  static const mostLanguages = 5;

  /// In visible characters, which is how the backend counts here.
  static const shortestBio = 20;
  static const longestBio = 300;

  /// Whether the answer to [step] can be saved as a finished one. A photo is
  /// no answer, so it always counts as open here.
  bool answers(ProfileStep step) => switch (step) {
    ProfileStep.intents => intents.isNotEmpty,
    ProfileStep.interests => interests.isNotEmpty,
    ProfileStep.area => area != null,
    ProfileStep.bio => bio.isNotEmpty,
    ProfileStep.photo => false,
  };

  ProfileAnswers copyWith({
    Set<NowIntent>? intents,
    Set<String>? interests,
    Area? area,
    String? bio,
    Set<String>? languages,
    bool? showsAge,
  }) => ProfileAnswers(
    intents: intents ?? this.intents,
    interests: interests ?? this.interests,
    area: area ?? this.area,
    bio: bio ?? this.bio,
    languages: languages ?? this.languages,
    showsAge: showsAge ?? this.showsAge,
  );

  /// Hides the answers if this object is ever printed.
  @override
  String toString() => 'ProfileAnswers(…)';
}

/// The person's own profile, as the backend's `GetDiscoveryProfile` sends
/// it.
final class OwnProfile {
  const OwnProfile({
    required this.answers,
    required this.age,
    required this.isVisible,
    required this.missing,
    required this.consent,
  });

  final ProfileAnswers answers;

  /// In whole years. Only the person sees it here; others see it while
  /// [ProfileAnswers.showsAge] is on.
  final int age;

  /// Whether others can find the person.
  final bool isVisible;

  /// What has to be there before others can. A photo that still waits for
  /// the team counts as missing.
  final List<ProfileStep> missing;

  /// Null while the team has published none; nobody can appear then.
  final ConsentDocument? consent;

  @override
  String toString() => 'OwnProfile(…)';
}
