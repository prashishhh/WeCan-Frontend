import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';

/// A photo that fills its box, decoded near the size it is shown so large
/// pictures stay cheap. While it loads, and when it cannot be loaded, the
/// box shows a plain colour.
///
/// Decorative: the card around it says in words what it is about.
class Photo extends StatelessWidget {
  const Photo(
    this.source, {
    this.preview,
    this.alignment = Alignment.center,
    this.onFailed,
    this.isWhole = false,
    super.key,
  });

  /// An HTTPS link, a `file:` link of a picture that was just chosen on the
  /// phone, or an asset path in the demo.
  final String source;

  /// A smaller copy of the same picture that a card has shown already. It
  /// fills the box at once and [source] fades in over it. Never downloaded
  /// for this: when it is not in memory any more, the plain colour shows.
  final String? preview;
  final Alignment alignment;

  /// Called once the picture turns out not to load, see `PhotoOr`. Not
  /// called while [preview] stands in for it.
  final VoidCallback? onFailed;

  /// Shows all of the picture, with nothing behind it, instead of filling
  /// the box.
  final bool isWhole;

  static const _step = 200;
  static const _largest = 1600;

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return ColoredBox(
      color: isWhole ? Colors.transparent : AppPanelColors.of(context).tint,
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
          final preview = _inMemory(context);
          return Stack(
            fit: StackFit.expand,
            children: [
              if (preview != null) _image(preview),
              _image(
                _sized(source, pixels),
                key: const ValueKey('source'),
                fadesIn: preview != null,
                onError: preview == null ? onFailed : null,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _image(
    ImageProvider provider, {
    Key? key,
    bool fadesIn = false,
    VoidCallback? onError,
  }) => Image(
    key: key,
    image: provider,
    fit: isWhole ? BoxFit.contain : BoxFit.cover,
    alignment: alignment,
    gaplessPlayback: true,
    excludeFromSemantics: true,
    frameBuilder: fadesIn
        ? (_, child, frame, wasInMemory) => wasInMemory
              ? child
              : AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: AppMotion.normal,
                  child: child,
                )
        : null,
    errorBuilder: (_, _, _) {
      if (onError != null) {
        // The card cannot change while it is being built.
        WidgetsBinding.instance.addPostFrameCallback((_) => onError());
      }
      return const SizedBox.expand();
    },
  );

  static ImageProvider _sized(String source, int pixels) => ResizeImage(
    switch (Uri.tryParse(source)) {
      Uri(scheme: 'https') => NetworkImage(source),
      final link? when link.isScheme('file') => FileImage(File.fromUri(link)),
      _ => AssetImage(source),
    },
    width: pixels,
    height: pixels,
    policy: ResizeImagePolicy.fit,
  );

  /// The sharpest copy of [preview] that is already decoded.
  ImageProvider? _inMemory(BuildContext context) {
    final preview = this.preview;
    if (preview == null) return null;
    final configuration = createLocalImageConfiguration(context);
    for (var pixels = _largest; pixels > 0; pixels -= _step) {
      final provider = _sized(preview, pixels);
      var found = false;
      // The key is there at once for every picture shown before.
      provider.obtainKey(configuration).then((key) {
        final status = PaintingBinding.instance.imageCache.statusForKey(key);
        found = !status.pending && (status.live || status.keepAlive);
      });
      if (found) return provider;
    }
    return null;
  }
}
