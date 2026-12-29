/// Where a community stands. The backend's codes are in snake case.
enum CommunityStatus {
  /// Only its owner sees it.
  draft,

  /// The team looks at it, and nothing in it can change meanwhile.
  waitingForCheck,
  active,

  /// It lost its owner. Members read it, and nobody writes or joins.
  readOnly,

  /// It is over. Its members can still read it.
  closed,
}

/// What a member may do, from the least to the most.
enum CommunityRole {
  member,

  /// Also deletes what others wrote.
  moderator,

  /// Also edits, invites, answers requests and removes people.
  admin,

  /// Also removes admins, changes roles, hands it over and closes it.
  owner;

  bool get canModerate => index >= moderator.index;

  bool get canManage => index >= admin.index;

  /// Whether somebody with this role may remove somebody with [other].
  /// Nobody removes the owner.
  bool canRemove(CommunityRole other) =>
      canManage && other != owner && (this == owner || other.index < index);

  /// The roles an owner gives to others. The own one is handed over.
  static const given = [member, moderator, admin];
}

/// Who finds a community, from the most people to the fewest.
enum CommunityVisibility {
  /// Everyone finds it and reads the posts.
  public,

  /// Everyone finds it, and members read the posts.
  private,

  /// Found by an invitation only.
  inviteOnly,
}

/// How far a community reaches.
enum CommunityScope { local, regional, global }
