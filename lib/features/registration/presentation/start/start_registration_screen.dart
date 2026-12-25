import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/brand/we_can_wordmark.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/or_divider.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';
import 'package:we_can/features/registration/domain/registration_channel.dart';
import 'package:we_can/features/registration/presentation/start/contact_check.dart';
import 'package:we_can/features/registration/presentation/start/countries.dart';
import 'package:we_can/features/registration/presentation/start/widgets/contact_field.dart';
import 'package:we_can/features/registration/presentation/start/widgets/country_picker_sheet.dart';
import 'package:we_can/features/registration/presentation/start/widgets/legal_notice.dart';
import 'package:we_can/features/registration/presentation/start/widgets/provider_logo.dart';

/// Starts a new account with a mobile number or an email address, or sends
/// people with an account to sign in.
///
/// It never asks for a password: sign-in and password reset happen on the
/// backend's own web page, and new accounts set a password after the
/// verification code. The screen only collects and checks input; the
/// callbacks do the work, so this widget makes no network calls.
/// [StartRegistrationPage] connects it to the registration API.
class StartRegistrationScreen extends StatefulWidget {
  const StartRegistrationScreen({
    required this.onCreateAccount,
    required this.onSignIn,
    required this.onProvider,
    this.sending = false,
    this.sendError,
    this.onInputChanged,
    super.key,
  });

  /// Shows a spinner on Create account while the code is being sent.
  final bool sending;

  /// Why sending the code failed, shown under the field.
  final String? sendError;

  /// Called when the number, email, country or mode changes, so an old
  /// send error can be cleared.
  final VoidCallback? onInputChanged;

  /// Called with a checked destination (E.164 phone or email) and the
  /// channel its code goes to.
  final void Function(String destination, RegistrationChannel channel)
  onCreateAccount;

  /// Called with whatever was typed, as a hint for the sign-in page; it may
  /// be empty. A valid phone number is passed in E.164 form.
  final void Function(String loginHint) onSignIn;

  /// Called when "Continue with Apple" or "Continue with Google" is tapped.
  final void Function(IdentityProvider provider) onProvider;

  /// Largest width of the content, for tablets and landscape.
  static const _maxContentWidth = 420.0;

  @override
  State<StartRegistrationScreen> createState() =>
      _StartRegistrationScreenState();
}

class _StartRegistrationScreenState extends State<StartRegistrationScreen> {
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _focus = FocusNode();
  var _country = nepal;
  var _usingEmail = false;

  /// Errors wait until the person leaves the field or submits, so they are
  /// not told off while still typing.
  var _showErrors = false;

  TextEditingController get _input => _usingEmail ? _email : _phone;

  ContactCheck get _check => _usingEmail
      ? ContactCheck.email(_email.text)
      : ContactCheck.phone(_phone.text, _country);

  @override
  void initState() {
    super.initState();
    _phone.addListener(_onTextChanged);
    _email.addListener(_onTextChanged);
    _focus.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _phone.dispose();
    _email.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    widget.onInputChanged?.call();
    setState(() {});
  }

  void _onFocusChanged() {
    if (!_focus.hasFocus && _input.text.trim().isNotEmpty) {
      setState(() => _showErrors = true);
    }
  }

  void _toggleMode() {
    setState(() {
      _usingEmail = !_usingEmail;
      _showErrors = false;
    });
    widget.onInputChanged?.call();
    _focus.requestFocus();
  }

  Future<void> _pickCountry() async {
    final picked = await showCountryPicker(context, selected: _country);
    if (picked == null || !mounted) return;
    setState(() => _country = picked);
    widget.onInputChanged?.call();
  }

  void _createAccount() {
    if (widget.sending) return;
    final check = _check;
    if (!check.isValid) {
      setState(() => _showErrors = true);
      return;
    }
    _focus.unfocus();
    widget.onCreateAccount(
      check.destination!,
      _usingEmail ? RegistrationChannel.email : RegistrationChannel.whatsApp,
    );
  }

