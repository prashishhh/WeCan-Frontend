import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';

/// A line of words that leads somewhere, without a line or an arrow.
class LinkRow extends StatelessWidget {
  const LinkRow({
    required this.label,
    required this.onTap,
    this.isMain = false,
    super.key,
  });

  final String label;
  final VoidCallback onTap;

  /// Larger and in the text colour, for the parts of a page rather than a
  /// link away from it.
  final bool isMain;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      child: PageInset(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: Text(
                label,
                style: isMain
                    ? AppTypography.title2.style(scheme.onSurface)
                    : AppTypography.title3.style(scheme.primary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
