import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/item/item_facts.dart';
import 'package:we_can/features/discovery/presentation/item/item_header.dart';

/// The words of the page. While [details] load, what the card already said
/// stands here alone.
class ItemContent extends StatelessWidget {
  const ItemContent({
    required this.item,
    required this.details,
    required this.hasPhoto,
    required this.text,
    required this.onOpenLink,
    super.key,
  });

  final DiscoveryItem item;
  final ItemDetails? details;
  final bool hasPhoto;
  final DiscoveryText text;
  final ValueChanged<Uri> onOpenLink;

  /// A longer text is easier to read from a straight edge.
  static const _longestCentred = 180;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final details = this.details;
    final subtitle = subtitleOf(item, text);
    final about = details == null ? '' : aboutOf(details).trim();
    final byLine = details == null ? null : byLineOf(details, text);
    final closesAt = switch (item) {
      Opportunity(:final closesAt) => closesAt,
      _ => null,
    };
    final credit = details is PlaceDetails && hasPhoto
        ? details.coverCredit
        : null;
    return Column(
      children: [
        if (credit != null)
          PanelLink(label: credit.text, onTap: () => onOpenLink(credit.url)),
        if (!hasPhoto && item is! Opportunity && item is! Place) ...[
          ItemMark(item: item, text: text),
          const SizedBox(height: AppSpacing.smallMedium),
        ],
        Semantics(
          header: true,
          child: Text(
            titleOf(item),
            textAlign: TextAlign.center,
            style: AppTypography.display.style(colors.onFeature),
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.small),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTypography.callout
                .withWeight(FontWeight.w600)
                .style(colors.onFeature),
          ),
        ],
        if (about.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.smallMedium),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.small),
            child: Text(
              about,
              textAlign: about.length > _longestCentred || about.contains('\n')
                  ? TextAlign.start
                  : TextAlign.center,
              style: AppTypography.callout.style(colors.onFeatureSecondary),
            ),
          ),
        ],
        if (byLine != null) ...[
          const SizedBox(height: AppSpacing.mediumLarge),
          _ByLine(face: _face(details), hasFace: _hasFace, text: byLine),
        ],
        if (details != null)
          for (final fact in factsOf(details, text))
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.medium),
              child: _Fact(fact: fact, onOpenLink: onOpenLink),
            ),
        if (closesAt != null) ...[
          const SizedBox(height: AppSpacing.medium),
          Text(
            text.strings.opportunityCloses(text.date(closesAt)),
            style: AppTypography.subheadline
                .withWeight(FontWeight.w600)
                .style(colors.onFeature),
          ),
        ],
      ],
    );
  }

  /// Plans show the face of whoever runs them.
  bool get _hasFace => item is Activity || item is Event;

  static String? _face(ItemDetails? details) => switch (details) {
    ActivityDetails(:final item) => item.hostPhoto?.small,
    EventDetails(:final organizerPhoto) => organizerPhoto?.small,
    _ => null,
  };
}

class _ByLine extends StatelessWidget {
  const _ByLine({
    required this.face,
    required this.hasFace,
    required this.text,
  });

  final String? face;
  final bool hasFace;
  final String text;

  static const _size = 32.0;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: AppSpacing.small,
    children: [
      if (hasFace) Avatar(photo: face, size: _size),
      Flexible(
        child: Text(
          text,
          textAlign: hasFace ? TextAlign.start : TextAlign.center,
          style: AppTypography.subheadline.style(
            AppPanelColors.of(context).onFeature,
          ),
        ),
      ),
    ],
  );
}

class _Fact extends StatelessWidget {
  const _Fact({required this.fact, required this.onOpenLink});

  final ItemFact fact;
  final ValueChanged<Uri> onOpenLink;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final link = fact.link;
    return MergeSemantics(
      child: Column(
        children: [
          Text(
            fact.label,
            style: AppTypography.footnote.style(colors.onFeatureSecondary),
          ),
          if (link != null)
            PanelLink(label: fact.value, onTap: () => onOpenLink(link))
          else
            Text(
              fact.value,
              textAlign: TextAlign.center,
              style: AppTypography.callout
                  .withWeight(FontWeight.w500)
                  .style(colors.onFeature),
            ),
        ],
      ),
    );
  }
}

/// A small underlined link on the navy panel, such as a credit.
class PanelLink extends StatelessWidget {
  const PanelLink({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = AppPanelColors.of(context).onFeatureSecondary;
    return Pressable(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        alignment: Alignment.center,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.footnote
              .style(color)
              .copyWith(
                decoration: TextDecoration.underline,
                decorationColor: color,
              ),
        ),
      ),
    );
  }
}
