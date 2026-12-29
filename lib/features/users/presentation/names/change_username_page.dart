import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/widgets/inputs/headline_field.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/confirm_sheet.dart';
import 'package:we_can/features/registration/domain/username_availability.dart';
import 'package:we_can/features/registration/domain/username_rules.dart';
import 'package:we_can/features/users/domain/account_names.dart';
import 'package:we_can/features/users/presentation/names/name_saver.dart';
import 'package:we_can/features/users/presentation/names/names_text.dart';
import 'package:we_can/features/users/presentation/names/username_check.dart';
import 'package:we_can/features/users/presentation/names/widgets/name_question.dart';

/// Changes the name that is the person's alone. It says at once whether a
/// name is free, and asks once more before the change, which holds for a
/// month.
class ChangeUsernamePage extends ConsumerStatefulWidget {
  const ChangeUsernamePage({
    required this.names,
    required this.onClose,
    required this.onSessionEnded,
    super.key,
  });

  final AccountNames names;
  final VoidCallback onClose;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<ChangeUsernamePage> createState() => _ChangeUsernamePageState();
}

class _ChangeUsernamePageState extends ConsumerState<ChangeUsernamePage>
    with NameSaver {
  // The name others see after the team took one away is not theirs.
  late final _username = TextEditingController(
    text: widget.names.needsUsername ? '' : widget.names.username,
  );

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void close() => widget.onClose();

  Future<void> _save() async {
    final strings = AppLocalizations.of(context);
    final username = _username.text;
    final old = widget.names.username;
    final again = ref.read(clockProvider)().add(AccountNames.usernameStays);
    // A name the team took away cannot be kept, so nothing is asked.
    final sure =
        widget.names.needsUsername ||
        await showConfirmSheet(
          context,
          title: strings.namesConfirmTitle(username),
          message: strings.namesConfirmBody(namesDate(again, strings), old),
          confirmLabel: strings.namesConfirmYes,
          cancelLabel: strings.namesKeep(old),
        );
    if (!sure || !mounted) return;
    final refusal = await saveName(
      (names) => names.changeUsername(username),
      done: strings.namesNow(username),
    );
    if (refusal == null || !mounted) return;
    ref
        .read(usernameCheckProvider.notifier)
        .refuse(
          refusal.code == 'username_unavailable'
              ? UsernameAvailability.taken
              : UsernameAvailability.notAllowed,
        );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final check = ref.watch(usernameCheckProvider);
    final canSave = switch (check) {
      UsernameAnswered(:final answer) =>
        answer == UsernameAvailability.available,
      UsernameUnchecked() => true,
      _ => false,
    };
    return NameQuestion(
      label: strings.usernameLabel,
      isBusy: isSaving,
      onClose: widget.onClose,
      onSave: canSave ? _save : null,
      field: HeadlineField(
        controller: _username,
        label: strings.usernameLabel,
        prefix: '@',
        isName: true,
        autofocus: true,
        enabled: !isSaving,
        // One more, so that a name that is too long says so.
        longest: UsernameRules.maxLength + 1,
        capitalization: TextCapitalization.none,
        inputFormatters: [
          TextInputFormatter.withFunction(
            (_, next) => next.copyWith(text: next.text.toLowerCase()),
          ),
          FilteringTextInputFormatter.deny(RegExp(r'\s')),
        ],
        onChanged: () => ref
            .read(usernameCheckProvider.notifier)
            .type(_username.text, current: widget.names.username),
      ),
      hint: _hint(check, strings),
    );
  }

  Widget _hint(UsernameCheck check, AppLocalizations strings) =>
      switch (check) {
        UsernameUnchanged() => AskHint(strings.namesUsernameRule),
        UsernameChecking() => AskHint(strings.usernameChecking),
        UsernamePaused() => AskHint(strings.usernameTooManyChecks),
        UsernameUnchecked(:final error) => AskHint(
          namesFailureText(error, strings),
        ),
        UsernameBreaksRule(:final rule) => AskHint(switch (rule) {
          UsernameRule.tooShort => strings.usernameTooShort,
          UsernameRule.tooLong => strings.usernameTooLong,
          UsernameRule.invalidCharacter => strings.usernameInvalidCharacter,
          UsernameRule.periodAtEdge => strings.usernamePeriodAtEdge,
          UsernameRule.consecutivePeriods => strings.usernameDoublePeriod,
        }, tone: HintTone.bad),
        UsernameAnswered(:final answer) => switch (answer) {
          UsernameAvailability.available => AskHint(
            strings.usernameAvailable(_username.text),
            tone: HintTone.good,
          ),
          UsernameAvailability.taken => AskHint(
            strings.namesTaken,
            tone: HintTone.bad,
          ),
          UsernameAvailability.notAllowed => AskHint(
            strings.usernameNotAllowed,
            tone: HintTone.bad,
          ),
        },
      };
}
