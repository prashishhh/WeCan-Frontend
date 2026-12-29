import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';

/// Who can see a community: one answer of three, each with what it means.
class VisibilityChoices extends StatelessWidget {
  const VisibilityChoices({
    required this.chosen,
    required this.onTap,
    this.onPanel = false,
    super.key,
  });

  final CommunityVisibility chosen;
  final ValueChanged<CommunityVisibility> onTap;

  /// Whether they stand on the midnight page.
  final bool onPanel;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return PageInset(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.small,
        children: [
          for (final one in CommunityVisibility.values)
            _OptionCard(
              title: strings.makeCommunityVisibility(one.name),
              meaning: strings.makeCommunityVisibilityBody(one.name),
              isChosen: one == chosen,
              onPanel: onPanel,
              onTap: () => onTap(one),
            ),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.title,
    required this.meaning,
    required this.isChosen,
    required this.onPanel,
    required this.onTap,
  });

  final String title;
  final String meaning;
  final bool isChosen;
  final bool onPanel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    final (fill, word, quiet) = switch ((onPanel, isChosen)) {
      (true, true) => (colors.onFeature, colors.feature, colors.feature),
      (true, false) => (
        colors.featureTrack,
        colors.onFeature,
        colors.onFeatureSecondary,
      ),
      (false, true) => (scheme.primary, scheme.onPrimary, scheme.onPrimary),
      (false, false) => (colors.card, scheme.onSurface, colors.secondary),
    };
    return Pressable(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      selected: isChosen,
      radius: AppRadius.card,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.mediumLarge,
          vertical: AppSpacing.medium,
        ),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: AppTypography.title3.style(word)),
            Text(meaning, style: AppTypography.subheadline.style(quiet)),
          ],
        ),
      ),
    );
  }
}
