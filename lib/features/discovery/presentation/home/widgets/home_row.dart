import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/card_rail.dart';
import 'package:we_can/design_system/widgets/layout/section_header.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/home_section_text.dart';

/// One row of the home page: a title, "See all" and the cards, or a plain
/// sentence and a way to look elsewhere when there is nothing.
class HomeRow extends StatelessWidget {
  const HomeRow({
    required this.section,
    required this.cardWidth,
    required this.cards,
    required this.onSeeAll,
    required this.onOtherArea,
    this.footer,
    super.key,
  });

  final HomeSection section;
  final double cardWidth;
  final List<Widget> cards;
  final VoidCallback onSeeAll;
  final VoidCallback onOtherArea;

  /// Shown under the cards, not under the empty message.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final title = section.title(strings);
    final isEmpty = cards.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: title,
          actionLabel: strings.homeSeeAll,
          actionSemanticLabel: strings.homeSeeAllOf(title),
          onAction: isEmpty ? null : onSeeAll,
        ),
        if (isEmpty)
          _Empty(message: section.empty(strings), onOtherArea: onOtherArea)
        else
          CardRail(cardWidth: cardWidth, children: cards),
        if (!isEmpty) ?footer,
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.message, required this.onOtherArea});

  final String message;
  final VoidCallback onOtherArea;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: AppTypography.subheadline.style(
            AppPanelColors.of(context).secondary,
          ),
        ),
        Pressable(
          onTap: onOtherArea,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.smallMedium,
            ),
            child: Text(
              AppLocalizations.of(context).homeOtherArea,
              style: AppTypography.subheadline
                  .withWeight(FontWeight.w600)
                  .style(Theme.of(context).colorScheme.primary),
            ),
          ),
        ),
      ],
    ),
  );
}
