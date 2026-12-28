import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// An activity: a large date, the title, and who hosts it. Activities have
/// no picture, so the host's face is the only one.
class ActivityCard extends StatelessWidget {
  const ActivityCard({
    required this.activity,
    required this.text,
    required this.onTap,
    super.key,
  });

  final Activity activity;
  final DiscoveryText text;
  final VoidCallback onTap;

  static const width = 236.0;
  static const _minHeight = 150.0;
  static const _face = 28.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      radius: AppRadius.card,
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.all(AppSpacing.medium),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  spacing: AppSpacing.small,
                  children: [
                    // The day is read out in the words beside it.
                    ExcludeSemantics(
                      child: Text(
                        text.dayNumber(activity.startsAt),
                        style: AppTypography.title1
                            .withWeight(FontWeight.w700)
                            .style(scheme.onSurface),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        text.dayAndTime(activity.startsAt),
                        style: AppTypography.footnote
                            .withWeight(FontWeight.w600)
                            .style(colors.secondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.extraSmall),
                Text(
                  activity.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.headline.style(scheme.onSurface),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.smallMedium),
              child: Row(
                spacing: AppSpacing.small,
                children: [
                  Avatar(photo: activity.hostPhoto?.small, size: _face),
                  Expanded(
                    child: Text(
                      text.strings.activityHost(
                        activity.hostName,
                        text.strings.activitySeats(activity.seatsLeft),
                      ),
                      style: AppTypography.footnote.style(colors.secondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
