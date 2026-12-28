import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';

/// A photo that fills its box, decoded near the size it is shown so large
/// pictures stay cheap. While it loads, and when it cannot be loaded, the
/// box shows a plain colour.
///
/// Decorative: the card around it says in words what it is about.
class Photo extends StatelessWidget {
  const Photo(
    this.source, {
    this.alignment = Alignment.center,
    this.onFailed,
    super.key,
  });

  /// An HTTPS link, or an asset path in the demo.
  final String source;
  final Alignment alignment;

  /// Called once the picture turns out not to load, see `PhotoOr`.
  final VoidCallback? onFailed;

  static const _step = 200;
  static const _largest = 1600;

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return ColoredBox(
      color: AppPanelColors.of(context).tint,
      child: LayoutBuilder(
        builder: (context, box) {
          final longest = box.biggest.longestSide;
          // Rounded up, so nearly equal boxes share one decoded copy.
          final pixels = longest.isFinite && longest > 0
              ? ((longest * ratio / _step).ceil() * _step).clamp(
                  _step,
                  _largest,
                )
              : _largest;
          final ImageProvider image = source.startsWith('https://')
              ? NetworkImage(source)
              : AssetImage(source);
          return Image(
            image: ResizeImage(
              image,
              width: pixels,
              height: pixels,
              policy: ResizeImagePolicy.fit,
            ),
            fit: BoxFit.cover,
            alignment: alignment,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) {
              final onFailed = this.onFailed;
              if (onFailed != null) {
                // The card cannot change while it is being built.
                WidgetsBinding.instance.addPostFrameCallback((_) => onFailed());
              }
              return const SizedBox.expand();
            },
          );
        },
      ),
    );
  }
}
