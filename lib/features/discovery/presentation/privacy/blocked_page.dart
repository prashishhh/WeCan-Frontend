import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/blocked_person.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_list_page.dart';
import 'package:we_can/features/discovery/presentation/privacy/blocked_controller.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// Everybody the person blocked, with the way to take it back.
class BlockedPage extends ConsumerStatefulWidget {
  const BlockedPage({
    required this.onBack,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<BlockedPage> createState() => _BlockedPageState();
}

class _BlockedPageState extends ConsumerState<BlockedPage> with ActionRunner {
  BlockedPeopleController get _controller =>
      ref.read(blockedPeopleProvider.notifier);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  Future<void> reload() => _controller.refresh();

  Future<void> _unblock(BlockedPerson person) async {
    final strings = AppLocalizations.of(context);
    final sure = await showConfirmSheet(
      context,
      title: strings.blockedUnblockTitle(person.displayName),
      message: strings.blockedUnblockBody,
      confirmLabel: strings.blockedUnblock,
      cancelLabel: strings.blockedKeep,
    );
    if (!sure || !mounted) return;
    if (await run(() => _controller.unblock(person))) {
      say(strings.blockedDone(person.displayName));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    ref.listen(blockedPeopleProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final list = ref.watch(blockedPeopleProvider);
    final loaded = list.value;
    if (loaded != null && loaded.items.isEmpty && loaded.nextCursor == null) {
      return AskPage(
        isStep: true,
        onBack: widget.onBack,
        children: [
          const SizedBox(height: AppSpacing.huge),
          PageInset(
            child: PageMessage(
              title: strings.blockedEmpty,
              message: strings.blockedEmptyBody,
            ),
          ),
        ],
      );
    }
    return PagedListPage<BlockedPerson>(
      title: strings.blockedTitle,
      subtitle: Text(
        strings.blockedLine,
        style: AppTypography.callout.style(
          AppPanelColors.of(context).secondary,
        ),
      ),
      emptyText: null,
      list: list,
      itemBuilder: (context, person, _) => _Row(
        key: ValueKey(person.userId),
        person: person,
        onUnblock: isBusy ? null : () => _unblock(person),
      ),
      onBack: widget.onBack,
      onRefresh: _controller.refresh,
      onLoadMore: ({again = false}) => _controller.loadMore(again: again),
      onFinishProfile: widget.onFinishProfile,
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.person, required this.onUnblock, super.key});

  final BlockedPerson person;
  final VoidCallback? onUnblock;

  static const _face = 56.0;
  static const _maxScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final name = person.displayName;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxScale,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.smallMedium),
        child: Row(
          spacing: AppSpacing.smallMedium,
          children: [
            LetterFace(photo: null, name: name, size: _face),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTypography.title3.style(
                        Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      strings.profileAt(person.username),
                      style: AppTypography.subheadline.style(
                        AppPanelColors.of(context).secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            PillButton(
              label: strings.blockedUnblock,
              semanticLabel: strings.blockedUnblockTitle(name),
              kind: PillKind.quiet,
              onTap: onUnblock,
            ),
          ],
        ),
      ),
    );
  }
}
