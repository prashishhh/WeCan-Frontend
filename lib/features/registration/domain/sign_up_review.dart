/// Where the team's look at a held sign-up stands.
enum SignUpReviewStatus {
  /// Nobody has asked the team yet.
  notRequested,

  /// The team has the request and has not answered.
  waiting,

  /// The team said no; asking again is possible after 30 days.
  refused;

  /// The longest explanation the server accepts, in characters.
  static const explanationMaxLength = 1000;

  /// Reads the server's `reviewStatus`. Anything unknown counts as not
  /// requested, because asking twice changes nothing.
  static SignUpReviewStatus parse(String? value) => switch (value) {
    'waiting' => waiting,
    'refused' => refused,
    _ => notRequested,
  };
}
