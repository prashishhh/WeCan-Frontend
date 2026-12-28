import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';

/// The title of a part of a page, with an optional link to all of it.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.actionLabel,
    this.actionSemanticLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? actionLabel;

  /// Says what the link opens, since several on a page read the same.
  final String? actionSemanticLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final actionLabel = this.actionLabel;
    final onAction = this.onAction;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppTypography.title2
                      .withWeight(FontWeight.w700)
                      .style(scheme.onSurface),
                ),
              ),
            ),
          ),
          if (actionLabel != null && onAction != null)
            Pressable(
              onTap: onAction,
              label: actionSemanticLabel,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSpacing.minTapTarget,
                  minWidth: AppSpacing.minTapTarget,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    actionLabel,
                    style: AppTypography.subheadline
                        .withWeight(FontWeight.w600)
                        .style(scheme.primary),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
