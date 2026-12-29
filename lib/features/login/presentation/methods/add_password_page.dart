import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/account_action.dart';
import 'package:we_can/design_system/widgets/inputs/headline_field.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';
import 'package:we_can/features/registration/domain/password_rules.dart';

/// Adds a password to an account that is only opened with Google or Apple.
class AddPasswordPage extends ConsumerStatefulWidget {
  const AddPasswordPage({
    required this.onConfirmIdentity,
    required this.onClose,
    required this.onSessionEnded,
    super.key,
  });

  final Future<bool> Function() onConfirmIdentity;
  final VoidCallback onClose;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<AddPasswordPage> createState() => _AddPasswordPageState();
}

class _AddPasswordPageState extends ConsumerState<AddPasswordPage>
    with AccountAction {
  final _password = TextEditingController();
  var _isShown = false;

  /// Why the backend did not take the password. Null while it may.
  String? _refusal;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  Future<bool> confirmIdentity() => widget.onConfirmIdentity();

  Future<void> _save() async {
    final strings = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    String? refusal;
    final worked = await run(() async {
      try {
        await ref
            .read(signInMethodsRepositoryProvider)
            .addPassword(_password.text);
      } on AppException catch (error) {
        refusal = switch (error.code) {
          'password_too_short' => strings.passwordAddRule,
          'password_too_long' => strings.passwordTooLong,
          'password_blocked' => strings.passwordTooCommon,
          'password_already_set' => strings.passwordAlreadySet,
          'sign_in_contact_required' => strings.passwordNeedsContact,
          _ => null,
        };
        if (refusal == null) rethrow;
      }
    });
    if (!worked) return;
    if (refusal != null) {
      setState(() => _refusal = refusal);
      return;
    }
    ref.invalidate(signInMethodsProvider);
    say(strings.passwordAdded);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final refusal = _refusal;
    final canSave =
        refusal == null && PasswordRules.hasValidLength(_password.text);
    return PopScope(
      canPop: !isBusy,
      child: AskPage(
        onBack: isBusy ? null : widget.onClose,
        later: (
          label: _isShown ? strings.wordHide : strings.wordShow,
          onTap: () => setState(() => _isShown = !_isShown),
        ),
        buttonLabel: strings.save,
        isBusy: isBusy,
        onDone: canSave ? _save : null,
        children: [
          PageInset(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.extraSmall,
              children: [
                ExcludeSemantics(
                  child: Text(
                    strings.wayAddPassword,
                    style: AppTypography.headline.style(
                      AppPanelColors.of(context).secondary,
                    ),
                  ),
                ),
                HeadlineField(
                  controller: _password,
                  label: strings.passwordLabel,
                  isName: true,
                  isSecret: !_isShown,
                  autofocus: true,
                  enabled: !isBusy,
                  longest: PasswordRules.maxLength,
                  capitalization: TextCapitalization.none,
                  keyboardType: TextInputType.visiblePassword,
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: () => setState(() => _refusal = null),
                ),
                if (refusal == null)
                  AskHint(strings.passwordAddRule)
                else
                  AskHint(refusal, tone: HintTone.bad),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
