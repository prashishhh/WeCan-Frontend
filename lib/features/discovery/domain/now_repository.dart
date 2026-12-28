import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';

/// How the person stands with WE CAN NOW themselves.
final class OwnNow {
  const OwnNow({
    required this.area,
    this.session,
    this.choices = const NowChoices(),
    this.invitationsLeft = mostInvitations,
  });

  /// How many requests a person can send in 24 hours.
  static const mostInvitations = 20;

  /// The area of the profile, where "people nearby" are. Null when none is
  /// known yet.
  final Area? area;

  /// The open session, or null when there is none.
  final NowSession? session;

  /// What the last session said. The form starts with it. Before the first
  /// one, the intents are those of the profile.
  final NowChoices choices;

  /// How many requests the person can still send today.
  final int invitationsLeft;
}

/// Says that the person is free, finds others who are, and brings two of
/// them together.
///
/// Failures are thrown as `AppException`, and as not found while WE CAN NOW
/// is switched off. No change is sent twice by itself: a second request or
/// session would be a surprise.
abstract interface class NowRepository {
  /// Fires when the person's own session or one of their requests changed
  /// on the server. It says no more than that, and nothing about other
  /// people's sessions.
  Stream<void> get changes;

  Future<OwnNow> own();

  /// What people can feel like doing, in the backend's order.
  Future<List<Choice>> categories();

  Future<void> start(NowChoices choices);

  /// Hides the session. Its end time does not move.
  Future<void> pause(String sessionId);

  /// Shows a paused session again, or one whose meeting fell through. The
  /// accepted person is told then, and the chat with them stays.
  Future<void> resume(String sessionId);

  /// Makes the session [minutes] long, counted from its start and not from
  /// now, so sending it twice adds nothing twice.
  Future<void> extend(String sessionId, {required int minutes});

  Future<void> end(String sessionId);

  /// People who are free and meant to be seen by this person.
  Future<ListPage<FreePerson>> freePeople({String? cursor});

  /// One of them, or not found when they are not to be seen any more.
  Future<FreePerson> freePerson(String sessionId);

  /// Asks to meet during [sessionId]. The [note] may be empty.
  Future<void> invite(String sessionId, {String note = ''});

  /// Requests that wait or were accepted, the newest first.
  Future<ListPage<NowInvitation>> invitations(
    NowDirection direction, {
    String? cursor,
  });

  /// One of them, or not found when it is over for any reason.
  Future<NowInvitation> invitation(String invitationId);

  /// Hides the session and opens a chat for the two. It does not connect
  /// them.
  Future<void> accept(String invitationId);

  /// The other person is not told.
  Future<void> decline(String invitationId);

  /// Takes back a request the person sent. An accepted one ends the plan,
  /// and the other person is told.
  Future<void> cancel(String invitationId);
}
