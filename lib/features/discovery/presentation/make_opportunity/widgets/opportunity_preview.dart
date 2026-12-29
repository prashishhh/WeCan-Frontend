import 'package:material_ui/material_ui.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/opportunity/opportunity_text.dart';
import 'package:we_can/features/discovery/presentation/opportunity/widgets/letter.dart';
import 'package:we_can/features/discovery/presentation/opportunity/widgets/letter_parts.dart';
import 'package:we_can/features/discovery/presentation/opportunity/widgets/letter_toolbar.dart';

/// The opportunity as others will see it, before anybody does.
class OpportunityPreview extends StatelessWidget {
  const OpportunityPreview({
    required this.form,
    required this.name,
    required this.photo,
    required this.text,
    required this.isBusy,
    required this.onSend,
    required this.onSave,
    required this.onBack,
    super.key,
  });

  /// With an answer to every question.
  final OpportunityForm form;

  /// The person's own.
  final String name;
  final String? photo;
  final DiscoveryText text;
  final bool isBusy;

  /// Sends it to the team.
  final VoidCallback onSend;

  /// Keeps it as a draft.
  final VoidCallback onSave;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    return Letter(
      toolbar: LetterToolbar(
        title: strings.opportunityWhatOthersSee,
        onBack: onBack,
      ),
      sender: (name: name, photo: photo, onTap: null),
      category: form.category!.name,
      title: form.title.trim(),
      words: form.description.trim(),
      facts: opportunityFacts(
        arrangement: form.arrangement,
        area: form.area,
        skills: form.skills,
        community: form.community,
        closes: switch (form.deadline) {
          final day? => text.date(day),
          null => strings.opportunityClosesLater,
        },
        strings: strings,
      ),
      buttons: [
        LetterButton(
          label: strings.opportunitySendTeam,
          isMain: true,
          isBusy: isBusy,
          onTap: onSend,
        ),
        LetterButton(
          label: strings.opportunitySaveDraft,
          isBusy: isBusy,
          onTap: onSave,
        ),
        LetterTip(strings.opportunityTeamLooks),
      ],
    );
  }
}
