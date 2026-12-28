import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/design_system/widgets/media/photo_panel.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/category_icons.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// A place on its photo, or on a plain colour with the icon of its category
/// when the team has not added one or it does not load.
class PlaceCard extends StatelessWidget {
  const PlaceCard({
    required this.place,
    required this.text,
    required this.onTap,
    super.key,
  });

  final Place place;
  final DiscoveryText text;
  final VoidCallback onTap;

  static const width = 272.0;
  static const _minHeight = 340.0;
  static const _icon = 64.0;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      radius: AppRadius.extraLarge,
      child: PhotoOr(
        source: place.cover?.small,
        builder: (context, photo, onFailed) => photo == null
            ? _onIcon(context)
            : _onPhoto(context, photo, onFailed),
      ),
    );
  }

  Widget _onPhoto(BuildContext context, String photo, VoidCallback onFailed) {
    final colors = AppPanelColors.of(context);
    return PhotoPanel(
      photo: photo,
      onPhotoFailed: onFailed,
      minHeight: _minHeight,
      child: _words(
        name: colors.onFeature,
        details: colors.onFeatureSecondary,
        lines: [
          text.strings.placeLine(
            text.placeCategory(place.category),
            place.address ?? place.area.name,
          ),
        ],
      ),
    );
  }

  Widget _onIcon(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.all(AppSpacing.mediumLarge),
      decoration: BoxDecoration(
        color: colors.tint,
        borderRadius: BorderRadius.circular(AppRadius.extraLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AppIcon(
            placeCategoryIcon(place.category),
            size: _icon,
            color: scheme.primary,
          ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.large),
            child: _words(
              name: scheme.onSurface,
              details: colors.secondary,
              lines: [
                text.placeCategory(place.category),
                place.address ?? place.area.name,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _words({
    required Color name,
    required Color details,
    required List<String> lines,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        place.name,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.title2.style(name),
      ),
      const SizedBox(height: AppSpacing.extraSmall),
      for (final line in lines)
        Text(line, style: AppTypography.subheadline.style(details)),
    ],
  );
}
