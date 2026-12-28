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

/// An event on its cover, or on navy with a large date when it has none.
class EventCard extends StatelessWidget {
  const EventCard({
    required this.event,
    required this.text,
    required this.onTap,
    super.key,
  });

  final Event event;
  final DiscoveryText text;
  final VoidCallback onTap;

  static const width = 264.0;
  static const _minHeight = 216.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      radius: AppRadius.extraLarge,
      child: PhotoOr(
        source: event.cover?.small,
        builder: (context, photo, onFailed) => PhotoPanel(
          photo: photo,
          onPhotoFailed: onFailed,
          minHeight: _minHeight,
          padding: AppSpacing.medium,
          // The day is read out in the words below it.
          top: photo != null
              ? null
              : ExcludeSemantics(
                  child: Text(
                    text.dayNumber(event.startsAt),
                    style: AppTypography.display.style(colors.onFeature),
                  ),
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text.dayAndTime(event.startsAt),
                style: AppTypography.footnote
                    .withWeight(FontWeight.w600)
                    .style(colors.onFeatureSecondary),
              ),
              Text(
                event.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title3
                    .withWeight(FontWeight.w700)
                    .style(colors.onFeature),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
