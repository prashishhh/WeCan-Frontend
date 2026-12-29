import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/now_details.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/now_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_safety.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';
import 'package:we_can/features/discovery/presentation/now/request_actions.dart';
import 'package:we_can/features/discovery/presentation/now/requests_controller.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_problem.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// Requests to meet that wait or were accepted: those to the person's own
/// session, and those they sent. A "no" is never shown to anybody.
class RequestsPage extends ConsumerStatefulWidget {
  const RequestsPage({
    required this.onOpenProfile,
    required this.onOpenChat,
    required this.onBack,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  /// Called with the id of the other person.
  final ValueChanged<String> onOpenProfile;

  /// Called with the id of the chat.
  final ValueChanged<String> onOpenChat;
  final VoidCallback onBack;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<RequestsPage> createState() => _RequestsPageState();
}

class _RequestsPageState extends ConsumerState<RequestsPage>
    with ActionRunner, PersonSafety, NowSafety, RequestActions {
  var _direction = NowDirection.received;

  RequestsController get _requests =>
      ref.read(requestsProvider(_direction).notifier);

  /// The list stays after a block.
  @override
  void close() {}

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  void openChat(String conversationId) => widget.onOpenChat(conversationId);

  @override
  void openProfile(String userId) => widget.onOpenProfile(userId);

  @override
  Future<void> reload() => ref.read(nowControllerProvider.notifier).reload();

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(requestsProvider(_direction));
    ref.listen(requestsProvider(_direction), (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final now = ref.watch(currentTimeProvider);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final strings = text.strings;
    final session = ref.watch(
      nowControllerProvider.select((own) => own.value?.own.session),
    );
    final isReceived = _direction == NowDirection.received;
    final hasAny = list.value?.items.any((one) => one.isOpenAt(now)) ?? false;
    return PagedListPage(
      // Each list starts at its own top.
      key: ValueKey(_direction),
      header: PageBar(title: strings.nowRequests, onBack: widget.onBack),
      filters: ChoiceChips(
        label: strings.nowWhichRequests,
        options: [
          (NowDirection.received, strings.nowReceived),
          (NowDirection.sent, strings.nowSent),
        ],
        chosen: _direction,
        onTap: (direction) => setState(() => _direction = direction),
      ),
      lead: isReceived && hasAny && session != null
          ? _ForWhat(details: session.details, text: text)
          : null,
      emptyText: isReceived ? strings.nowReceivedEmpty : strings.nowSentEmpty,
      footer: isReceived
          ? Text(
              strings.nowDeclineHint,
              style: AppTypography.subheadline.style(
                AppPanelColors.of(context).secondary,
              ),
            )
          : null,
      // Requests end together with the session they are for.
      arrange: (requests) => [
        for (final request in requests)
          if (request.isOpenAt(now)) request,
      ],
      list: list,
      problem: (error) => NowProblem(
        error: error,
        onRetry: _requests.refresh,
        onFinishProfile: widget.onFinishProfile,
      ),
      itemBuilder: (context, request, _) => requestEntry(request, now, text),
      onBack: widget.onBack,
      onRefresh: _requests.refresh,
      onLoadMore: _requests.loadMore,
      onFinishProfile: widget.onFinishProfile,
    );
  }
}

/// What the person said themselves, above those who answered it.
class _ForWhat extends StatelessWidget {
  const _ForWhat({required this.details, required this.text});

  final NowDetails details;
  final DiscoveryText text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.large),
    child: Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: text.strings.nowReceivedFor(details.headline(text.strings)),
            style: AppTypography.subheadline
                .withWeight(FontWeight.w600)
                .style(Theme.of(context).colorScheme.onSurface),
          ),
          TextSpan(
            text: '  ${nowForWhat(details, text)}',
            style: AppTypography.subheadline.style(
              AppPanelColors.of(context).secondary,
            ),
          ),
        ],
      ),
    ),
  );
}
