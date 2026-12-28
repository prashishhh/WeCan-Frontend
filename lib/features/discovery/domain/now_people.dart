import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/now_time.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// Somebody else who is free right now, and what they said about it.
final class FreePerson with NowTime {
  const FreePerson({
    required this.sessionId,
    required this.userId,
    required this.name,
    required this.endsAt,
    this.photo,
    this.category,
    this.area,
    this.note = '',
    this.isInvited = false,
  });

  final String sessionId;
  final String userId;
  final String name;
  final PhotoLinks? photo;
  final Choice? category;

  /// The city or municipality of their session. Nothing closer is known.
  final Area? area;
  final String note;

  @override
  final DateTime endsAt;

  /// Whether the person asked them already. Each session can be asked once.
  final bool isInvited;

  FreePerson asInvited() => FreePerson(
    sessionId: sessionId,
    userId: userId,
    name: name,
    endsAt: endsAt,
    photo: photo,
    category: category,
    area: area,
    note: note,
    isInvited: true,
  );
}

/// Somebody who asks to meet the person during their session. [endsAt] is
/// the end of that session, when the invitation expires with it.
final class NowInvitation with NowTime {
  const NowInvitation({
    required this.id,
    required this.userId,
    required this.name,
    required this.endsAt,
    this.photo,
    this.note = '',
  });

  final String id;
  final String userId;
  final String name;
  final PhotoLinks? photo;
  final String note;

  @override
  final DateTime endsAt;
}
