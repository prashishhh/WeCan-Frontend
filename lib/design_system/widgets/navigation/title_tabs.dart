import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';

/// The title of a page that shows one of a few lists: the names of all of
/// them side by side, the chosen one large and in full colour. A single one
/// is a plain title.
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
      child: _Name(name, isChosen: value == chosen),
    ),
  );
}

/// One of the names. It grows when it is chosen and shrinks when another
/// one is, on the same line of writing.
class _Name extends StatelessWidget {
  const _Name(this.name, {required this.isChosen});

  final String name;
  final bool isChosen;

  static final _small =
      AppTypography.title2.size / AppTypography.largeTitle.size;

  /// Where the letters stand in their line, so that only their tops move.
  static const _baseline = Alignment(-1, 0.6);

  @override
  Widget build(BuildContext context) {
    final chosen = Theme.of(context).colorScheme.onSurface;
    final other = AppPanelColors.of(context).secondary;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isChosen ? 1 : 0),
      duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.slow,
      curve: AppMotion.standard,
      builder: (context, share, _) {
        // Painting the same letters smaller is smoother than setting them
        // in a new size for every frame.
        final scale = _small + (1 - _small) * share;
        return Align(
          alignment: Alignment.centerLeft,
          widthFactor: scale,
          heightFactor: 1,
          child: Transform.scale(
            scale: scale,
            alignment: _baseline,
            child: Text(
              name,
              softWrap: false,
              style: AppTypography.largeTitle.style(
                Color.lerp(other, chosen, share)!,
              ),
            ),
          ),
        );
      },
    );
  }
}
