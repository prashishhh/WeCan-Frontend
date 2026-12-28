import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';

/// A rounded panel with words at its lower edge, over a [photo], over a
/// [picture] the app draws itself, or over the navy panel colour. A shade
/// behind the words keeps them readable whatever the photo shows.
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
            if (backdrop != null) Positioned.fill(child: backdrop),
            ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: minHeight,
                minWidth: double.infinity,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(padding, padding, padding, 0),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: top,
                    ),
                  ),
                  if (backdrop == null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        padding,
                        0,
                        padding,
                        padding,
                      ),
                      child: child,
                    )
                  else
                    _Shaded(padding: padding, child: child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The words on their shade. The shade is as tall as the words, so the first
/// line is as readable on a bright photo as the last.
class _Shaded extends StatelessWidget {
  const _Shaded({required this.padding, required this.child});

  final double padding;
  final Widget child;

  /// The part above the words, where the shade fades into the photo.
  static const _fadeHeight = 48.0;

  /// White words keep a contrast of 4.5 to 1 on a white photo from here on.
  static const _firstLine = 0.6;
  static const _lastLine = 0.86;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      _shade(
        context,
        from: 0,
        to: _firstLine,
        child: const SizedBox(height: _fadeHeight),
      ),
      _shade(
        context,
        from: _firstLine,
        to: _lastLine,
        child: Padding(
          padding: EdgeInsets.fromLTRB(padding, 0, padding, padding),
          child: child,
        ),
      ),
    ],
  );

  Widget _shade(
    BuildContext context, {
    required double from,
    required double to,
    required Widget child,
  }) {
    final shade = AppPanelColors.of(context).photoShade;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            shade.withValues(alpha: from),
            shade.withValues(alpha: to),
          ],
        ),
      ),
      child: child,
    );
  }
}