  void _signIn() {
    final check = _check;
    widget.onSignIn(check.destination ?? _input.text.trim());
  }

  String? _errorText(AppLocalizations strings, ContactCheck check) {
    if (widget.sendError case final error?) return error;
    if (!_showErrors) return null;
    return switch (check.problem) {
      ContactProblem.invalidPhone => strings.phoneInvalid(_country.name),
      ContactProblem.invalidEmail => strings.emailInvalid,
      ContactProblem.empty || null => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final check = _check;
    final shortScreen = MediaQuery.sizeOf(context).height < 700;

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainer,
      body: GestureDetector(
        // Tapping outside the field closes the keyboard, as on iPhone.
        onTap: _focus.unfocus,
        behavior: HitTestBehavior.translucent,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, viewport) => SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenEdge,
                AppSpacing.large,
                AppSpacing.screenEdge,
                AppSpacing.medium,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: StartRegistrationScreen._maxContentWidth,
                    // At least the screen's height, so the small print can
                    // rest on the bottom edge; taller content scrolls.
                    minHeight: math.max(
                      0,
                      viewport.maxHeight - AppSpacing.large - AppSpacing.medium,
                    ),
                  ),
                  child: Column(
                    // An empty top, the form and the small print, spread out
                    // so the form sits mid-screen and the small print at the
                    // bottom.
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox.shrink(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // The title ends in the animated wordmark instead of a
                          // logo above it, so the brand appears once. Screen
                          // readers hear the whole title as one heading.
                          Semantics(
                            header: true,
                            label: strings.startTitle,
                            excludeSemantics: true,
                            child: Column(
                              children: [
                                Text(
                                  strings.startTitleLead,
                                  style: theme.textTheme.headlineMedium,
                                  textAlign: TextAlign.center,
                                ),
                                WeCanWordmark(
                                  width: shortScreen ? 170 : 200,
                                  semanticLabel: strings.appName,
                                  idle: true,
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: shortScreen
                                ? AppSpacing.large
                                : AppSpacing.extraLarge,
                          ),
                          AutofillGroup(
                            child: ContactField(
                              usingEmail: _usingEmail,
                              controller: _input,
                              focusNode: _focus,
                              country: _country,
                              onCountryPressed: _pickCountry,
                              onSubmitted: _createAccount,
                              error: _errorText(strings, check),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            // No side padding, so the link's text starts on
                            // the same edge as the field and the note.
                            child: TextButtonTheme(
                              data: TextButtonThemeData(
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                ).merge(theme.textButtonTheme.style),
                              ),
                              child: WeCanButton(
                                label: _usingEmail
                                    ? strings.usePhoneInstead
                                    : strings.useEmailInstead,
                                kind: WeCanButtonKind.text,
                                onPressed: _toggleMode,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.small),
                          WeCanButton(
                            label: strings.createAccount,
                            kind: WeCanButtonKind.dark,
                            loading: widget.sending,
                            onPressed: check.isValid ? _createAccount : null,
                          ),
                          const SizedBox(height: AppSpacing.small),
                          WeCanButton(
                            label: strings.signInPrompt,
                            kind: WeCanButtonKind.text,
                            onPressed: _signIn,
                          ),
                          const SizedBox(height: AppSpacing.medium),
                          OrDivider(label: strings.orDivider),
                          const SizedBox(height: AppSpacing.mediumLarge),
                          WeCanButton(
                            label: strings.continueWithApple,
                            kind: WeCanButtonKind.tonal,
                            icon: const ProviderLogo(IdentityProvider.apple),
                            onPressed: () =>
                                widget.onProvider(IdentityProvider.apple),
                          ),
                          const SizedBox(height: AppSpacing.smallMedium),
                          WeCanButton(
                            label: strings.continueWithGoogle,
                            kind: WeCanButtonKind.tonal,
                            icon: const ProviderLogo(IdentityProvider.google),
                            onPressed: () =>
                                widget.onProvider(IdentityProvider.google),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(
                          top: AppSpacing.extraLarge,
                        ),
                        child: const LegalNotice(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
