import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';

/// The colours of words on the page of a plan. An activity stands on navy,
/// the words of an event on the plain page.
@immutable
class PlanColors {
  const PlanColors._({
    required this.isOnNavy,
    required this.background,
    required this.words,
    required this.quiet,
    required this.link,
    required this.card,
  });

  factory PlanColors.of(BuildContext context, PlanType type) {
    final panel = AppPanelColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    return switch (type) {
      PlanType.activity => PlanColors._(
        isOnNavy: true,
        background: panel.feature,
        words: panel.onFeature,
        quiet: panel.onFeatureSecondary,
        link: panel.onFeature,
        card: panel.featureTrack,
      ),
      PlanType.event => PlanColors._(
        isOnNavy: false,
        background: Theme.of(context).scaffoldBackgroundColor,
        words: scheme.onSurface,
        quiet: panel.secondary,
        link: scheme.primary,
        card: panel.card,
      ),
    };
  }

  final bool isOnNavy;
  final Color background;
  final Color words;

  /// Less important words.
  final Color quiet;

  /// Words that can be tapped, and the time of an event.
  final Color link;

  /// Behind an update.
  final Color card;
}
