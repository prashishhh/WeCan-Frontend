import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/inputs/headline_field.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/domain/opportunity_repository.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';

/// How writing to somebody ended.
sealed class ApplyResult {
  const ApplyResult();
}

final class ApplySent extends ApplyResult {
  const ApplySent();
}

/// Refused for a reason that new words cannot change.
final class ApplyRefused extends ApplyResult {
  const ApplyRefused(this.error);

  final AppException error;
}

/// Asks for the introduction that an application needs, and sends it. Null
/// when the person closed it.
///
/// [words] is the page's own, so that nothing is lost when the sheet closes.
/// Words that are refused are corrected right here.
Future<ApplyResult?> showApplySheet(
  BuildContext context, {
  required String name,
  required TextEditingController words,
  required Future<void> Function(String introduction) onSend,
}) => showAppSheet<ApplyResult>(
  context,
  builder: (context) => ApplySheet(name: name, words: words, onSend: onSend),
);

class ApplySheet extends StatefulWidget {
  const ApplySheet({
    required this.name,
    required this.words,
    required this.onSend,
    super.key,
  });

  /// Whom it is written to.
  final String name;
  final TextEditingController words;
  final Future<void> Function(String introduction) onSend;

  @override
  State<ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<ApplySheet> {
  static const _limit = OpportunityRepository.longestIntroduction;
  static const _minHeight = 132.0;

  var _isBusy = false;

  /// Whether the words were refused, so sending them again is no use.
  var _isRefused = false;
  String? _error;

  Future<void> _send() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    ApplyResult result = const ApplySent();
    try {
      await widget.onSend(widget.words.text.trim());
    } on AppException catch (error) {
      result = ApplyRefused(error);
    }
    if (!mounted) return;
    if (result case ApplyRefused(:final error) when _staysHere(error)) {
      final strings = AppLocalizations.of(context);
      final isRefused =
          isAboutText(error) || error.failure == AppFailure.validation;
      setState(() {
        _isBusy = false;
        _isRefused = isRefused;
        _error = isRefused
            ? strings.opportunityWriteWords
            : actionFailureText(error, strings);
      });
      return;
    }
    Navigator.of(context).pop(result);
  }

  /// Whether the person can do something about it without leaving the words.
  static bool _staysHere(AppException error) =>
      isAboutText(error) ||
      isAboutConnection(error) ||
      error.code == 'invalid_input' ||
      (error.code == null && error.failure == AppFailure.unexpected);

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final used = widget.words.text.characters.length;
    final isEmpty = widget.words.text.trim().isEmpty;
    final secondary = AppPanelColors.of(context).secondary;
    final error = _error;
    return SheetBody(
      title: strings.opportunityWrite(widget.name),
      message: strings.opportunityWriteBody,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: HeadlineField(
            controller: widget.words,
            label: strings.opportunityWriteLabel,
            hint: strings.opportunityWriteHint(widget.name),
            type: AppTypography.title2,
            longest: _limit,
            enabled: !_isBusy,
            autofocus: true,
            onChanged: () => setState(() {
              _isRefused = false;
              _error = null;
            }),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.medium,
          children: [
            Expanded(
              child: Semantics(
                liveRegion: error != null,
                child: Text(
                  error ?? strings.opportunityWriteOnly(widget.name),
                  style: AppTypography.footnote.style(
                    error == null
                        ? secondary
                        : Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            ),
            Text(
              strings.opportunityCount(used, _limit),
              semanticsLabel: strings.applyCountLabel(_limit - used),
              style: AppTypography.footnote.style(secondary),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.medium),
        WeCanButton(
          label: strings.opportunitySend,
          loading: _isBusy,
          onPressed: isEmpty || _isRefused ? null : _send,
        ),
        const SizedBox(height: AppSpacing.small),
        WeCanButton(
          label: strings.notNow,
          kind: WeCanButtonKind.tonal,
          onPressed: _isBusy ? null : () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
