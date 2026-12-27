import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/step_scaffold.dart';
import 'package:we_can/features/registration/domain/username_rules.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/registration/presentation/username/choose_username_controller.dart';
import 'package:we_can/features/registration/presentation/username/widgets/suggestion_chips.dart';
import 'package:we_can/features/registration/presentation/username/widgets/username_field.dart';
import 'package:we_can/features/registration/presentation/username/widgets/username_status_line.dart';

/// Step 2 of sign-up: picks the public @username.
///
/// The name is checked on the device first and then with the server as
/// typing pauses. Continue is enabled only while the shown name is
/// confirmed available. Navigation is left to the callbacks.
class ChooseUsernameScreen extends ConsumerStatefulWidget {
  const ChooseUsernameScreen({
    required this.onBack,
    required this.onSaved,
    required this.onStepRequired,
    required this.onSessionExpired,
    super.key,
  });

  final VoidCallback onBack;

  /// Called with the next step the server named, normally `consents`.
  final void Function(String nextStep) onSaved;

  /// Called when the server needs personal details first.
  final VoidCallback onStepRequired;

  /// Called when the registration token expired; sign-up restarts.
  final VoidCallback onSessionExpired;

  /// Where this step sits in the sign-up flow.
  static const step = 2;
  static const totalSteps = 3;

  @override
  ConsumerState<ChooseUsernameScreen> createState() =>
      _ChooseUsernameScreenState();
}

class _ChooseUsernameScreenState extends ConsumerState<ChooseUsernameScreen> {
  final _username = TextEditingController();

  ChooseUsernameController get _controller =>
      ref.read(chooseUsernameControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    // The progress may already be loaded by the step the person came from.
    ref.listenManual(registrationProgressProvider, (_, next) {
      final saved = next.value?.username;
      if (saved != null) Future.microtask(() => _restore(saved));
    }, fireImmediately: true);
  }

  /// Fills in a name saved earlier, unless the person has started typing,
  /// and checks it again.
  void _restore(String saved) {
    if (mounted && _username.text.isEmpty) _pick(saved);
  }

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  void _pick(String name) {
    _username.value = TextEditingValue(
      text: name,
      selection: TextSelection.collapsed(offset: name.length),
    );
    _controller.updateUsername(name);
  }

  void _onState(ChooseUsernameState? previous, ChooseUsernameState next) {
    if (previous?.outcome == next.outcome) return;
    switch (next.outcome) {
      case ChooseUsernameOutcome.saved:
        widget.onSaved(next.nextStep ?? 'consents');
      case ChooseUsernameOutcome.stepRequired:
        widget.onStepRequired();
      case ChooseUsernameOutcome.sessionExpired:
        widget.onSessionExpired();
      case null:
        break;
    }
  }

  static String _ruleText(AppLocalizations strings, UsernameRule? rule) =>
      switch (rule) {
        UsernameRule.tooShort || null => strings.usernameTooShort,
        UsernameRule.tooLong => strings.usernameTooLong,
        UsernameRule.invalidCharacter => strings.usernameInvalidCharacter,
        UsernameRule.periodAtEdge => strings.usernamePeriodAtEdge,
        UsernameRule.consecutivePeriods => strings.usernameDoublePeriod,
      };

  /// The message under the field and its tone.
  static (String?, StatusTone) _status(
    AppLocalizations strings,
    ChooseUsernameState state,
  ) {
    switch (state.saveProblem) {
      case UsernameStatus.tooManyChecks:
        return (strings.usernameTooManyChecks, StatusTone.error);
      case UsernameStatus.connection:
        return (strings.connectionProblem, StatusTone.error);
      default:
        break;
    }
    return switch (state.status) {
      UsernameStatus.empty => (null, StatusTone.neutral),
      UsernameStatus.brokenRule => (
        _ruleText(strings, state.rule),
        StatusTone.error,
      ),
      UsernameStatus.checking => (
        strings.usernameChecking,
        StatusTone.checking,
      ),
      UsernameStatus.available => (
        strings.usernameAvailable(state.username),
        StatusTone.success,
      ),
      UsernameStatus.taken => (strings.usernameTaken, StatusTone.error),
      UsernameStatus.justTaken => (strings.usernameJustTaken, StatusTone.error),
      UsernameStatus.notAllowed => (
        strings.usernameNotAllowed,
        StatusTone.error,
      ),
      UsernameStatus.tooManyChecks => (
        strings.usernameTooManyChecks,
        StatusTone.error,
      ),
      UsernameStatus.connection => (
        strings.connectionProblem,
        StatusTone.error,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(chooseUsernameControllerProvider, _onState);
    final state = ref.watch(chooseUsernameControllerProvider);
    final strings = AppLocalizations.of(context);
    final (message, tone) = _status(strings, state);

    return StepScaffold(
      step: ChooseUsernameScreen.step,
      totalSteps: ChooseUsernameScreen.totalSteps,
      stepLabel: strings.stepOf(
        ChooseUsernameScreen.step,
        ChooseUsernameScreen.totalSteps,
      ),
      title: strings.usernameTitle,
      subtitle: strings.usernameBody,
      backLabel: strings.backLabel,
      onBack: widget.onBack,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UsernameField(
            controller: _username,
            label: strings.usernameLabel,
            hint: strings.usernameHint,
            hasError: tone == StatusTone.error,
            onChanged: _controller.updateUsername,
            onSubmitted: _controller.save,
          ),
          const SizedBox(height: AppSpacing.small),
          UsernameStatusLine(text: message, tone: tone),
          if (state.suggestions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.large),
            SuggestionChips(
              title: strings.usernameSuggestions,
              suggestions: state.suggestions,
              onSelected: _pick,
            ),
          ],
        ],
      ),
      action: WeCanButton(
        label: strings.continueAction,
        kind: WeCanButtonKind.dark,
        loading: state.saving,
        onPressed: state.canContinue ? _controller.save : null,
      ),
    );
  }
}
