import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/design_system/widgets/layout/word_row.dart';

/// The three ways out, from the lightest to the one for good.
class LeavePage extends StatefulWidget {
  const LeavePage({
    required this.onSignOut,
    required this.onBreak,
    required this.onDelete,
    required this.onBack,
    super.key,
  });

  /// Signs out and leaves the page. It works without a connection too.
  final Future<void> Function() onSignOut;
  final VoidCallback onBreak;
  final VoidCallback onDelete;
  final VoidCallback onBack;

  @override
  State<LeavePage> createState() => _LeavePageState();
}

class _LeavePageState extends State<LeavePage> {
  var _isLeaving = false;

  Future<void> _signOut() async {
    final strings = AppLocalizations.of(context);
    final sure = await showConfirmSheet(
      context,
      title: strings.profileSignOutTitle,
      message: strings.profileSignOutBody,
      confirmLabel: strings.signOut,
      cancelLabel: strings.profileStaySignedIn,
    );
    if (!sure || !mounted || _isLeaving) return;
    setState(() => _isLeaving = true);
    try {
      await widget.onSignOut();
    } finally {
      if (mounted) setState(() => _isLeaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AskPage(
      isStep: true,
      onBack: _isLeaving ? null : widget.onBack,
      children: [
        WordRow(
          word: strings.signOut,
          line: strings.leaveSignOutBody,
          onTap: _isLeaving ? null : _signOut,
        ),
        WordRow(
          word: strings.leaveBreak,
          line: strings.leaveBreakBody,
          onTap: _isLeaving ? null : widget.onBreak,
        ),
        WordRow(
          word: strings.leaveDelete,
          line: strings.leaveDeleteBody,
          tone: WordTone.danger,
          onTap: _isLeaving ? null : widget.onDelete,
        ),
      ],
    );
  }
}
