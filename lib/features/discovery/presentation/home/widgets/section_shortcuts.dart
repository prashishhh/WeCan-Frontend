import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/home_section_text.dart';

/// One button for each kind of thing that is switched on.
class SectionShortcuts extends StatelessWidget {
  const SectionShortcuts({
    required this.sections,
    required this.onSelect,
    super.key,
  });

  final List<HomeSection> sections;
  final ValueChanged<HomeSection> onSelect;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
    child: Row(
      spacing: AppSpacing.small,
      children: [
        for (final section in sections)
          _Shortcut(section: section, onTap: () => onSelect(section)),
      ],
    ),
  );
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.section, required this.onTap});

  final HomeSection section;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      radius: AppRadius.pill,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.small,
        ),
        decoration: ShapeDecoration(
          shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
        ),
        child: Row(
          spacing: AppSpacing.small,
          children: [
            AppIcon(section.icon, size: 20),
            Text(
              section.title(AppLocalizations.of(context)),
              style: AppTypography.subheadline
                  .withWeight(FontWeight.w600)
                  .style(scheme.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}
