import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// Opens the app's bottom sheet around what [builder] returns. The result is
/// null when the person closes it without choosing.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppPanelColors.of(context).sheet,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(AppRadius.extraLarge),
    ),
  ),
  builder: builder,
);

/// The usual content of a sheet: a title, a sentence, and what can be
/// chosen.
class SheetBody extends StatelessWidget {
  const SheetBody({
    required this.title,
    required this.children,
    this.message,
    super.key,
  });

  final String title;
  final String? message;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    return SheetScroll(
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
        ),
        if (message != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.extraSmall),
            child: Text(
              message,
              style: AppTypography.subheadline.style(
                AppPanelColors.of(context).secondary,
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.smallMedium),
        ...children,
      ],
    );
  }
}

/// The margins of a sheet, around content with a head of its own. It stays
/// above the keyboard, and scrolls when it is too tall.
class SheetScroll extends StatelessWidget {
  const SheetScroll({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.screenEdge,
      0,
      AppSpacing.screenEdge,
      max(
            AppSpacing.medium,
            AppSpacing.small + MediaQuery.paddingOf(context).bottom,
          ) +
          MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// One choice in a sheet.
class SheetRow extends StatelessWidget {
  const SheetRow({
    required this.label,
    required this.onTap,
    this.icon,
    this.isDanger = false,
    super.key,
  });

  final String label;
  final AppIcons? icon;

  /// Red, for what cannot be undone.
  final bool isDanger;
  final VoidCallback onTap;

  static const _minHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final icon = this.icon;
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
        child: Row(
          spacing: AppSpacing.medium,
          children: [
            if (icon != null) AppIcon(icon, color: scheme.primary),
            Expanded(
              child: Text(
                label,
                style: AppTypography.headline.style(
                  isDanger ? scheme.error : scheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
