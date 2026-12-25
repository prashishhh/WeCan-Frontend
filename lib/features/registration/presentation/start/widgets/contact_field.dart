import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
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
        errorText: error,
        errorMaxLines: 2,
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CountryButton(
                country: country,
                fill: fill,
                onPressed: onCountryPressed,
              ),
              const SizedBox(width: AppSpacing.small),
              Expanded(child: field),
            ],
          ),
      ],
    );
  }
}

/// The flag and dialling code in front of the phone field; opens the
/// country picker.
class _CountryButton extends StatelessWidget {
  const _CountryButton({
    required this.country,
    required this.fill,
    required this.onPressed,
  });

  final Country country;
  final Color fill;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: strings.countryButtonLabel(country.name, country.dialCode),
      excludeSemantics: true,
      child: Material(
        color: fill,
        // The same outline as the text field beside it.
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          side: BorderSide(color: theme.colorScheme.outline),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.medium),
          onTap: onPressed,
          child: SizedBox(
            // Matches the text field's height with the theme's padding.
            height: 56,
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
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
