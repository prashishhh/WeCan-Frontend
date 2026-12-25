/// The kinds of policy a sign-up is asked about.
enum DocumentType {
  /// Terms of Service. Must be accepted.
  terms,

  /// Privacy Policy. Must be acknowledged.
  privacy,

  /// Marketing emails. An optional opt-in.
  marketing,
}

/// The answer given for one document.
enum ConsentAction {
  accept,
  acknowledge,
  decline;

  /// The value the API uses.
  String get apiName => name;
}

/// A policy document offered during sign-up, in its current version.
final class RegistrationDocument {
  const RegistrationDocument({
    required this.id,
    required this.type,
    required this.version,
    required this.url,
    this.requiredAction,
  });

  final String id;
  final DocumentType type;
  final String version;

  /// Where the full text can be read.
  final Uri url;

  /// The answer this document needs before the account can be made, or
  /// null when it is optional.
  final ConsentAction? requiredAction;

  bool get required => requiredAction != null;
}

/// A decision about one document version, as sent to the server. The
/// server records the time; the app never sends one.
final class ConsentDecision {
  const ConsentDecision(this.document, this.action);

  final RegistrationDocument document;
  final ConsentAction action;
}
