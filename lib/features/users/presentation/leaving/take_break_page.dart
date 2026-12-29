import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/feedback/account_action.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/layout/titled_text.dart';
import 'package:we_can/features/users/presentation/leaving/leaving_text.dart';
import 'package:we_can/features/users/presentation/users_providers.dart';

/// Says what a break does, then starts it.
class TakeBreakPage extends ConsumerStatefulWidget {
  const TakeBreakPage({
    required this.onStarted,
    required this.onConfirmIdentity,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  /// Called once nobody sees the person any more. The session has ended.
  final VoidCallback onStarted;
  final Future<bool> Function() onConfirmIdentity;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<TakeBreakPage> createState() => _TakeBreakPageState();
}

class _TakeBreakPageState extends ConsumerState<TakeBreakPage>
    with AccountAction {
  @override
  void endSession() => widget.onSessionEnded();

  @override
  Future<bool> confirmIdentity() => widget.onConfirmIdentity();

  @override
  String? refusalText(AppException refusal) =>
      leavingRefusal(refusal, AppLocalizations.of(context).breakFailed);

  Future<void> _start() async {
    if (await run(
      () => ref.read(accountLeavingRepositoryProvider).takeBreak(),
    )) {
      widget.onStarted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return PopScope(
      canPop: !isBusy,
      child: AskPage(
        title: strings.leaveBreak,
        isStep: true,
        onBack: isBusy ? null : widget.onBack,
        buttonLabel: strings.leaveBreak,
        isBusy: isBusy,
        onDone: _start,
        children: [
          PageInset(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.large,
              children: [
                for (final (title, body) in [
                  (strings.breakHidden, strings.breakHiddenBody),
                  (strings.breakPlans, strings.breakPlansBody),
                  (strings.breakKeeps, strings.breakKeepsBody),
                ])
                  TitledText(title: title, body: body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
