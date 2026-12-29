import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/clock_text.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/answer_row.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/load_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/alert_settings.dart';
import 'package:we_can/features/discovery/domain/quiet_hours.dart';
import 'package:we_can/features/discovery/presentation/alerts/alerts_controller.dart';
import 'package:we_can/features/discovery/presentation/alerts/setting_saver.dart';

/// What should reach the person's phones, and when nothing should. Each
/// change is saved at once.
class AlertsPage extends ConsumerStatefulWidget {
  const AlertsPage({
    required this.onQuietHours,
    required this.onBack,
    required this.onSessionEnded,
    super.key,
  });

  final VoidCallback onQuietHours;
  final VoidCallback onBack;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends ConsumerState<AlertsPage> with SettingSaver {
  @override
  void endSession() => widget.onSessionEnded();

  void _toggle(AlertSettings settings, AlertGroup group) {
    unawaited(AppHaptics.tap());
    unawaited(
      save(
        () => ref
            .read(alertSettingsProvider.notifier)
            .save(settings.toggled(group)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    ref.listen(alertSettingsProvider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final hours = ref.watch(quietHoursProvider).value;
    return LoadPage(
      title: strings.settingsAlerts,
      value: ref.watch(alertSettingsProvider),
      onRetry: () => ref.invalidate(alertSettingsProvider),
      onBack: widget.onBack,
      builder: (settings) => AskPage(
        title: strings.settingsAlerts,
        hint: AskHint(strings.alertsHint),
        isStep: true,
        onBack: widget.onBack,
        children: [
          for (final group in AlertGroup.values)
            _Word(
              word: strings.alertGroup(group.name),
              isOn: settings.wants(group),
              onTap: () => _toggle(settings, group),
            ),
          const SizedBox(height: AppSpacing.large),
          AnswerRow(
            label: strings.quietTitle,
            value: hours == null ? strings.wayChange : _quiet(hours, strings),
            onTap: widget.onQuietHours,
          ),
        ],
      ),
    );
  }

  String _quiet(QuietHours hours, AppLocalizations strings) {
    if (!hours.isOn) return strings.settingsOff;
    String text(WallTime time) =>
        clockText(context, hour: time.hour, minute: time.minute, isShort: true);
    return strings.quietFromUntil(text(hours.from), text(hours.until));
  }
}

/// A word that is lit with a check while it is on.
class _Word extends StatelessWidget {
  const _Word({required this.word, required this.isOn, required this.onTap});

  final String word;
  final bool isOn;
  final VoidCallback onTap;

  static const _maxScale = 1.6;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Pressable(
      onTap: onTap,
      selected: isOn,
      child: PageInset(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxScale,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      word,
                      style: AppTypography.title1
                          .withWeight(FontWeight.w700)
                          .style(
                            isOn ? color : AppPanelColors.of(context).secondary,
                          ),
                    ),
                  ),
                  if (isOn) AppIcon(AppIcons.check, color: color),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
