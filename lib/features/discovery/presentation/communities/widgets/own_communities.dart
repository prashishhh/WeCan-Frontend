import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/domain/own_entry.dart';
import 'package:we_can/features/discovery/presentation/community/widgets/community_picture.dart';

/// The person's own communities, side by side. The row scrolls sideways.
class OwnCommunities extends StatelessWidget {
  const OwnCommunities({
    required this.entries,
    required this.onOpen,
    super.key,
  });

  final List<OwnEntry> entries;
  final ValueChanged<OwnEntry> onOpen;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.medium,
      children: [
        for (final entry in entries)
          _Tile(
            key: ValueKey(entry.ref),
            entry: entry,
            onTap: () => onOpen(entry),
          ),
      ],
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.entry, required this.onTap, super.key});

  final OwnEntry entry;
  final VoidCallback onTap;

  static const size = 168.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final line = entry.newPosts > 0
        ? strings.communitiesNewPosts(entry.newPosts)
        : strings.communitiesOwnStanding(entry.standing.name);
    return Pressable(
      onTap: onTap,
      radius: AppRadius.extraLarge,
      child: SizedBox(
        width: size,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.extraLarge),
              child: SizedBox.square(
                dimension: size,
                child: CoverPicture(
                  photo: entry.cover?.small,
                  name: entry.title,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.small),
            Text(
              entry.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.headline.style(scheme.onSurface),
            ),
            if (line.isNotEmpty)
              Text(
                line,
                style: AppTypography.subheadline
                    .withWeight(FontWeight.w600)
                    .style(scheme.primary),
              ),
          ],
        ),
      ),
    );
  }
}

/// A community that waits for the person: an invitation, or people who
/// want to join.
class CommunityToAnswer extends StatelessWidget {
  const CommunityToAnswer({
    required this.entry,
    required this.onOpen,
    required this.onAnswer,
    super.key,
  });

  final OwnEntry entry;
  final VoidCallback onOpen;

  /// Leads to where it is answered.
  final VoidCallback onAnswer;

  static const _picture = 64.0;

  /// With large text the button goes below, so words stay whole.
  static const _largeText = 1.5;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final isInvited = entry.standing == OwnStanding.invited;
    final label = isInvited
        ? strings.communitiesSeeIt
        : strings.communitiesAnswer;
    final button = PillButton(
      label: label,
      semanticLabel: '$label, ${entry.title}',
      onTap: onAnswer,
    );
    final words = Pressable(
      onTap: onOpen,
      radius: AppRadius.large,
      child: Row(
        spacing: AppSpacing.medium,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.large),
            child: SizedBox.square(
              dimension: _picture,
              child: CoverPicture(photo: entry.cover?.small, name: entry.title),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.headline.style(
                    Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Text(
                  isInvited
                      ? strings.communitiesInvited
                      : strings.communitiesWaiting(entry.waiting),
                  style: AppTypography.subheadline.style(
                    AppPanelColors.of(context).secondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final isStacked = MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.medium),
      child: isStacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.small,
              children: [words, button],
            )
          : Row(
              spacing: AppSpacing.smallMedium,
              children: [
                Expanded(child: words),
                button,
              ],
            ),
    );
  }
}
