import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/discovery/presentation/widgets/small_link.dart';

/// Where the places are from. The licence of OpenStreetMap asks for it
/// wherever they are listed; it opens the licence.
class PlacesCredit extends ConsumerWidget {
  const PlacesCredit({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SmallLink(
    label: AppLocalizations.of(context).placesCredit,
    onPanel: false,
    onTap: () => _open(context, ref),
  );

  static Future<void> _open(BuildContext context, WidgetRef ref) async {
    final opened = await ref
        .read(externalLinkOpenerProvider)
        .open(openStreetMapCopyright);
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).linkOpenFailed)),
    );
  }
}
