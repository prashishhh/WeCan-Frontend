import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/people_filter.dart';
import 'package:we_can/features/discovery/domain/person_profile.dart';

/// What the person says about a card.
enum PersonChoice { connect, notNow }

/// What came of a choice: the two are connected now. Until then nothing is
/// told about the other person, so the answer is null.
typedef NewConnection = ({String connectionId, String conversationId});

/// Finds people who chose to appear in People.
///
/// Failures are thrown as `AppException`. A person who is hidden, blocked or
/// unknown is always `not_found`, and nothing says which of them it is.
abstract interface class PeopleRepository {
  /// Whether people can also be seen one card at a time.
  Future<bool> hasCards();

  /// The whole list, whoever fits best first. Throws `profile_incomplete`
  /// while the person's own profile is not finished.
  Future<ListPage<Person>> people(PeopleFilter filter, {String? cursor});

  /// The next few people without a choice, a request or a connection. A
  /// card leaves with the choice about it, so there are no pages.
  Future<List<Person>> cards(PeopleFilter filter);

  Future<PersonProfile> person(String userId);

  /// Finds somebody by their whole [username], without the "@".
  Future<PersonProfile> byUsername(String username);

  /// Keeps the choice about [userId]. Returns what the two have now when
  /// both want to connect. A `connect` needs a visible profile, or it
  /// throws `profile_hidden`.
  Future<NewConnection?> choose(String userId, PersonChoice choice);

  /// Takes the choice about [userId] back.
  Future<void> undoChoice(String userId);
}
