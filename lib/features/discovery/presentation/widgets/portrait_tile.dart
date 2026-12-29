import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// Somebody as a portrait, with their name and a few words below. For a row
/// that scrolls sideways. Without a photo the first letter stands in it.
class PortraitTile extends StatelessWidget {
  const PortraitTile({
    required this.name,
    required this.photo,
    required this.words,
    required this.label,
    required this.onTap,
    this.isGroup = false,
    this.onLongPress,
    this.longPressLabel,
    super.key,
  });

  final String name;
  final PhotoLinks? photo;

  /// Stand below the name.
  final Widget words;

  /// Read aloud instead of the name and [words].
  final String label;
  final VoidCallback onTap;

  /// Navy instead of a portrait, for a group.
  final bool isGroup;
  final VoidCallback? onLongPress;
  final String? longPressLabel;

  static const width = 156.0;
  static const _height = 190.0;

  /// The portrait keeps its width, so a word has to fit into it.
  static const _maxScale = 1.2;
  static const _nameLines = 2;

  /// A face is mostly in the upper part.
  static const _onFace = Alignment(0, -0.6);

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    onLongPress: onLongPress,
    longPressLabel: longPressLabel,
    label: label,
    radius: AppRadius.extraLarge,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: _height,
          width: double.infinity,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.extraLarge),
            child: PhotoOr(
              source: photo?.large,
              builder: (context, source, onFailed) => source == null
                  ? _letter(context)
                  : Photo(
                      source,
                      preview: photo?.small,
                      alignment: _onFace,
                      onFailed: onFailed,
                    ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxScale,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: _nameLines,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title2
                    .withWeight(FontWeight.w700)
                    .style(Theme.of(context).colorScheme.onSurface),
              ),
              words,
            ],
          ),
        ),
      ],
    ),
  );

  Widget _letter(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return ColoredBox(
      color: isGroup ? colors.feature : colors.tint,
      child: Center(
        child: isGroup
            ? Text(
                name.characters.take(1).toString(),
                textScaler: TextScaler.noScaling,
                style: AppTypography.day.style(colors.onFeature),
              )
            : LetterFace(photo: null, name: name, size: width),
      ),
    );
  }
}
