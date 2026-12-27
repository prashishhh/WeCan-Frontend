import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/inputs/we_can_text_field.dart';
import 'package:we_can/design_system/widgets/layout/step_scaffold.dart';
import 'package:we_can/features/registration/domain/personal_details.dart';
import 'package:we_can/features/registration/presentation/about/about_you_controller.dart';
import 'package:we_can/features/registration/presentation/about/widgets/birth_date_field.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';

/// Step 1 of sign-up: full name, display name and date of birth.
///
/// The full name and birthday stay private; the display name is public.
/// Details saved earlier are filled in when the person comes back.
/// Age is checked on the device before anything is sent, because the
/// server permanently closes a sign-up that declares an age under 18.
class AboutYouScreen extends ConsumerStatefulWidget {
  const AboutYouScreen({
    required this.onBack,
    required this.onSaved,
    required this.onSessionExpired,
    required this.onIneligible,
    super.key,
  });

  /// Leaves sign-up for Get started, to use another number or email.
  final VoidCallback onBack;

  /// Called with the next step the server named, normally `username`.
  final void Function(String nextStep) onSaved;

  /// Called when the registration token expired; sign-up restarts.
  final VoidCallback onSessionExpired;

  /// Called when the server closed the sign-up for age.
  final VoidCallback onIneligible;

  static const step = 1;
  static const totalSteps = 3;

  @override
  ConsumerState<AboutYouScreen> createState() => _AboutYouScreenState();
}

class _AboutYouScreenState extends ConsumerState<AboutYouScreen> {
  final _fullName = TextEditingController();
  final _displayName = TextEditingController();
  final _fullNameFocus = FocusNode();
  final _displayNameFocus = FocusNode();
  DateTime? _birthDate;
  var _pickerOpen = false;

  /// Each field shows its problem only after it was left or submitted.
  final _touched = <String>{};

  AboutYouController get _controller =>
      ref.read(aboutYouControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    // The progress may already be loaded by the step the person came from.
    ref.listenManual(
      registrationProgressProvider,
      (_, next) => _restore(next.value?.details),
      fireImmediately: true,
    );
    for (final (key, node) in [
      ('full', _fullNameFocus),
      ('display', _displayNameFocus),
    ]) {
      node.addListener(() {
        if (node.hasFocus) {
          // Typing closes the wheels so the keyboard has room.
          if (_pickerOpen) setState(() => _pickerOpen = false);
        } else {
          setState(() => _touched.add(key));
        }
      });
    }
  }

  @override
  void dispose() {
    _fullName.dispose();
    _displayName.dispose();
    _fullNameFocus.dispose();
    _displayNameFocus.dispose();
    super.dispose();
  }

  DateTime get _today {
    final now = ref.read(clockProvider)().toUtc();
    return DateTime.utc(now.year, now.month, now.day);
  }

  /// Returns the problem with a name, or null when it is fine.
  static String? _nameProblem(
    AppLocalizations strings,
    String value,
    int maxLength,
  ) {
    final name = value.trim();
    if (name.isEmpty) return strings.nameRequired;
    if (name.characters.length > maxLength) {
      return strings.nameTooLong(maxLength);
    }
    return null;
  }

  bool get _oldEnough {
    final date = _birthDate;
    return date != null && PersonalDetails.isOldEnough(date, _today);
  }

  bool _valid(AppLocalizations strings) =>
      _nameProblem(
            strings,
            _fullName.text,
            PersonalDetails.fullNameMaxLength,
          ) ==
          null &&
      _nameProblem(
            strings,
            _displayName.text,
            PersonalDetails.displayNameMaxLength,
          ) ==
          null &&
      _oldEnough;

  void _onEdited() {
    _controller.clearProblem();
    setState(() {});
  }

  /// Fills in saved [details] unless the person has started typing.
  void _restore(PersonalDetails? details) {
    if (details == null ||
        _fullName.text.isNotEmpty ||
        _displayName.text.isNotEmpty ||
        _birthDate != null) {
      return;
    }
    setState(() {
      _fullName.text = details.fullName;
      _displayName.text = details.displayName;
      _birthDate = details.dateOfBirth;
    });
  }

  void _togglePicker() {
    FocusScope.of(context).unfocus();
    setState(() {
      _pickerOpen = !_pickerOpen;
      // Opening the wheels counts as choosing their starting date.
      if (_pickerOpen && _birthDate == null) _birthDate = _initialDate;
    });
    _controller.clearProblem();
  }

