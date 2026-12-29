/// How people work together on an opportunity.
enum WorkArrangement {
  inPerson('in_person'),
  remote('remote'),
  both('both');

  const WorkArrangement(this.code);

  /// The backend's code.
  final String code;

  /// Whether it needs a city or municipality to meet in.
  bool get needsArea => this != remote;
}

/// Where an opportunity stands. The names are the backend's codes in camel
/// case.
enum OpportunityStatus {
  /// Only its publisher sees it.
  draft,

  /// The team looks at it before others see it.
  waitingForCheck,
  published,

  /// Its publisher closed it, or the team did. This is final.
  closed,

  /// Its last day is over. This is final as well.
  expired;

  bool get isOver => this == closed || this == expired;
}

/// Where an application stands.
enum ApplicationStatus {
  pending,
  accepted,
  declined,

  /// The person took it back.
  withdrawn,
}
