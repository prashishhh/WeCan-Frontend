import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';

/// Darkens the upper part of a picture a little, so that the clock of the
/// phone stays readable on a bright one.
class TopShade extends StatelessWidget {
  const TopShade({required this.child, super.key});

  final Widget child;

  static const _strength = 0.45;

  @override
  Widget build(BuildContext context) {
    final shade = AppPanelColors.of(context).photoShade;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.center,
          colors: [
            shade.withValues(alpha: _strength),
            shade.withValues(alpha: 0),
          ],
        ),
      ),
      child: child,
    );
  }
}
