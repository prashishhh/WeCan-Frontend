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
  });

  /// Where "people nearby" are. Null when no area is known yet.
  final Area? area;

  /// The open session, or null when there is none.
  final NowSession? session;

  /// What the open session says, or what the last one said. The form starts
  /// with it.
  final NowChoices choices;
}

/// Says that the person is free, finds others who are, and brings two of
/// them together.
///
/// Failures are thrown as `AppException`. No change is sent twice by
/// itself: a second invitation or session would be a surprise. The backend
/// also asks what a person is looking for; an implementation takes that
/// from their profile, so no screen asks again.
abstract interface class NowRepository {
  Future<OwnNow> own();

  /// What people can feel like doing, in the backend's order.
  Future<List<Choice>> categories();

  Future<void> start(NowChoices choices);

  /// Hides the session. Its end time does not move.
  Future<void> pause(String sessionId);

  /// Shows a paused session again, or one whose meeting fell through.
  Future<void> resume(String sessionId);
  Future<void> end(String sessionId);

  /// People who are free and meant to be seen by this person.
  Future<ListPage<FreePerson>> freePeople({String? cursor});

  /// Asks to meet during [sessionId].
  Future<void> invite(String sessionId);

  /// Invitations to the person's own session that wait for an answer.
  Future<ListPage<NowInvitation>> invitations({String? cursor});

  /// Hides the session and opens a chat for the two. It does not connect
  /// them.
  Future<void> accept(String invitationId);

  /// The other person is not told.
  Future<void> decline(String invitationId);
}
