import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/features/discovery/domain/connection.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/people/people_actions.dart';
import 'package:we_can/features/discovery/presentation/people/people_controllers.dart';
import 'package:we_can/features/discovery/presentation/people/widgets/people_problem.dart';
import 'package:we_can/features/discovery/presentation/people/widgets/people_skeleton.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';
import 'package:we_can/features/discovery/presentation/widgets/words_entry.dart';

/// Connection requests that wait: the ones the person received, and the ones
/// they sent. What somebody wrote is the headline.
class ConnectionRequestsPage extends ConsumerStatefulWidget {
  const ConnectionRequestsPage({
    required this.onOpen,
    required this.onLookAtPeople,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onLookAtPeople;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<ConnectionRequestsPage> createState() =>
      _ConnectionRequestsPageState();
}

class _ConnectionRequestsPageState extends ConsumerState<ConnectionRequestsPage>
    with ActionRunner, PersonSafety, PeopleActions {
  var _direction = RequestDirection.received;

  static const _face = 88.0;

  @override
  void open(HomeDestination destination) => widget.onOpen(destination);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  Future<void> reload() async => ref.invalidate(connectionRequestsProvider);

  /// Says it in the words of this page when a request was answered, taken
  /// back or ran out meanwhile.
  @override
  Future<void> explain(AppException refusal) async {
    if (refusal.code != 'request_closed') return super.explain(refusal);
    say(strings.meetClosed);
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    final provider = connectionRequestsProvider(_direction);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final requests = ref.watch(provider);
    final isEmpty =
        requests.value?.items.isEmpty == true &&
        requests.value?.nextCursor == null;
    return PagedListPage<ConnectionRequest>(
      title: strings.nowRequests,
      filters: ChoiceChips<RequestDirection>(
        label: strings.nowRequests,
        options: [
          (RequestDirection.received, strings.nowReceived),
          (RequestDirection.sent, strings.nowSent),
        ],
        chosen: _direction,
        onTap: (direction) => setState(() => _direction = direction),
      ),
      shows: _direction,
      list: requests,
      loading: const PeopleSkeleton(face: _face, rows: 3),
      problem: (error) => PeopleProblem(
        error: error,
        offline: strings.meetOfflineRequests,
        onRetry: reload,
        onFinishProfile: finishProfile,
      ),
      emptyText: null,
      lead: isEmpty ? _nothing() : null,
      itemBuilder: (context, request, _) => _entry(request),
      onBack: widget.onBack,
      onRefresh: () => ref.read(provider.notifier).refresh(),
      onLoadMore: ({again = false}) =>
          ref.read(provider.notifier).loadMore(again: again),
      onFinishProfile: finishProfile,
    );
  }

  Widget _nothing() => switch (_direction) {
    RequestDirection.received => PeopleMessage(
      title: strings.meetNoRequests,
      message: strings.meetNoRequestsBody,
      actionLabel: strings.meetLookAtPeople,
      onAction: widget.onLookAtPeople,
    ),
    RequestDirection.sent => PeopleMessage(
      title: strings.meetNothingWaiting,
      message: strings.meetNothingWaitingBody(ConnectionRequest.waits.inDays),
      actionLabel: strings.meetLookAtPeople,
      onAction: widget.onLookAtPeople,
    ),
  };

  Widget _entry(ConnectionRequest request) {
    final isReceived = _direction == RequestDirection.received;
    final person = request.person;
    final note = request.introduction;
    final hasPage = person.username != null;
    VoidCallback? ready(VoidCallback action) => isBusy ? null : action;
    return WordsEntry(
      key: ValueKey(request.id),
      headline:
          note ?? (isReceived ? strings.meetWouldConnect : strings.meetNoNote),
      isQuiet: note == null,
      isWhole: true,
      name: person.name,
      detail: isReceived ? _left(request) : _sent(request),
      face: LetterFace(
        photo: person.photo?.small,
        name: person.name,
        size: _face,
      ),
      onTap: hasPage
          ? () => open(RefDestination(ItemRef(ItemType.person, person.userId)))
          : null,
      isMoreBeside: true,
      moreLabel: strings.meetMore(person.name),
      onMore: () => openMenu(
        userId: person.userId,
        name: person.name,
        hasProfile: hasPage,
        // Their own words are not the person's to report.
        noteOf: isReceived && note != null ? request.id : null,
      ),
      actions: isReceived
          ? [
              PillButton(
                label: strings.answerAccept,
                onTap: ready(
                  () => accept(
                    requestId: request.id,
                    userId: person.userId,
                    name: person.name,
                    photo: person.photo?.large,
                  ),
                ),
              ),
              PillButton(
                label: strings.meetNoThanks,
                kind: PillKind.quiet,
                onTap: ready(
                  () => decline(
                    requestId: request.id,
                    userId: person.userId,
                    name: person.name,
                  ),
                ),
              ),
            ]
          : [
              PillButton(
                label: strings.meetTakeBack,
                kind: PillKind.quiet,
                onTap: ready(
                  () => takeBack(
                    requestId: request.id,
                    userId: person.userId,
                    name: person.name,
                  ),
                ),
              ),
            ],
    );
  }

  /// "2 days left", or "Last day". Part of a day counts as a whole one.
  String _left(ConnectionRequest request) {
    final left = request.expiresAt.difference(ref.watch(currentTimeProvider));
    final days = (left.inMinutes / Duration.minutesPerDay).ceil();
    return days <= 1 ? strings.meetLastDay : strings.meetDaysLeft(days);
  }

  /// "Sent today", "Sent on Sunday" or "Sent on 20 December".
  String _sent(ConnectionRequest request) {
    final days = ref
        .watch(todayProvider)
        .difference(NepalTime.dayOf(request.sentAt))
        .inDays;
    if (days <= 0) return strings.meetSentToday;
    final locale = Localizations.localeOf(context).toString();
    final format = days < DateTime.daysPerWeek
        ? DateFormat.EEEE(locale)
        : DateFormat('d MMMM', locale);
    return strings.meetSentOn(format.format(NepalTime.of(request.sentAt)));
  }
}
