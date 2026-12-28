import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/inputs/we_can_text_field.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/domain/item_repository.dart';
import 'package:we_can/features/discovery/presentation/item/item_failure.dart';

/// Asks for the introduction that an application needs and sends it.
///
/// Returns null once it was sent or when the person closed the sheet, and
/// otherwise the refusal that only the page can handle. Everything that the
/// person can correct is said here, so what they wrote is not lost.
Future<AppException?> showApplySheet(
  BuildContext context, {
  required Future<void> Function(String introduction) onSend,
}) => showAppSheet<AppException>(
  context,
  builder: (context) => ApplySheet(onSend: onSend),
);

class ApplySheet extends StatefulWidget {
  const ApplySheet({required this.onSend, super.key});

  final Future<void> Function(String introduction) onSend;

  @override
  State<ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<ApplySheet> {
  static const _limit = ItemRepository.longestIntroduction;

  var _introduction = '';
  var _isBusy = false;
  String? _error;

  Future<void> _send() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    AppException? refusal;
    try {
      await widget.onSend(_introduction.trim());
    } on AppException catch (error) {
      refusal = error;
    }
    if (!mounted) return;
    if (refusal == null || !_canBeCorrected(refusal)) {
      Navigator.of(context).pop(refusal);
      return;
    }
    final message = itemFailureText(refusal, AppLocalizations.of(context));
    setState(() {
      _isBusy = false;
      _error = message;
    });
  }

  static bool _canBeCorrected(AppException error) =>
      error.code == null && error.failure != AppFailure.unauthorized ||
      error.code == 'text_not_allowed' ||
      error.code == 'invalid_input' ||
      error.code == 'rate_limited';

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final used = _introduction.characters.length;
    return SheetBody(
      title: strings.applyTitle,
      message: strings.applyBody,
      children: [
        WeCanTextField(
          label: strings.applyLabel,
          hint: strings.applyHint,
          error: _error,
          enabled: !_isBusy,
          minLines: 4,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [LengthLimitingTextInputFormatter(_limit)],
          onChanged: (value) => setState(() {
            _introduction = value;
            _error = null;
          }),
        ),
        const SizedBox(height: AppSpacing.extraSmall),
        Text(
          strings.applyCount(used, _limit),
          semanticsLabel: strings.applyCountLabel(_limit - used),
          textAlign: TextAlign.end,
          style: AppTypography.footnote.style(
            AppPanelColors.of(context).secondary,
          ),
        ),
        const SizedBox(height: AppSpacing.smallMedium),
        WeCanButton(
          label: strings.offerApply,
          loading: _isBusy,
          onPressed: _introduction.trim().isEmpty ? null : _send,
        ),
        const SizedBox(height: AppSpacing.extraSmall),
        WeCanButton(
          label: strings.cancel,
          kind: WeCanButtonKind.text,
          onPressed: _isBusy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
