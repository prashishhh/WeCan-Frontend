import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/presentation/make_opportunity/opportunity_answers.dart';
import 'package:we_can/features/discovery/presentation/questions/note_field.dart';

/// The second question of an opportunity: its title and text, as large as
/// others will read them.
class OpportunityWordsStep extends StatelessWidget {
  const OpportunityWordsStep({
    required this.form,
    required this.title,
    required this.description,
    required this.refusal,
    required this.onChanged,
    super.key,
  });

  final OpportunityForm form;
  final TextEditingController title;
  final TextEditingController description;

  /// What the backend refused in these words.
  final OpportunityRefusal? refusal;
  final ValueChanged<OpportunityForm> onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final refusal = this.refusal;
    String? about(String field) =>
        refusal?.field == field ? refusal?.message : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageInset(
          child: NoteField(
            controller: title,
            enabled: true,
            error: about('title'),
            onChanged: () => onChanged(form.copyWith(title: title.text)),
            hint: strings.opportunityTitleHint,
            // The question itself stands in the empty field.
            help: form.title.isEmpty
                ? strings.opportunityTitleLimit
                : strings.opportunityTitleHelp,
            look: NoteLook.headline,
            limit: OpportunityLimits.title,
            isOneLine: true,
          ),
        ),
        const SizedBox(height: AppSpacing.large),
        PageInset(
          child: NoteField(
            controller: description,
            enabled: true,
            error: about('description'),
            onChanged: () =>
                onChanged(form.copyWith(description: description.text)),
            hint: strings.opportunityWordsHint,
            help: form.description.isEmpty
                ? strings.opportunityWordsLimit
                : strings.opportunityWordsHelp,
            look: NoteLook.words,
            limit: OpportunityLimits.description,
          ),
        ),
      ],
    );
  }
}
