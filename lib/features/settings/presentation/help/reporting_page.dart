import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/features/settings/presentation/help/advice_page.dart';

/// Where to report somebody or something, and what happens then.
class ReportingPage extends StatelessWidget {
  const ReportingPage({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AdvicePage(
      title: strings.helpReport,
      onBack: onBack,
      advice: [
        (title: strings.helpReport1, body: strings.helpReport1Body),
        (title: strings.helpReport2, body: strings.helpReport2Body),
        (title: strings.helpReport3, body: strings.helpReport3Body),
      ],
    );
  }
}
