import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';

/// "Continue with Apple" or "Continue with Google", with the provider's own
/// logo artwork on a white button, as on the backend's sign-in page.
///
/// Neither logo may be recoloured, redrawn or cropped.
class ProviderButton extends StatelessWidget {
  const ProviderButton(this.provider, {required this.onPressed, super.key});

  final IdentityProvider provider;
  final VoidCallback onPressed;

  /// Apple's artwork is as tall as the button inside its border, and its
  /// empty margins belong to it.
  static const _appleSize = Size(35, 50);
  static const _googleSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return switch (provider) {
      IdentityProvider.apple => WeCanButton(
        label: strings.continueWithApple,
        kind: WeCanButtonKind.provider,
        iconGap: 0,
        icon: SvgPicture.asset(
          'assets/icons/apple.svg',
          width: _appleSize.width,
          height: _appleSize.height,
        ),
        onPressed: onPressed,
      ),
      IdentityProvider.google => WeCanButton(
        label: strings.continueWithGoogle,
        kind: WeCanButtonKind.provider,

        // A bitmap from Google's own file: its gradient uses blurs that the
        // SVG renderer cannot draw.
        icon: Image.asset(
          'assets/icons/google.png',
          width: _googleSize,
          height: _googleSize,
        ),
        onPressed: onPressed,
      ),
    };
  }
}
