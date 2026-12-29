/// What the button on the page of one thing offers or says.
enum ItemOffer {
  /// Letting others see the person's own draft.
  publish,
  join,
  askToJoin,
  register,

  /// The host invited the person; the answer is still open.
  answerInvitation,
  connect,

  /// The other person already asked; the answer is still open.
  answerRequest,
  apply,
  directions,

  joinedActivity,
  joinedCommunity,
  registered,
  requestSent,
  applicationSent,
  connected,
  applicationAccepted,

  applicationDeclined,
  full,
  started,
  registrationClosed,
  closed,

  /// Not possible for this person. The backend gives no reason.
  notOpen,

  /// The plan took place.
  over,
  cancelled;

  /// Whether the person already did it.
  bool get isDone => switch (this) {
    joinedActivity ||
    joinedCommunity ||
    registered ||
    requestSent ||
    applicationSent ||
    connected ||
    applicationAccepted => true,
    _ => false,
  };

  /// Whether what the person did can be undone from the page.
  bool get canBeTakenBack =>
      isDone && this != connected && this != applicationAccepted;

  /// Whether there is nothing to do any more.
  bool get isOver => switch (this) {
    applicationDeclined ||
    full ||
    started ||
    registrationClosed ||
    closed ||
    notOpen ||
    over ||
    cancelled => true,
    _ => false,
  };
}
