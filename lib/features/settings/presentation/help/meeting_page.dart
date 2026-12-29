import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/settings/presentation/help/advice_page.dart';

/// How to meet somebody new without taking a risk.
class MeetingPage extends StatelessWidget {
  const MeetingPage({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AdvicePage(
      title: strings.helpMeeting,
      onBack: onBack,
      advice: [
        (title: strings.helpMeet1, body: strings.helpMeet1Body),
        (title: strings.helpMeet2, body: strings.helpMeet2Body),
        (title: strings.helpMeet3, body: strings.helpMeet3Body),
        (title: strings.helpMeet4, body: strings.helpMeet4Body),
      ],
    );
  }
}
