import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/time_ring.dart';
import 'package:we_can/design_system/widgets/inputs/word_chip.dart';
import 'package:we_can/design_system/widgets/layout/app_sheet.dart';
import 'package:we_can/features/discovery/domain/now_details.dart';
import 'package:we_can/features/discovery/domain/now_time.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';

/// Asks how much longer the person stays free. Returns the new whole length
/// of the session in minutes, counted from its start, as the backend wants
/// it.
Future<int?> showMoreTimeSheet(
  BuildContext context, {
  required NowDetails details,
  required DateTime now,
  required DiscoveryText text,
}) => showAppSheet<int>(
  context,
  builder: (context) => _MoreTimeSheet(details: details, now: now, text: text),
);

class _MoreTimeSheet extends StatefulWidget {
  const _MoreTimeSheet({
    required this.details,
    required this.now,
    required this.text,
  });

  /// Has at least one longer length.
  final NowDetails details;
  final DateTime now;
  final DiscoveryText text;

  @override
  State<_MoreTimeSheet> createState() => _MoreTimeSheetState();
}

class _MoreTimeSheetState extends State<_MoreTimeSheet> {
  static const _ring = 200.0;

  late int _length = widget.details.longerLengths.first;

  @override
  Widget build(BuildContext context) {
    final strings = widget.text.strings;
    final details = widget.details;
    final colors = AppPanelColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final endsAt = details.endsAtWith(_length);
    final left = endsAt.difference(widget.now);
    return SheetBody(
      title: strings.nowMoreTimeTitle,
      children: [
        const SizedBox(height: AppSpacing.small),
        Center(
          child: Semantics(
            liveRegion: true,
            child: TimeRing(
              fraction: (left.inSeconds / NowTime.longest.inSeconds).clamp(
                0.0,
                1.0,
              ),
              size: _ring,
              stroke: TimeRing.wideStroke,
              color: scheme.primary,
              track: scheme.surfaceContainerHighest,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    Text(
                      nowShortLeft(left, strings),
                      style: AppTypography.title1
                          .withWeight(FontWeight.w700)
                          .style(scheme.onSurface),
                    ),
                    Text(
                      strings.nowUntilShort(widget.text.time(endsAt)),
                      style: AppTypography.subheadline.style(colors.secondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.medium),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.small,
          children: [
            for (final length in details.longerLengths)
              WordChip(
                label: switch (length - details.minutes) {
                  60 => strings.nowAddHour,
                  90 => strings.nowAddHourAndHalf,
                  final more => strings.nowAddMinutes(more),
                },
                onSheet: true,
                isChosen: length == _length,
                onTap: () => setState(() => _length = length),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.medium),
        WeCanButton(
          label: strings.nowAddTime,
          onPressed: () => Navigator.of(context).pop(_length),
        ),
        const SizedBox(height: AppSpacing.smallMedium),
        Text(
          strings.nowMoreTimeHint,
          textAlign: TextAlign.center,
          style: AppTypography.footnote.style(colors.secondary),
        ),
      ],
    );
  }
}
