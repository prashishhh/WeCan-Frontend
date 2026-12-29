import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/links/contact_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/settings/domain/helpline.dart';

/// Opens the phone app at [line]. Where there is none, the number is said,
/// so that it can be dialled on another phone.
Future<void> callHelpline(
  BuildContext context,
  WidgetRef ref,
  Helpline line,
) async {
  final opened = await ref.read(contactOpenerProvider).call(line.number);
  if (opened || !context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).helpDial(line.number)),
      ),
    );
}
