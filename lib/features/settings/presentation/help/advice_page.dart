import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/layout/titled_text.dart';

/// A page of short advice to read, each with a line that explains it.
class AdvicePage extends StatelessWidget {
  const AdvicePage({
    required this.title,
    required this.advice,
    required this.onBack,
    super.key,
  });

  final String title;
  final List<({String title, String body})> advice;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => AskPage(
    title: title,
    isStep: true,
    onBack: onBack,
    children: [
      PageInset(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.large,
          children: [
            for (final one in advice)
              TitledText(title: one.title, body: one.body),
          ],
        ),
      ),
    ],
  );
}
