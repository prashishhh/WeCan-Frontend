import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';

/// A rounded panel with words at its lower edge, over a [photo], over a
/// [picture] the app draws itself, or over the navy panel colour. A shade behind the words keeps them
/// readable whatever the photo shows.
///
/// It grows with its words, so large text is never cut off.
class PhotoPanel extends StatelessWidget {
  const PhotoPanel({
    required this.minHeight,
    required this.child,
    this.photo,
    this.picture,
    this.onPhotoFailed,
    this.top,
    this.padding = 20,
    this.radius = AppRadius.extraLarge,
    super.key,
  });

  final String? photo;

  /// Shown when there is no [photo].
  final Widget? picture;

  /// Called when [photo] does not load, see `PhotoOr`.
  final VoidCallback? onPhotoFailed;
  final double minHeight;
  final double padding;
  final double radius;

  /// Shown at the upper edge.
  final Widget? top;

  /// The words at the lower edge.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final photo = this.photo;
    final backdrop = photo != null
        ? Photo(photo, onFailed: onPhotoFailed)
        : picture;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: backdrop == null ? colors.feature : colors.photoShade,
        child: Stack(
          children: [
            if (backdrop != null) ...[
              Positioned.fill(child: backdrop),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.42, 1],
                      colors: [
                        colors.photoShade.withValues(alpha: 0),
                        colors.photoShade.withValues(alpha: 0.86),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: minHeight,
                minWidth: double.infinity,
              ),
              child: Padding(
                padding: EdgeInsets.all(padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [top ?? const SizedBox.shrink(), child],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
