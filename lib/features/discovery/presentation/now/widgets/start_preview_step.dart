import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_details.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/free_person_entry.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_entry.dart';

/// The last step of "I'm free": the row that others will see, before
/// anybody sees it.
class StartPreviewStep extends StatelessWidget {
  const StartPreviewStep({
    required this.details,
    required this.ownPhoto,
    required this.now,
    required this.text,
    required this.isBusy,
    required this.onStart,
    required this.onBack,
    super.key,
  });

  final NowDetails details;
  final String? ownPhoto;
  final DateTime now;
  final DiscoveryText text;
  final bool isBusy;
  final VoidCallback onStart;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final ends = text.time(details.endsAt);
    final left = details.leftAt(now);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageBar(title: strings.nowPreviewTitle, onBack: onBack),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: _inset(
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          NowEntry(
                            headline: details.headline(strings),
                            name: strings.nowYou,
                            detail: details.about(strings),
                            face: NowFaceAndTime(
                              photo: ownPhoto,
                              fraction: details.ringAt(now),
                              left: nowShortLeft(left, strings),
                              label: text.timeLeft(left),
                            ),
                            actions: const [],
                          ),
                          Text(
                            switch (details.audience) {
                              NowAudience.nearby => strings.nowPreviewNearby(
                                details.area.name,
                                ends,
                              ),
                              NowAudience.connections =>
                                strings.nowPreviewConnections(ends),
                            },
                            style: AppTypography.subheadline.style(
                              AppPanelColors.of(context).secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.medium),
              child: _inset(
                SizedBox(
                  width: double.infinity,
                  child: WeCanButton(
                    label: strings.nowImFree,
                    loading: isBusy,
                    onPressed: onStart,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _inset(Widget child) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
        child: child,
      ),
    ),
  );
}