  DateTime get _initialDate => DateTime.utc(_today.year - 25, 1, 1);

  void _save() {
    final strings = AppLocalizations.of(context);
    setState(() => _touched.addAll(['full', 'display', 'date']));
    if (!_valid(strings)) return;
    FocusScope.of(context).unfocus();
    _controller.save(
      PersonalDetails(
        fullName: _fullName.text.trim(),
        displayName: _displayName.text.trim(),
        dateOfBirth: _birthDate!,
      ),
    );
  }

  void _onState(AboutYouState? previous, AboutYouState next) {
    if (identical(previous?.outcome, next.outcome)) return;
    switch (next.outcome) {
      case AboutYouSaved(:final nextStep):
        widget.onSaved(nextStep);
      case AboutYouSessionExpired():
        widget.onSessionExpired();
      case AboutYouIneligible():
        widget.onIneligible();
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(aboutYouControllerProvider, _onState);
    final state = ref.watch(aboutYouControllerProvider);
    final strings = AppLocalizations.of(context);

    String? fieldError(String key, String? problem) =>
        _touched.contains(key) ? problem : null;

    final fullNameError = fieldError(
      'full',
      _nameProblem(strings, _fullName.text, PersonalDetails.fullNameMaxLength),
    );
    final displayNameError =
        state.problem == AboutYouProblem.displayNameNotAllowed
        ? strings.displayNameNotAllowed
        : fieldError(
            'display',
            _nameProblem(
              strings,
              _displayName.text,
              PersonalDetails.displayNameMaxLength,
            ),
          );
    final dateError = _birthDate != null && !_oldEnough
        ? strings.tooYoung
        : fieldError(
            'date',
            _birthDate == null ? strings.birthDateRequired : null,
          );
    final saveProblem = switch (state.problem) {
      AboutYouProblem.invalidInput => strings.aboutYouInvalid,
      AboutYouProblem.tooManyRequests => strings.tooManyAttempts,
      AboutYouProblem.connection => strings.connectionProblem,
      AboutYouProblem.displayNameNotAllowed || null => null,
    };

    return StepScaffold(
      step: AboutYouScreen.step,
      totalSteps: AboutYouScreen.totalSteps,
      stepLabel: strings.stepOf(AboutYouScreen.step, AboutYouScreen.totalSteps),
      title: strings.aboutYouTitle,
      subtitle: strings.aboutYouBody,
      backLabel: strings.backLabel,
      onBack: widget.onBack,
      body: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WeCanTextField(
              label: strings.fullNameLabel,
              hint: strings.fullNameHint,
              helper: strings.fullNameHelper,
              error: fullNameError,
              controller: _fullName,
              focusNode: _fullNameFocus,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
              onChanged: (_) => _onEdited(),
              onSubmitted: (_) => _displayNameFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.mediumLarge),
            WeCanTextField(
              label: strings.displayNameLabel,
              hint: strings.displayNameHint,
              helper: strings.displayNameHelper,
              error: displayNameError,
              controller: _displayName,
              focusNode: _displayNameFocus,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.nickname],
              inputFormatters: [LengthLimitingTextInputFormatter(80)],
              onChanged: (_) => _onEdited(),
              onSubmitted: (_) => _togglePicker(),
            ),
            const SizedBox(height: AppSpacing.mediumLarge),
            BirthDateField(
              label: strings.birthDateLabel,
              hint: strings.birthDateHint,
              value: _birthDate,
              open: _pickerOpen,
              error: dateError,
              firstDate: DateTime.utc(1900),
              lastDate: _today,
              initialDate: _initialDate,
              onToggle: _togglePicker,
              onChanged: (date) {
                _controller.clearProblem();
                setState(
                  () => _birthDate = DateTime.utc(
                    date.year,
                    date.month,
                    date.day,
                  ),
                );
              },
            ),
            if (saveProblem != null) ...[
              const SizedBox(height: AppSpacing.medium),
              Semantics(
                liveRegion: true,
                child: Text(
                  saveProblem,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ],
        ),
      ),
      action: WeCanButton(
        label: strings.continueAction,
        kind: WeCanButtonKind.dark,
        loading: state.saving,
        onPressed: _valid(strings) ? _save : null,
      ),
    );
  }
}
