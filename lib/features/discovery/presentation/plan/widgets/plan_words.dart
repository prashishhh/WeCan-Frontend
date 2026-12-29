import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_colors.dart';
import 'package:we_can/features/discovery/presentation/widgets/small_link.dart';

/// One detail of a plan, such as "Where". With [link] a tap opens it.
typedef PlanFact = ({String label, String value, Uri? link});

/// What the host wrote about a plan.
class PlanAbout extends StatelessWidget {
  const PlanAbout(this.words, {required this.colors, super.key});

  final String words;
  final PlanColors colors;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.medium),
    child: Text(words, style: AppTypography.body.style(colors.quiet)),
  );
}

/// The details of a plan, one line for each: what it is on the left, and
/// the answer beside it. With large text the answer goes below.
class PlanFacts extends StatelessWidget {
  const PlanFacts(
    this.facts, {
    required this.colors,
    this.onOpenLink,
    super.key,
  });

  final List<PlanFact> facts;
  final PlanColors colors;

  /// Null where nothing can be opened yet.
  final ValueChanged<Uri>? onOpenLink;

  static const _labelWidth = 72.0;
  static const _largeText = 1.5;

  @override
  Widget build(BuildContext context) {
    final isLarge = MediaQuery.textScalerOf(context).scale(1) >= _largeText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (:label, :value, :link) in facts)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.small),
            child: MergeSemantics(
              child: Flex(
                direction: isLarge ? Axis.vertical : Axis.horizontal,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: isLarge
                          ? 0
                          : MediaQuery.textScalerOf(context).scale(_labelWidth),
                    ),
                    child: Text(
                      label,
                      style: AppTypography.callout.style(colors.quiet),
                    ),
                  ),
                  if (isLarge)
                    _value(value, link)
                  else
                    Expanded(child: _value(value, link)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _value(String value, Uri? link) => link == null
      ? Text(
          value,
          style: AppTypography.callout
              .withWeight(FontWeight.w600)
              .style(colors.words),
        )
      : Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: SmallLink(
            label: value,
            onPanel: colors.isOnNavy,
            onTap: () => onOpenLink?.call(link),
          ),
        );
}

/// What the person should know about how a plan stands.
class PlanNote extends StatelessWidget {
  const PlanNote(this.title, {required this.colors, this.body, super.key});

  final String title;
  final String? body;
  final PlanColors colors;

  @override
  Widget build(BuildContext context) {
    final body = this.body;
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.extraSmall,
        bottom: AppSpacing.medium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.extraSmall,
        children: [
          Text(title, style: AppTypography.title3.style(colors.words)),
          if (body != null)
            Text(body, style: AppTypography.callout.style(colors.quiet)),
        ],
      ),
    );
  }
}
