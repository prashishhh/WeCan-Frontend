import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_colors.dart';

/// The newest update of an event, which leads to all of them.
class UpdateCard extends StatelessWidget {
  const UpdateCard({
    required this.words,
    required this.when,
    required this.colors,
    required this.onOpen,
    super.key,
  });

  final String words;

  /// Such as "2 hours ago".
  final String when;
  final PlanColors colors;
  final VoidCallback onOpen;

  /// A long update is read on its own page.
  static const _lines = 6;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.extraSmall,
        bottom: AppSpacing.medium,
      ),
      child: Pressable(
        onTap: onOpen,
        radius: AppRadius.card,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.mediumLarge,
            vertical: AppSpacing.medium,
          ),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.extraSmall,
            children: [
              Text(
                strings.planUpdate(when),
                style: AppTypography.footnote.style(colors.quiet),
              ),
              Text(
                words,
                maxLines: _lines,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.callout.style(colors.words),
              ),
              Text(
                strings.planAllUpdates,
                style: AppTypography.subheadline
                    .withWeight(FontWeight.w600)
                    .style(colors.link),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
