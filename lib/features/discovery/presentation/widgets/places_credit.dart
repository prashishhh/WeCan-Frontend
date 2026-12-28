import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';

/// Credits OpenStreetMap, as its licence asks wherever its places are shown,
/// and opens the page that explains it.
class PlacesCredit extends ConsumerWidget {
  const PlacesCredit({super.key});

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final opened = await ref
        .read(externalLinkOpenerProvider)
        .open(openStreetMapCopyright);
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).linkOpenFailed)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Pressable(
      onTap: () => _open(context, ref),
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          AppLocalizations.of(context).placesCredit,
          style: AppTypography.footnote.style(
            AppPanelColors.of(context).secondary,
          ),
        ),
      ),
    ),
  );
}
