import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';

/// Says in large words why a page has nothing to show, and what can help.
/// For pages whose words are the picture; other pages use `MessageView`.
class PageMessage extends StatelessWidget {
  const PageMessage({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  static const _maxTitleScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final actionLabel = this.actionLabel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxTitleScale,
            child: Text(
              title,
              style: AppTypography.display.style(
                Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Text(
          message,
          style: AppTypography.body.style(AppPanelColors.of(context).secondary),
        ),
        if (actionLabel != null) ...[
          const SizedBox(height: AppSpacing.large),
          WeCanButton(label: actionLabel, onPressed: onAction),
        ],
      ],
    );
  }
}
