/// The questions of the profile. Each has a page of its own, and all but
/// the last are steps of finishing it.
enum ProfileQuestion { intents, interests, area, about, languages }

/// Where the pages of the person's own profile lead. They only name it; the
/// app's router opens the page.
sealed class ProfilePart {
  const ProfilePart();
}

/// Everything that can be changed.
final class EditPart extends ProfilePart {
  const EditPart();
}

final class QuestionPart extends ProfilePart {
  const QuestionPart(this.question);

  final ProfileQuestion question;
}

final class PhotosPart extends ProfilePart {
  const PhotosPart();
}

final class NamesPart extends ProfilePart {
  const NamesPart();
}

/// The steps that are left.
final class FinishPart extends ProfilePart {
  const FinishPart();
}

/// Agreeing to be seen by others.
final class ShowPart extends ProfilePart {
  const ShowPart();
}

/// Everything about the account and the app.
final class SettingsPart extends ProfilePart {
  const SettingsPart();
}

/// A picture the person chose on their phone, before it is sent.
final class ChosenPhoto {
  const ChosenPhoto(this.path, {this.replaces});

  final String path;

  /// The photo whose place it takes. Null adds one.
  final String? replaces;
}

/// Shows a chosen picture and sends it when the person says so. Returns
/// whether it was sent.
typedef UsePhoto = Future<bool> Function(ChosenPhoto photo);
