/// What the button on the page of one thing offers or says.
enum ItemOffer {
  /// Letting others see the person's own draft.
  publish,
  join,
  askToJoin,
  register,

  /// The host invited the person; the answer is still open.
  answerInvitation,
  directions,

  joinedActivity,
  joinedCommunity,
  registered,
  requestSent,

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
    joinedActivity || joinedCommunity || registered || requestSent => true,
    _ => false,
  };

  /// Whether there is nothing to do any more.
  bool get isOver => switch (this) {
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
