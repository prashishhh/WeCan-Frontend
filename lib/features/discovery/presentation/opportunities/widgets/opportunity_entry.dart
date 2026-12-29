import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// An opportunity in a list: its large title, a line above and one below,
/// and the round face of whoever published it.
class OpportunityEntry extends StatelessWidget {
  const OpportunityEntry({
    required this.above,
    required this.title,
    required this.below,
    required this.onTap,
    this.face,
    this.isOver = false,
    this.action,
    super.key,
  });

  /// One that somebody published. [standing] takes the place of its kind.
  factory OpportunityEntry.of(
    Opportunity item, {
    required DiscoveryText text,
    required VoidCallback onTap,
    String? standing,
    Key? key,
  }) {
    final strings = text.strings;
    final person = item.publisher;
    final name = person.isYou ? strings.opportunityYou : person.name;
    final closesAt = item.closesAt;
    return OpportunityEntry(
      key: key,
      above: standing ?? item.category.name,
      title: item.title,
      below: item.arrangement == WorkArrangement.remote
          ? strings.opportunitiesLineOnline(name)
          : closesAt == null
          ? name
          : strings.opportunitiesLine(name, text.date(closesAt)),
      face: (name: person.name, photo: person.photo?.small),
      onTap: onTap,
    );
  }

  final String above;
  final String title;
  final String below;
  final ({String name, String? photo})? face;

  /// Takes the colour from one that is over.
  final bool isOver;

  /// Null when there is nothing left to open.
  final VoidCallback? onTap;

  /// A step that can be taken right here.
  final Widget? action;

  static const _face = 72.0;

  /// Long words stay whole on a small phone. The lines around the title have
  /// no limit.
  static const _maxTitleScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final secondary = AppPanelColors.of(context).secondary;
    final face = this.face;
    final action = this.action;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.smallMedium,
      children: [
        Pressable(
          onTap: onTap,
          radius: AppRadius.medium,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.medium,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      above,
                      style: AppTypography.subheadline
                          .withWeight(FontWeight.w600)
                          .style(isOver ? secondary : scheme.primary),
                    ),
                    MediaQuery.withClampedTextScaling(
                      maxScaleFactor: _maxTitleScale,
                      child: Text(
                        title,
                        maxLines: 5,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title1
                            .withWeight(FontWeight.w700)
                            .style(isOver ? secondary : scheme.onSurface),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.extraSmall),
                    Text(
                      below,
                      style: AppTypography.subheadline.style(secondary),
                    ),
                  ],
                ),
              ),
              if (face != null)
                LetterFace(photo: face.photo, name: face.name, size: _face),
            ],
          ),
        ),
        ?action,
      ],
    );
  }
}
