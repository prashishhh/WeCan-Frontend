import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/widgets/feedback/time_ring.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';

/// A face inside the time that is left.
class NowFace extends StatelessWidget {
  const NowFace({
    required this.photo,
    required this.fraction,
    required this.size,
    this.onPanel = false,
    super.key,
  });

  final String? photo;

  /// 0 is over, 1 is two hours.
  final double fraction;
  final double size;

  /// Whether it stands on the navy panel, or else on the plain page.
  final bool onPanel;

  static const _stroke = 6.0;
  static const _gap = 4.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return TimeRing(
      fraction: fraction,
      size: size,
      stroke: _stroke,
      gap: _gap,
      color: onPanel ? colors.onFeature : Theme.of(context).colorScheme.primary,
      track: onPanel ? colors.featureTrack : colors.card,
      child: Avatar(photo: photo, size: size - 2 * (_stroke + _gap)),
    );
  }
}
