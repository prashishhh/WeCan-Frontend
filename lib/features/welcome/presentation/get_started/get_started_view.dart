import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/brand/we_can_wordmark.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/features/welcome/presentation/get_started/widgets/legal_notice.dart';

/// Lays out Get Started: the logo above the wordmark in the middle, and the
/// legal notice with Continue at the bottom.
///
/// The logo arrives as [logoSlot], where the launch animation lands it.
/// [onContinue] is null while completing, which disables the button.
class GetStartedView extends StatelessWidget {
  const GetStartedView({
    required this.logoSlot,
    required this.onContinue,
    super.key,
  });

  final Widget logoSlot;
  final VoidCallback? onContinue;

  /// Largest width of the centred content, for tablets and landscape.
  static const _maxContentWidth = 420.0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final wordmarkWidth = (screenWidth * .54).clamp(180.0, 260.0);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenEdge,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    // Centred in the free space; scrolls only when large
                    // text leaves too little room.
                    child: LayoutBuilder(
                      builder: (context, space) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: space.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              logoSlot,
                              // The wordmark already adds touch room above.
                              const SizedBox(height: AppSpacing.small),
                              Semantics(
                                header: true,
                                child: WeCanWordmark(
                                  width: wordmarkWidth,
                                  semanticLabel: strings.appName,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const LegalNotice(),
                  const SizedBox(height: AppSpacing.mediumLarge),
                  WeCanButton(
                    label: strings.continueAction,
                    kind: WeCanButtonKind.dark,
                    onPressed: onContinue,
                  ),
                  const SizedBox(height: AppSpacing.small),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
