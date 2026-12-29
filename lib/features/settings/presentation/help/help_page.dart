import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/links/contact_opener.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/layout/feature_words.dart';
import 'package:we_can/design_system/widgets/layout/link_row.dart';
import 'package:we_can/design_system/widgets/layout/sheet_page.dart';
import 'package:we_can/design_system/widgets/layout/sheet_toolbar.dart';
import 'package:we_can/features/settings/domain/helpline.dart';
import 'package:we_can/features/settings/presentation/help/helpline_caller.dart';

/// The parts behind the help page.
enum HelpPart { helplines, meeting, reporting }

/// What to do in danger, first and largest, then everything else that
/// helps. It needs no connection.
class HelpPage extends ConsumerWidget {
  const HelpPage({required this.onOpen, required this.onBack, super.key});

  final ValueChanged<HelpPart> onOpen;
  final VoidCallback onBack;

  Future<void> _write(BuildContext context, WidgetRef ref) async {
    final address = ref.read(appConfigProvider).supportEmail;
    final opened = await ref.read(contactOpenerProvider).write(address);
    if (opened || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).helpWriteTo(address)),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    return SheetPage(
      toolbar: SheetToolbar(onBack: onBack, isStep: true),
      toolbarHeight: SheetToolbar.height,
      top: FeatureWords(
        first: strings.helpDanger,
        second: strings.helpCall(Helpline.police.number),
        message: strings.helpDangerBody,
        action: PillButton(
          label: strings.helpCallPolice,
          kind: PillKind.onFeature,
          onTap: () => callHelpline(context, ref, Helpline.police),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (label, onTap) in [
            (strings.helpOther, () => onOpen(HelpPart.helplines)),
            (strings.helpMeeting, () => onOpen(HelpPart.meeting)),
            (strings.helpReport, () => onOpen(HelpPart.reporting)),
            (strings.helpWrite, () => unawaited(_write(context, ref))),
          ])
            LinkRow(label: label, isMain: true, onTap: onTap),
        ],
      ),
    );
  }
}
