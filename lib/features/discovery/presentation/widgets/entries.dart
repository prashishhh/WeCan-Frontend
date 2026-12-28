import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/photo_panel.dart';

/// The words of one thing in a list: a short line, its name, and one more
/// line.
typedef EntryWords = ({String? above, String name, String? below});

/// Names are large to begin with. They stop growing here, so that long
/// words stay whole on a small phone; the lines around them have no limit.
const _maxNameScale = 1.4;

/// Something with a photo of its own: the photo across the page, with the
/// words on it.
class PhotoEntry extends StatelessWidget {
  const PhotoEntry({
    required this.photo,
    required this.words,
    required this.onFailed,
    required this.onTap,
    super.key,
  });

  final String photo;
  final EntryWords words;

  /// Called when the photo does not load, see `PhotoOr`.
  final VoidCallback onFailed;
  final VoidCallback onTap;

  static const _minHeight = 236.0;

  /// It grows with the words, so they stay on the dark part of the photo.
  static const _maxMinHeight = 400.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final (:above, :name, :below) = words;
    return Pressable(
      onTap: onTap,
      radius: AppRadius.extraLarge,
      child: PhotoPanel(
        photo: photo,
        onPhotoFailed: onFailed,
        minHeight: math.min(
          MediaQuery.textScalerOf(context).scale(_minHeight),
          _maxMinHeight,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (above != null)
              Text(
                above,
                style: AppTypography.subheadline
                    .withWeight(FontWeight.w600)
                    .style(colors.onFeature),
              ),
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxNameScale,
              child: Text(
                name,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title1
                    .withWeight(FontWeight.w700)
                    .style(colors.onFeature),
              ),
            ),
            if (below != null)
              Text(
                below,
                style: AppTypography.subheadline.style(
                  colors.onFeatureSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Something with a small picture: the picture, and the words beside it.
class PictureEntry extends StatelessWidget {
  const PictureEntry({
    required this.picture,
    required this.words,
    required this.onTap,
    super.key,
  });

  /// Decorative: the words beside it say what matters.
  final Widget picture;
  final EntryWords words;
  final VoidCallback onTap;

  static const _size = Size(88, 104);

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    radius: AppRadius.large,
    child: Row(
      spacing: AppSpacing.medium,
      children: [
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.large),
            child: SizedBox.fromSize(size: _size, child: picture),
          ),
        ),
        Expanded(child: _Words(words, AppTypography.title2)),
      ],
    ),
  );
}

/// Something without a picture: its name, large enough to stand alone.
class TitleEntry extends StatelessWidget {
  const TitleEntry({required this.words, required this.onTap, super.key});

  final EntryWords words;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    radius: AppRadius.medium,
    child: SizedBox(
      width: double.infinity,
      child: _Words(words, AppTypography.poster),
    ),
  );
}

class _Words extends StatelessWidget {
  const _Words(this.words, this.nameStyle);

  final EntryWords words;
  final AppTextStyle nameStyle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (:above, :name, :below) = words;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (above != null)
          Text(
            above,
            style: AppTypography.subheadline
                .withWeight(FontWeight.w600)
                .style(scheme.primary),
          ),
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxNameScale,
          child: Text(
            name,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            style: nameStyle
                .withWeight(FontWeight.w700)
                .style(scheme.onSurface),
          ),
        ),
        if (below != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.extraSmall),
            child: Text(
              below,
              style: AppTypography.subheadline.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
          ),
      ],
    );
  }
}
