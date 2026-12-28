import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/widgets/feedback/time_ring.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_layout.dart';

/// A large round photo inside the time that is left.
class NowPersonRing extends StatelessWidget {
  const NowPersonRing({required this.photo, required this.fraction, super.key});

  final PhotoLinks? photo;

  /// 0 is over, 1 is two hours.
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return TimeRing(
      fraction: fraction,
      size: NowLayout.ringSize(context),
      color: colors.onFeature,
      track: colors.featureTrack,
      child: LayoutBuilder(
        builder: (context, box) =>
            Avatar(photo: photo?.large, size: box.biggest.shortestSide),
      ),
    );
  }
}
