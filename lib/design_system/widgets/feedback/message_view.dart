import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// Fills a page that has nothing to show with the reason and, when that can
/// help, one action. For the content of a tab; `FailureView` is for a whole
/// screen with a way back.
class MessageView extends StatelessWidget {
  const MessageView({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final AppIcons icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  static const _textWidth = 280.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final secondary = AppPanelColors.of(context).secondary;
    final actionLabel = this.actionLabel;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.extraLarge),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _textWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppIcon(icon, size: 44),
              const SizedBox(height: AppSpacing.medium),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: text.headlineMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                message,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: secondary),
              ),
              if (actionLabel != null) ...[
                const SizedBox(height: AppSpacing.large),
                WeCanButton(label: actionLabel, onPressed: onAction),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
