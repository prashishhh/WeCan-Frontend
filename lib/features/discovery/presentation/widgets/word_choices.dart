import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/choice.dart';

/// [all] with [one] taken out if it is in there, and put in if not.
Set<T> turned<T>(Set<T> all, T one) =>
    all.contains(one) ? all.difference({one}) : {...all, one};

/// One choice as a large word across the page.
class BigWord extends StatelessWidget {
  const BigWord({
    required this.label,
    required this.isChosen,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool isChosen;
  final VoidCallback onTap;

  static const _check = 26.0;
  static const _maxScale = 1.4;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Pressable(
      onTap: () {
        AppHaptics.selection();
        onTap();
      },
      selected: isChosen,
      child: PageInset(
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTapTarget + AppSpacing.small,
          ),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxScale,
            child: Row(
              spacing: AppSpacing.small,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.title1
                        .withWeight(FontWeight.w700)
                        .style(
                          isChosen
                              ? primary
                              : AppPanelColors.of(context).secondary,
                        ),
                  ),
                ),
                if (isChosen)
                  AppIcon(AppIcons.check, size: _check, color: primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Words that can be chosen together, up to a number.
class WordChoices extends StatelessWidget {
  const WordChoices({
    required this.choices,
    required this.chosen,
    required this.most,
    required this.onChanged,
    super.key,
  });

  final List<Choice> choices;
  final Set<String> chosen;
  final int most;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) => PageInset(
    child: Wrap(
      spacing: AppSpacing.small,
      runSpacing: AppSpacing.small,
      children: [
        for (final one in choices)
          WordChip(
            key: ValueKey(one.code),
            label: one.name,
            isChosen: chosen.contains(one.code),
            isTall: true,
            onTap: chosen.length >= most && !chosen.contains(one.code)
                ? null
                : () => onChanged(turned(chosen, one.code)),
          ),
      ],
    ),
  );
}
