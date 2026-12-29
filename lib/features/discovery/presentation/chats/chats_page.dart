import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_actions.dart';
import 'package:we_can/features/discovery/presentation/chat/chat_typing.dart';
import 'package:we_can/features/discovery/presentation/chats/chat_entries.dart';
import 'package:we_can/features/discovery/presentation/chats/chat_list_controller.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/now/now_safety.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list.dart';
import 'package:we_can/features/discovery/presentation/people/people_changes.dart';
import 'package:we_can/features/discovery/presentation/people/widgets/people_problem.dart';
import 'package:we_can/features/discovery/presentation/people/widgets/people_skeleton.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// The Chats tab: everybody the person writes with. What is new leads as
/// portraits; the rest is a plain list.
class ChatsPage extends ConsumerStatefulWidget {
  const ChatsPage({
    required this.onOpen,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends ConsumerState<ChatsPage>
    with ActionRunner, PersonSafety, NowSafety, ChatActions {
  static const _skeletonRows = 6;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(reload()));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  ChatListController get _controller => ref.read(chatListProvider.notifier);

  @override
  void open(HomeDestination destination) => widget.onOpen(destination);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  Future<void> reload() => _controller.refresh();

  @override
  void chatLeft(String conversationId) {}

  @override
  Future<void> chatMuted(String conversationId) =>
      _controller.readAgain(conversationId);

  /// The chat itself stays, closed, and can still be read.
  @override
  void afterBlock(String userId) {
    personLeft(ref, userId);
    super.afterBlock(userId);
  }

  @override
  void close() => unawaited(reload());

  @override
  Widget build(BuildContext context) {
    ref.listen(chatListProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final strings = AppLocalizations.of(context);
    final list = ref.watch(chatListProvider);
    final typists = ref.watch(chatTypingProvider);
    final now = ref.watch(currentTimeProvider);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    ChatLine line(Conversation chat) => ChatLine(
      chat,
      now: now,
      typists: typists[chat.id] ?? const [],
      text: text,
    );
    final fresh = [
      for (final chat in list.value?.items ?? const <Conversation>[])
        if (chat.unread > 0) chat,
    ].take(NewChats.most).toList();
    final hasEarlier =
        fresh.length < (list.value?.items.length ?? 0) ||
        list.value?.nextCursor != null;
    void openChat(Conversation chat) => open(ChatDestination(chat.id));
    void openMenu(Conversation chat) => unawaited(openChatMenu(chat));
    return SafeArea(
      bottom: false,
      child: PagedList<Conversation>(
        top: [
          SliverToBoxAdapter(child: _title(strings)),
          if (fresh.isNotEmpty)
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageInset(child: _heading(strings.chatsNew)),
                  NewChats(
                    lines: [for (final chat in fresh) line(chat)],
                    onOpen: openChat,
                    onMore: openMenu,
                  ),
                  const SizedBox(height: AppSpacing.extraLarge),
                ],
              ),
            ),
        ],
        list: list,
        loading: const PeopleSkeleton(
          face: ChatRow.face,
          rows: _skeletonRows,
          hasFaceFirst: true,
        ),
        problem: (error) => PeopleProblem(
          error: error,
          offline: strings.chatsOffline,
          onRetry: () => ref.invalidate(chatListProvider),
          onFinishProfile: finishProfile,
        ),
        empty: fresh.isNotEmpty ? null : _nobody(strings),
        lead: fresh.isNotEmpty && hasEarlier
            ? _heading(strings.chatsEarlier)
            : null,
        arrange: (all) => [
          for (final chat in all)
            if (!fresh.contains(chat)) chat,
        ],
        itemBuilder: (context, chat, _) => ChatRow(
          key: ValueKey(chat.id),
          line: line(chat),
          onOpen: () => openChat(chat),
          onMore: () => openMenu(chat),
        ),
        onRefresh: _controller.refresh,
        onLoadMore: ({again = false}) => _controller.loadMore(again: again),
        onFinishProfile: finishProfile,
      ),
    );
  }

  Widget _nobody(AppLocalizations strings) => PeopleMessage(
    title: strings.chatsNone,
    message: strings.chatsNoneBody,
    actionLabel: strings.meetLookAtPeople,
    onAction: () => open(const SectionDestination(HomeSection.people)),
    second: (
      label: strings.chatsSeeActivities,
      onTap: () => open(const SectionDestination(HomeSection.activities)),
    ),
  );

  static const _maxTitleScale = 1.2;

  Widget _title(AppLocalizations strings) => PageInset(
    child: Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.medium,
        bottom: AppSpacing.medium,
      ),
      child: Semantics(
        header: true,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxTitleScale,
          child: Text(
            strings.tabChats,
            style: AppTypography.largeTitle.style(
              Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _heading(String words) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.medium),
    child: Semantics(
      header: true,
      child: Text(
        words,
        style: AppTypography.title3.style(AppPanelColors.of(context).secondary),
      ),
    ),
  );
}
