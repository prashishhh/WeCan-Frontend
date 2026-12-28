import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';

/// A person: photo, name, shared interests and area. It never shows a
/// distance, an age or anything to compare people by.
class PersonCard extends StatelessWidget {
  const PersonCard({required this.person, required this.onTap, super.key});

  final Person person;
  final VoidCallback onTap;

  static const width = 132.0;
  static const _photoHeight = 160.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    final detail = AppTypography.footnote.style(colors.secondary);
    return Pressable(
      onTap: onTap,
      radius: AppRadius.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: _photoHeight,
            child: PhotoOr(
              source: person.photo?.small,
              builder: (context, photo, onFailed) => ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.card),
                child: photo != null
                    ? Photo(photo, onFailed: onFailed)
                    : ColoredBox(
                        color: colors.tint,
                        child: Center(
                          child: AppIcon(
                            AppIcons.person,
                            size: 44,
                            color: scheme.primary,
                          ),
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          Text(
            person.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.subheadline
                .withWeight(FontWeight.w600)
                .style(scheme.onSurface),
          ),
          if (person.sharedInterests.isNotEmpty)
            Text(
              person.sharedInterests.join(', '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: detail,
            ),
          Text(
            person.sameArea
                ? AppLocalizations.of(context).personInYourCity
                : person.area.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: detail,
          ),
        ],
      ),
    );
  }
}
