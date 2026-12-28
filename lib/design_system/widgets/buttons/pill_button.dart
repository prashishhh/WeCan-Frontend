import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';

/// The look of a [PillButton], chosen by where it stands and how much it
/// matters there.
enum PillKind {
  /// Navy, for the one step that matters in a row of a list.
  primary,

  /// The quiet card colour, for the other steps beside it.
  quiet,

  /// White on the navy panel.
  onFeature,

  /// See-through white on the navy panel.
  onFeatureQuiet,
}

/// A small button as wide as its word, for rows, cards and bars. The one
/// main action of a page is a `WeCanButton`.
class PillButton extends StatelessWidget {
  const PillButton({
    required this.label,
    required this.onTap,
    this.kind = PillKind.primary,
    this.semanticLabel,
    this.isWide = false,
    super.key,
  });

  final String label;

  /// Null while it cannot be pressed.
  final VoidCallback? onTap;
  final PillKind kind;

  /// Says more to screen readers, such as whom "Ask to meet" is about.
  final String? semanticLabel;

  /// Fills the width it is given, for a row of equal steps.
  final bool isWide;

  static const _disabled = 0.5;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    final (fill, word) = switch (kind) {
      PillKind.primary => (scheme.primary, scheme.onPrimary),
      PillKind.quiet => (colors.card, scheme.onSurface),
      PillKind.onFeature => (colors.onFeature, colors.feature),
      PillKind.onFeatureQuiet => (colors.featureTrack, colors.onFeature),
    };
    final onTap = this.onTap;
    final pill = Container(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? AppSpacing.small : AppSpacing.medium,
        vertical: AppSpacing.small,
      ),
      decoration: ShapeDecoration(color: fill, shape: const StadiumBorder()),
      child: Center(
        widthFactor: isWide ? null : 1,
        heightFactor: 1,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.subheadline
              .withWeight(FontWeight.w600)
              .style(word),
        ),
      ),
    );
    if (onTap == null) {
      return Semantics(
        button: true,
        enabled: false,
        label: semanticLabel,
        excludeSemantics: semanticLabel != null,
        child: Opacity(opacity: _disabled, child: pill),
      );
    }
    return Pressable(
      onTap: () {
        AppHaptics.tap();
        onTap();
      },
      label: semanticLabel,
      radius: AppRadius.pill,
      child: pill,
    );
  }
}
