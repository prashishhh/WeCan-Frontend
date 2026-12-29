import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/domain/connection.dart';
import 'package:we_can/features/discovery/presentation/action_failure.dart';

/// What came of the sheet: the request was sent, or [refusal] says why the
/// page has to help. Null when the person closed it.
typedef NoteResult = ({AppException? refusal});

/// Asks for a few words to [name] and sends them with a connection request.
///
/// Whatever the person can correct is said here, so nothing they wrote is
/// lost.
Future<NoteResult?> showNoteSheet(
  BuildContext context, {
  required String name,
  required Future<void> Function(String? introduction) onSend,
}) => showAppSheet<NoteResult>(
  context,
  builder: (context) => NoteSheet(name: name, onSend: onSend),
);

class NoteSheet extends StatefulWidget {
  const NoteSheet({required this.name, required this.onSend, super.key});

  final String name;

  /// Gets null when nothing was written.
  final Future<void> Function(String? introduction) onSend;

  @override
  State<NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<NoteSheet> {
  static const _limit = ConnectionRequest.longestIntroduction;
  static const _lines = 4;

  final _note = TextEditingController();
  var _isBusy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    final note = _note.text.trim();
    AppException? refusal;
    try {
      await widget.onSend(note.isEmpty ? null : note);
    } on AppException catch (error) {
      refusal = error;
    }
    if (!mounted) return;
    if (refusal == null || !_canBeCorrected(refusal)) {
      Navigator.of(context).pop((refusal: refusal));
      return;
    }
    final strings = AppLocalizations.of(context);
    final error = refusal.code == 'contact_details_not_allowed'
        ? strings.meetNoteContact
        : actionFailureText(refusal, strings);
    setState(() {
      _isBusy = false;
      _error = error;
    });
  }

  /// Whether sending again can help, after a change or by itself.
  static bool _canBeCorrected(AppException error) =>
      isAboutText(error) ||
      isAboutConnection(error) ||
      error.failure == AppFailure.unexpected;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final secondary = AppPanelColors.of(context).secondary;
    final used = _note.text.length;
    final error = _error;
    return SheetBody(
      title: strings.meetNoteTitle(widget.name),
      children: [
        Semantics(
          label: strings.meetNoteTitle(widget.name),
          child: TextField(
            controller: _note,
            enabled: !_isBusy,
            minLines: _lines,
            maxLines: _lines + 2,
            textCapitalization: TextCapitalization.sentences,
            // The backend counts the same way.
            inputFormatters: [LengthLimitingTextInputFormatter(_limit)],
            onChanged: (_) => setState(() => _error = null),
            style: AppTypography.body.style(scheme.onSurface),
            decoration: InputDecoration(
              hintText: strings.meetNoteEmpty,
              hintStyle: AppTypography.body.style(secondary),
              filled: true,
              // A sheet has the colour of a card in dark mode.
              fillColor: scheme.surfaceContainerHighest,
              contentPadding: const EdgeInsets.all(AppSpacing.medium),
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Semantics(
          liveRegion: error != null,
          child: Text(
            error ??
                (used == 0
                    ? strings.meetNoteHint(_limit)
                    : strings.meetNoteCount(used, _limit)),
            style: error == null
                ? AppTypography.footnote.style(secondary)
                : AppTypography.footnote
                      .withWeight(FontWeight.w600)
                      .style(scheme.error),
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        WeCanButton(
          label: strings.meetSendRequest,
          loading: _isBusy,
          onPressed: error == null ? _send : null,
        ),
        const SizedBox(height: AppSpacing.small),
        Text(
          strings.meetNoteDays(widget.name, ConnectionRequest.waits.inDays),
          textAlign: TextAlign.center,
          style: AppTypography.footnote.style(secondary),
        ),
      ],
    );
  }
}
