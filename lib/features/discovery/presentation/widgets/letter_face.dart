import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';

/// Somebody's round photo, or the first letter of their name without one.
/// Decorative: the name stands beside it.
class LetterFace extends StatelessWidget {
  const LetterFace({
    required this.photo,
    required this.name,
    required this.size,
    this.isOnNavy = false,
    super.key,
  });

  final String? photo;
  final String name;
  final double size;
  final bool isOnNavy;

  static const _large = 90.0;
  static const _small = 70.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final type = size > _large
        ? AppTypography.day
        : size > _small
        ? AppTypography.title1
        : AppTypography.title2;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: ClipOval(
          child: PhotoOr(
            source: photo,
            builder: (context, photo, onFailed) => photo != null
                ? Photo(photo, onFailed: onFailed)
                : ColoredBox(
                    color: isOnNavy
                        // Solid, so faces below it do not shine through.
                        ? Color.alphaBlend(colors.featureTrack, colors.feature)
                        : colors.tint,
                    child: Center(
                      child: Text(
                        name.characters.take(1).toString(),
                        textScaler: TextScaler.noScaling,
                        style: type.style(
                          isOnNavy
                              ? colors.onFeature
                              : Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
