import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/widgets/inputs/headline_field.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/features/users/domain/account_names.dart';
import 'package:we_can/features/users/presentation/names/name_saver.dart';
import 'package:we_can/features/users/presentation/names/widgets/name_question.dart';

/// Changes the name everyone sees.
class ChangeNamePage extends ConsumerStatefulWidget {
  const ChangeNamePage({
    required this.names,
    required this.onClose,
    required this.onSessionEnded,
    super.key,
  });

  final AccountNames names;
  final VoidCallback onClose;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<ChangeNamePage> createState() => _ChangeNamePageState();
}

class _ChangeNamePageState extends ConsumerState<ChangeNamePage>
    with NameSaver {
  // The name others see after the team took one away is not theirs.
  late final _name = TextEditingController(
    text: widget.names.needsDisplayName ? '' : widget.names.displayName,
  );

  /// Null while the name was not refused.
  String? _refusal;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void close() => widget.onClose();

  Future<void> _save() async {
    final strings = AppLocalizations.of(context);
    final refusal = await saveName(
      (names) => names.changeDisplayName(_name.text.trim()),
      done: strings.namesNameChanged,
    );
    if (refusal == null || !mounted) return;
    setState(
      () => _refusal = refusal.code == 'invalid_display_name'
          ? strings.namesNameInvalid
          : strings.namesNameNotAllowed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final name = _name.text.trim();
    final refusal = _refusal;
    final canSave =
        refusal == null && name.isNotEmpty && name != widget.names.displayName;
    return NameQuestion(
      label: strings.namesName,
      isBusy: isSaving,
      onClose: widget.onClose,
      onSave: canSave ? _save : null,
      field: HeadlineField(
        controller: _name,
        label: strings.namesName,
        isName: true,
        autofocus: true,
        enabled: !isSaving,
        longest: AccountNames.longestDisplayName,
        capitalization: TextCapitalization.words,
        autofillHints: const [AutofillHints.nickname],
        onChanged: () => setState(() => _refusal = null),
      ),
      hint: refusal == null
          ? AskHint(strings.namesNameWait)
          : AskHint(refusal, tone: HintTone.bad),
    );
  }
}
