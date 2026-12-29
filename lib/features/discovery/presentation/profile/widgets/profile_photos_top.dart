import 'package:flutter/gestures.dart' show Drag;
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/top_shade.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// The person's photos behind the top of a page, one at a time.
class ProfilePhotos extends StatelessWidget {
  const ProfilePhotos({
    required this.photos,
    required this.controller,
    super.key,
  });

  final List<PhotoLinks> photos;
  final PageController controller;

  @override
  Widget build(BuildContext context) => TopShade(
    child: ExcludeSemantics(
      child: PageView.builder(
        controller: controller,
        itemCount: photos.length,
        itemBuilder: (context, index) => Photo(
          photos[index].large,
          preview: photos[index].small,
          // A face is mostly in the upper part.
          alignment: _faces,
        ),
      ),
    ),
  );

  static const _faces = Alignment(0, -0.6);
}

/// The empty space above the sheet, where [ProfilePhotos] shows. The sheet
/// lies over the photos, so a swipe is caught here and handed on to them.
/// Bars say which one it is, when there are several.
class PhotoWindow extends StatefulWidget {
  const PhotoWindow({
    required this.height,
    required this.count,
    required this.controller,
    this.label,
    this.onTap,
    super.key,
  });

  final double height;
  final int count;
  final PageController controller;

  /// Whose photos they are, for screen readers. Null for the person's own.
  final String? label;

  /// Opens them full size.
  final VoidCallback? onTap;

  @override
  State<PhotoWindow> createState() => _PhotoWindowState();
}

class _PhotoWindowState extends State<PhotoWindow> {
  Drag? _drag;

  static const _bar = Size(34, 4);
  static const _faint = 0.45;

  @override
  void dispose() {
    _drag?.cancel();
    super.dispose();
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.count) return;
    if (AppMotion.reduced(context)) {
      widget.controller.jumpToPage(index);
    } else {
      widget.controller.animateToPage(
        index,
        duration: AppMotion.normal,
        curve: Curves.easeOut,
      );
    }
  }

  int get _shown => widget.controller.hasClients
      ? (widget.controller.page ?? 0).round().clamp(0, widget.count - 1)
      : 0;

  @override
  Widget build(BuildContext context) {
    final count = widget.count;
    final strings = AppLocalizations.of(context);
    final onTap = widget.onTap;
    if (count < 2) {
      final window = SizedBox(height: widget.height, width: double.infinity);
      return onTap == null
          ? window
          : Semantics(
              label: widget.label ?? strings.photosTitle,
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: window,
              ),
            );
    }
    final white = AppPanelColors.of(context).onFeature;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final shown = _shown;
        return Semantics(
          label: widget.label ?? strings.photosTitle,
          onTap: onTap,
          value: strings.profilePhotoOf(shown + 1, count),
          increasedValue: shown + 1 < count
              ? strings.profilePhotoOf(shown + 2, count)
              : null,
          decreasedValue: shown > 0
              ? strings.profilePhotoOf(shown, count)
              : null,
          onIncrease: shown + 1 < count ? () => _goTo(shown + 1) : null,
          onDecrease: shown > 0 ? () => _goTo(shown - 1) : null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: onTap,
            onHorizontalDragStart: (start) => _drag = widget.controller.position
                .drag(start, () => _drag = null),
            onHorizontalDragUpdate: (moved) => _drag?.update(moved),
            onHorizontalDragEnd: (end) => _drag?.end(end),
            onHorizontalDragCancel: () => _drag?.cancel(),
            child: SizedBox(
              height: widget.height,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.medium),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.extraSmall,
                    children: [
                      for (var index = 0; index < count; index++)
                        Container(
                          width: _bar.width,
                          height: _bar.height,
                          decoration: BoxDecoration(
                            color: index == shown
                                ? white
                                : white.withValues(alpha: _faint),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
