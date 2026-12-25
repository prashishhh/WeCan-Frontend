import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/features/registration/presentation/start/contact_check.dart';
import 'package:we_can/features/registration/presentation/start/countries.dart';

/// The label, input and error message for the mobile number or the email
/// address. In phone mode a country button sits in front of the field.
///
/// The parent owns the text and the mode, so switching between phone and
/// email keeps what was typed in each.
class ContactField extends StatelessWidget {
  const ContactField({
    required this.usingEmail,
    required this.controller,
    required this.focusNode,
    required this.country,
    required this.onCountryPressed,
    required this.onSubmitted,
    this.error,
    super.key,
  });

  /// Whether the field asks for an email address instead of a phone number.
  final bool usingEmail;
  final TextEditingController controller;
  final FocusNode focusNode;

  /// The country whose dialling code a phone number uses.
  final Country country;
  final VoidCallback onCountryPressed;
  final VoidCallback onSubmitted;

  /// The message shown under the field, if any.
  final String? error;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // White fields stand out on the page's pale grey, like Get Started.
    final fill = scheme.surfaceContainerLowest;

    final field = TextField(
      // A new key per mode resets the keyboard type and autofill hints.
      key: ValueKey(usingEmail),
      controller: controller,
      focusNode: focusNode,
      style: theme.textTheme.bodyLarge,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => onSubmitted(),
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: usingEmail
          ? TextInputType.emailAddress
          : TextInputType.phone,
      autofillHints: usingEmail
          ? const [AutofillHints.email]
          : const [AutofillHints.telephoneNumberNational],
      inputFormatters: usingEmail
          ? [
              FilteringTextInputFormatter.deny(RegExp(r'\s')),
              LengthLimitingTextInputFormatter(ContactCheck.maxEmailLength),
            ]
          : [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-() ]')),
              LengthLimitingTextInputFormatter(20),
            ],
      decoration: InputDecoration(
        fillColor: fill,
        hintText: usingEmail
            ? strings.emailHint
            : ContactCheck.exampleFor(country),
        // The message is drawn below the whole row instead, so the
        // country box and the field always keep the same height.
        error: error == null ? null : const SizedBox.shrink(),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          child: Text(
            usingEmail ? strings.emailLabel : strings.mobileNumberLabel,
            style: theme.textTheme.labelMedium,
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        if (usingEmail)
          field
        else
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CountryButton(
                  country: country,
                  fill: fill,
                  hasError: error != null,
                  onPressed: onCountryPressed,
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(child: field),
              ],
            ),
          ),
        // An error replaces the note about where the code goes.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.small,
            AppSpacing.medium,
            0,
          ),
          child: Text(
            error ??
                (usingEmail ? strings.codeByEmail : strings.codeByWhatsApp),
            style: error == null
                ? theme.textTheme.bodySmall
                : theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ),
      ],
    );
  }
}

/// The flag and dialling code in front of the phone field; opens the
/// country picker. It copies the field's fill and outline so the two read
/// as a pair, and dims while pressed instead of showing a grey highlight.
class _CountryButton extends StatefulWidget {
  const _CountryButton({
    required this.country,
    required this.fill,
    required this.hasError,
    required this.onPressed,
  });

  final Country country;
  final Color fill;
  final bool hasError;
  final VoidCallback onPressed;

  @override
  State<_CountryButton> createState() => _CountryButtonState();
}

class _CountryButtonState extends State<_CountryButton> {
  var _pressed = false;

  void _setPressed(bool value) {
    if (value != _pressed) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final country = widget.country;
    return Semantics(
      button: true,
      label: strings.countryButtonLabel(country.name, country.dialCode),
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _setPressed(true),
          onTapUp: (_) => _setPressed(false),
          onTapCancel: () => _setPressed(false),
          onTap: widget.onPressed,
          child: AnimatedOpacity(
            opacity: _pressed ? .6 : 1,
            duration: AppMotion.fast,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: widget.fill,
                borderRadius: BorderRadius.circular(AppRadius.medium),
                border: Border.all(
                  color: widget.hasError ? scheme.error : scheme.outline,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.smallMedium,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(country.flag, style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: AppSpacing.small),
                    Text(
                      '+${country.dialCode}',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(width: AppSpacing.extraSmall),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
