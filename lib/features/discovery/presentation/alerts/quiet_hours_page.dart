import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock_text.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/inputs/time_sheet.dart';
import 'package:we_can/design_system/widgets/layout/answer_row.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/load_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/layout/switch_row.dart';
import 'package:we_can/features/discovery/domain/quiet_hours.dart';
import 'package:we_can/features/discovery/presentation/alerts/alerts_controller.dart';
import 'package:we_can/features/discovery/presentation/alerts/setting_saver.dart';

/// From when until when the person's phones stay silent.
class QuietHoursPage extends ConsumerStatefulWidget {
  const QuietHoursPage({
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<QuietHoursPage> createState() => _QuietHoursPageState();
}

class _QuietHoursPageState extends ConsumerState<QuietHoursPage>
    with SettingSaver {
  AppLocalizations get _strings => AppLocalizations.of(context);

  @override
  void endSession() => widget.onSessionEnded();

  Future<void> _save(QuietHours hours) =>
      save(() => ref.read(quietHoursProvider.notifier).save(hours));

  /// Asks for one of the two times. The day of the wheels means nothing.
  Future<void> _choose(
    String title,
    WallTime time,
    QuietHours Function(QuietHours hours, WallTime time) change,
  ) async {
    final chosen = await showTimeSheet(
      context,
      title: title,
      doneLabel: _strings.done,
      initial: DateTime(2000, 1, 1, time.hour, time.minute),
    );
    final now = ref.read(quietHoursProvider).value;
    if (chosen == null || !mounted || now == null) return;
    final next = change(now, (hour: chosen.hour, minute: chosen.minute));
    next.isValid ? await _save(next) : say(_strings.quietSame);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(quietHoursProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    return LoadPage(
      title: _strings.quietTitle,
      value: ref.watch(quietHoursProvider),
      onRetry: () => ref.invalidate(quietHoursProvider),
      onBack: widget.onBack,
      builder: _page,
    );
  }

  Widget _page(QuietHours hours) {
    final strings = _strings;
    String text(WallTime time) =>
        clockText(context, hour: time.hour, minute: time.minute);
    return AskPage(
      title: strings.quietTitle,
      isStep: true,
      onBack: widget.onBack,
      children: [
        SwitchRow(
          title: strings.quietSwitch,
          value: hours.isOn,
          onChanged: (isOn) => _save(hours.copyWith(isOn: isOn)),
        ),
        const SizedBox(height: AppSpacing.large),
        if (hours.isOn) ...[
          AnswerRow(
            label: strings.quietFrom,
            value: text(hours.from),
            isLarge: true,
            onTap: () => _choose(
              strings.quietFromTitle,
              hours.from,
              (hours, time) => hours.copyWith(from: time),
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          AnswerRow(
            label: strings.quietUntil,
            value: text(hours.until),
            isLarge: true,
            onTap: () => _choose(
              strings.quietUntilTitle,
              hours.until,
              (hours, time) => hours.copyWith(until: time),
            ),
          ),
          const SizedBox(height: AppSpacing.large),
        ],
        PageInset(
          child: Text(
            hours.isOn ? strings.quietThrough : strings.quietOffBody,
            style: (hours.isOn ? AppTypography.callout : AppTypography.body)
                .style(AppPanelColors.of(context).secondary),
          ),
        ),
      ],
    );
  }
}
