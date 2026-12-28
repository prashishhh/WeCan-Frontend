import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/design_system/widgets/media/photo_panel.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/place_scene/place_picture.dart';

/// A place on its photo, or on a drawing of its category when the team has
/// not added one or it does not load.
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

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      radius: AppRadius.extraLarge,
      child: PhotoOr(
        source: place.cover?.small,
        builder: (context, photo, onFailed) => PhotoPanel(
          photo: photo,
          picture: PlacePicture(category: place.category),
          onPhotoFailed: onFailed,
          minHeight: _minHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                place.name,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title2.style(colors.onFeature),
              ),
              const SizedBox(height: AppSpacing.extraSmall),
              Text(
                text.strings.placeLine(
                  text.placeCategory(place.category),
                  place.address ?? place.area.name,
                ),
                style: AppTypography.subheadline.style(
                  colors.onFeatureSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
