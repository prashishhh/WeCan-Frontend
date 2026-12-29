import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/presentation/opportunity/opportunity_text.dart';
import 'package:we_can/features/discovery/presentation/opportunity/widgets/letter_toolbar.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// Who wrote a [Letter].
typedef LetterSender = ({String name, String? photo, VoidCallback? onTap});

/// An opportunity as a letter from one person: who writes, what they are
/// looking for in the largest words, and what they have to say. What does
/// not fit scrolls, and [buttons] stay at the lower edge, unless very large
/// text needs the room.
class Letter extends StatelessWidget {
  const Letter({
    required this.toolbar,
    required this.sender,
    required this.category,
    required this.title,
    this.isOver = false,
    this.note,
    this.words,
    this.facts = const [],
    this.buttons = const [],
    super.key,
  });

  final LetterToolbar toolbar;
  final LetterSender sender;
  final String category;
  final String title;

  /// Takes the colour from the title of one that is closed.
  final bool isOver;

  /// How the person stands with it, between the title and the words.
  final Widget? note;

  /// Null while they load.
  final String? words;
  final List<LetterFact> facts;

  /// Each one fills the width.
  final List<Widget> buttons;

  static const _face = 64.0;
  static const _maxTitleScale = 1.2;
  static const _veryLargeText = 2.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final secondary = AppPanelColors.of(context).secondary;
    final isDark = scheme.brightness == Brightness.dark;
    final words = this.words;
    // Several buttons in very large text leave no room for the letter.
    final isLong =
        buttons.length > 1 &&
        MediaQuery.textScalerOf(context).scale(1) >= _veryLargeText;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            toolbar,
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.mediumLarge,
                ),
                child: PageInset(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sender(context),
                      const SizedBox(height: AppSpacing.mediumLarge),
                      Semantics(
                        header: true,
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: _maxTitleScale,
                          child: Text(
                            title,
                            style: AppTypography.dial.style(
                              isOver
                                  ? secondary
                                  : isDark
                                  ? scheme.onSurface
                                  : scheme.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.medium),
                      if (note case final note?) ...[
                        note,
                        const SizedBox(height: AppSpacing.medium),
                      ],
                      if (words != null)
                        Text(
                          words,
                          style: AppTypography.body.style(scheme.onSurface),
                        ),
                      if (facts.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.large),
                        for (final fact in facts) _LetterLine(fact),
                      ],
                      if (buttons.isNotEmpty && isLong) _buttons(),
                    ],
                  ),
                ),
              ),
            ),
            if (buttons.isNotEmpty && !isLong) PageInset(child: _buttons()),
          ],
        ),
      ),
    );
  }

  Widget _buttons() => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.smallMedium),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.small,
      children: buttons,
    ),
  );

  Widget _sender(BuildContext context) => Pressable(
    onTap: sender.onTap,
    radius: AppRadius.medium,
    child: Row(
      spacing: AppSpacing.medium,
      children: [
        LetterFace(photo: sender.photo, name: sender.name, size: _face),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                sender.name,
                style: AppTypography.title3
                    .withWeight(FontWeight.w700)
                    .style(Theme.of(context).colorScheme.onSurface),
              ),
              Text(
                category,
                style: AppTypography.subheadline.style(
                  AppPanelColors.of(context).secondary,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _LetterLine extends StatelessWidget {
  const _LetterLine(this.fact);

  final LetterFact fact;

  static const _label = 100.0;

  /// With large text the answer stands below its label.
  static const _largeText = 1.3;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      fact.label,
      style: AppTypography.callout.style(AppPanelColors.of(context).secondary),
    );
    final value = Text(
      fact.value,
      style: AppTypography.callout
          .withWeight(FontWeight.w600)
          .style(Theme.of(context).colorScheme.onSurface),
    );
    final isStacked = MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.small),
      child: MergeSemantics(
        child: isStacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [label, value],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: _label, child: label),
                  Expanded(child: value),
                ],
              ),
      ),
    );
  }
}
