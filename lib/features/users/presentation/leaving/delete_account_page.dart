import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/account_action.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/link_row.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/layout/titled_text.dart';
import 'package:we_can/features/users/domain/account_deletion.dart';
import 'package:we_can/features/users/presentation/leaving/leaving_text.dart';
import 'package:we_can/features/users/presentation/names/names_text.dart';
import 'package:we_can/features/users/presentation/users_providers.dart';

/// Says what goes and when, then asks once more and deletes the account.
class DeleteAccountPage extends ConsumerStatefulWidget {
  const DeleteAccountPage({
    required this.onDeleted,
    required this.onBreak,
    required this.onConfirmIdentity,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  /// Called with the person's name, if it is known, to say goodbye. The
  /// session has ended.
  final void Function(AccountDeletion deletion, String? name) onDeleted;
  final VoidCallback onBreak;
  final Future<bool> Function() onConfirmIdentity;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends ConsumerState<DeleteAccountPage>
    with AccountAction {
  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  Future<bool> confirmIdentity() => widget.onConfirmIdentity();

  @override
  String? refusalText(AppException refusal) =>
      leavingRefusal(refusal, _strings.deleteFailed);

  /// When everything would be gone if the person deleted it now.
  String get _date =>
      namesDate(ref.read(clockProvider)().add(AccountDeletion.wait), _strings);

  Future<void> _delete() async {
    final sure = await showConfirmSheet(
      context,
      title: _strings.deleteSure,
      message: _strings.deleteSureBody(_date),
      confirmLabel: _strings.deleteAction,
      cancelLabel: _strings.deleteNo,
      isDanger: true,
    );
    if (!sure || !mounted) return;
    final name = ref.read(accountNamesProvider).value?.displayName;
    AccountDeletion? deletion;
    final worked = await run(
      () async => deletion = await ref
          .read(accountLeavingRepositoryProvider)
          .deleteAccount(),
    );
    if (worked) widget.onDeleted(deletion!, name);
  }

  void _showKept() => unawaited(
    showAppSheet<void>(
      context,
      builder: (context) => SheetBody(
        title: _strings.deleteKeep,
        message: _strings.deleteKeepBody,
        children: [
          WeCanButton(
            label: _strings.close,
            kind: WeCanButtonKind.tonal,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final strings = _strings;
    // Read ahead, because nothing can be read once the account is gone.
    ref.watch(accountNamesProvider);
    return PopScope(
      canPop: !isBusy,
      child: AskPage(
        title: strings.leaveDelete,
        isStep: true,
        onBack: isBusy ? null : widget.onBack,
        buttonLabel: strings.deleteAction,
        isDanger: true,
        isBusy: isBusy,
        onDone: _delete,
        second: isBusy
            ? null
            : (label: strings.deleteBreakInstead, onTap: widget.onBreak),
        children: [
          PageInset(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.large,
              children: [
                for (final (title, body) in [
                  (strings.deleteToday, strings.deleteTodayBody),
                  (strings.deleteOn(_date), strings.deleteOnBody),
                  (strings.deleteUntil, strings.deleteUntilBody),
                ])
                  TitledText(title: title, body: body),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.medium),
          LinkRow(label: strings.deleteKeep, onTap: _showKept),
        ],
      ),
    );
  }
}
