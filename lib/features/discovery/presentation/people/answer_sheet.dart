import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// Asks for the answer to a connection request. True accepts, false
/// declines, and null leaves it for later. [message] replaces the usual
/// sentence.
Future<bool?> showAnswerSheet(
  BuildContext context, {
  required String name,
  String? message,
}) => showAppSheet<bool>(
  context,
  builder: (context) {
    final strings = AppLocalizations.of(context);
    return SheetBody(
      title: strings.answerTitle(name),
      message: message ?? strings.answerBody,
      children: [
        WeCanButton(
          label: strings.answerAccept,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        const SizedBox(height: AppSpacing.small),
        WeCanButton(
          label: strings.answerDecline,
          kind: WeCanButtonKind.tonal,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        const SizedBox(height: AppSpacing.extraSmall),
        WeCanButton(
          label: strings.notNow,
          kind: WeCanButtonKind.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  },
);

/// Sends the answer that [showAnswerSheet] gave.
Future<void> answerRequest(
  WidgetRef ref,
  String requestId, {
  required bool accept,
}) {
  final requests = ref.read(connectionRepositoryProvider);
  return accept ? requests.accept(requestId) : requests.decline(requestId);
}
