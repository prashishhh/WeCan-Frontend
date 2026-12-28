import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// One destination of an [AppTabBar].
typedef AppTab = ({AppIcons icon, AppIcons selectedIcon, String label});

/// The bottom bar: solid, with a hairline on top, the same on iPhone and
/// Android. The chosen tab has a filled icon in the accent colour.
class AppTabBar extends StatelessWidget {
  const AppTabBar({
    required this.tabs,
    required this.current,
    required this.onSelect,
    super.key,
  });

  final List<AppTab> tabs;
  final int current;
  final ValueChanged<int> onSelect;

  /// Tab labels stop growing here, as Apple's do, so five still fit.
  static const _maxTextScale = 1.3;

  /// A label longer than this gets a little more room than the others.
  static const _longLabel = 8;

  /// iPhone reserves 34 points for its home indicator, which fills only the
  /// lower 13. The labels may come closer, so the bar sits as low as in
  /// other apps. Android's buttons need all of their space.
  static const _indicatorShare = 0.55;

  static double _bottomInset(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    return Theme.of(context).platform == TargetPlatform.iOS
        ? inset * _indicatorShare
        : inset;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant, width: 0)),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: _bottomInset(context)),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxTextScale,
          child: Row(
            children: [
              for (final (index, tab) in tabs.indexed)
                Expanded(
                  flex: tab.label.length > _longLabel ? 5 : 4,
                  child: _Tab(
                    tab: tab,
                    selected: index == current,
                    onTap: () {
                      if (index != current) AppHaptics.selection();
                      onSelect(index);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.tab, required this.selected, required this.onTap});

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurface;
    return Pressable(
      onTap: onTap,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          2,
          AppSpacing.small,
          2,
          AppSpacing.extraSmall,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(selected ? tab.selectedIcon : tab.icon, color: color),
            const SizedBox(height: AppSpacing.extraSmall),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                tab.label,
                style: AppTypography.caption2
                    .withWeight(selected ? FontWeight.w600 : FontWeight.w500)
                    .style(color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
