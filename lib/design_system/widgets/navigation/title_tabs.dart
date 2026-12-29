import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';

/// The title of a page that shows one of a few lists: the names of all of
/// them side by side, the chosen one in full colour. A single one is a
/// plain title.
class TitleTabs<T> extends StatelessWidget {
  const TitleTabs({
    required this.tabs,
    required this.chosen,
    required this.onTap,
    super.key,
  });

  /// Each value with its name.
  final List<(T, String)> tabs;
  final T chosen;
  final ValueChanged<T> onTap;

  static const _maxScale = 1.2;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: _maxScale,
    child: Wrap(
      spacing: AppSpacing.medium,
      children: [
        for (final (value, name) in tabs)
          if (tabs.length == 1)
            Semantics(header: true, child: _name(context, value, name))
          else
            Pressable(
              onTap: () {
                if (value == chosen) return;
                AppHaptics.selection();
                onTap(value);
              },
              selected: value == chosen,
              radius: AppRadius.medium,
              child: _name(context, value, name),
            ),
      ],
    ),
  );

  Widget _name(BuildContext context, T value, String name) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: 1,
      heightFactor: 1,
      child: Text(
        name,
        style: AppTypography.largeTitle.style(
          value == chosen
              ? Theme.of(context).colorScheme.onSurface
              : AppPanelColors.of(context).secondary,
        ),
      ),
    ),
  );
}
