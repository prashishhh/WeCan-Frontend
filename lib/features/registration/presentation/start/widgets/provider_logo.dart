import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/features/registration/domain/identity_provider.dart';

/// Draws a sign-in provider's official logo at 20 logical pixels.
///
/// Google's "G" keeps its four brand colours, as Google's guidelines
/// require. Apple's logo takes the label colour, so it is black in light
/// mode and white in dark mode, as Apple's guidelines require.
class ProviderLogo extends StatelessWidget {
  const ProviderLogo(this.provider, {super.key});

  final IdentityProvider provider;

  static const _size = 20.0;

  @override
  Widget build(BuildContext context) {
    return switch (provider) {
      IdentityProvider.google => SvgPicture.asset(
        'assets/icons/google.svg',
        width: _size,
        height: _size,
      ),
      IdentityProvider.apple => SvgPicture.asset(
        'assets/icons/apple.svg',
        width: _size,
        height: _size,
        colorFilter: ColorFilter.mode(
          Theme.of(context).colorScheme.onSurface,
          BlendMode.srcIn,
        ),
      ),
    };
  }
}
