import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// Somebody who applied for the person's own opportunity.
final class Applicant {
  const Applicant({
    required this.applicationId,
    required this.person,
    required this.status,
    required this.introduction,
    required this.appliedAt,
    this.conversationId,
  });

  final String applicationId;
  final PlanPerson person;
  final ApplicationStatus status;

  /// Null when the team took it away after a report.
  final String? introduction;
  final DateTime appliedAt;

  /// The chat of the two, once the person said yes.
  final String? conversationId;
}

/// Makes the person's own opportunities and answers the people who apply.
///
/// Failures are thrown as `AppException` with the backend's code, and with
/// the name of the field for a value it refused.
abstract interface class OpportunityPublisher {
  /// Saves [form] as a draft that only the person sees, and returns its id.
  /// Sending it twice makes two, see [saveOpportunity].
  Future<String> create(OpportunityForm form);

  /// Saves every answer of [form] in [id]. Returns whether the team looks at
  /// a part of it first, while others see the old version.
  Future<bool> update(String id, OpportunityForm form);

  /// The answers of the person's own opportunity [id], so that they can
  /// change them. A change the team is still looking at is among them.
  Future<OpportunityForm> answers(String id);

  /// The ids of the person's drafts whose title is [title].
  Future<List<String>> draftsTitled(String title);

  /// Sends it to the team, who look at it before others see it.
  Future<void> publish(String id);

  /// Closes it for good, or throws a draft away. People who applied can
  /// still be answered for [OpportunityLimits.answerDays] days.
  Future<void> close(String id);

  /// One page of the people whose application has [status], the newest first.
  Future<ListPage<Applicant>> applicants(
    String opportunityId,
    ApplicationStatus status, {
    String? cursor,
  });

  /// Says yes and returns the chat of the two. Several people can be
  /// accepted.
  Future<String> accept(String opportunityId, String applicationId);

  /// Says no. They cannot apply for this one again.
  Future<void> decline(String opportunityId, String applicationId);
}

/// Saves [form], and makes a draft of it when there is none yet. Returns the
/// form with the id of its draft.
///
/// The backend cannot tell a repeated request from a new one, and an answer
/// can get lost on the way. [onSending] therefore hears about the form before
/// it is sent. The next try then looks for a draft with the same words, and
/// goes on with that one instead of making a second.
Future<OpportunityForm> saveOpportunity(
  OpportunityPublisher publisher,
  OpportunityForm form, {
  required void Function(OpportunityForm form) onSending,
}) async {
  var id = form.savedId;
  if (id == null && form.wasSent) {
    id = await _lostDraft(publisher, form);
    if (id != null) {
      await publisher.update(id, form);
      return form.saved(id);
    }
  }
  if (id != null) {
    if (form.isChanged) await publisher.update(id, form);
    return form.saved(id);
  }
  onSending(form.sent());
  return form.saved(await publisher.create(form));
}

Future<String?> _lostDraft(
  OpportunityPublisher publisher,
  OpportunityForm form,
) async {
  for (final id in await publisher.draftsTitled(form.title.trim())) {
    final draft = await publisher.answers(id);
    if (draft.description.trim() == form.description.trim()) return id;
  }
  return null;
}
