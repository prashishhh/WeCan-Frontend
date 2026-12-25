import 'package:cupertino_ui/cupertino_ui.dart'
    show
        ChangeReportingBehavior,
        CupertinoDatePicker,
        CupertinoDatePickerMode,
        CupertinoTextThemeData,
        CupertinoTheme,
        CupertinoThemeData;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// A date of birth field: a box that shows the chosen date and, when
/// tapped, opens the iPhone-style month, day and year wheels below it.
class BirthDateField extends StatelessWidget {
  const BirthDateField({
    required this.label,
    required this.hint,
    required this.value,
    required this.open,
    required this.onToggle,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    required this.initialDate,
    this.error,
    super.key,
  });

  final String label;

  /// Shown in the box before a date is chosen.
  final String hint;
  final DateTime? value;

  /// Whether the wheels are showing.
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<DateTime> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;

  /// Where the wheels start before a date is chosen.
  final DateTime initialDate;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final date = value;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final text = date == null ? null : DateFormat.yMMMMd(locale).format(date);
    final borderColor = error != null
        ? scheme.error
        : open
        ? scheme.primary
        : scheme.outline;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        const SizedBox(height: AppSpacing.small),
        Semantics(
          button: true,
          label: label,
          value: text,
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onToggle,
            child: AnimatedContainer(
              duration: AppMotion.reduced(context)
                  ? Duration.zero
                  : AppMotion.fast,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.medium,
                vertical: AppSpacing.medium,
              ),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.medium),
                border: Border.all(
                  color: borderColor,
                  width: open || error != null ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      text ?? hint,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: text == null ? scheme.onSurfaceVariant : null,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (error case final message?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.small),
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ),
        AnimatedSize(
          duration: AppMotion.reduced(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: open
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.medium),
                  child: SizedBox(
                    height: 200,
                    // The wheels use the app's font and colours.
                    child: CupertinoTheme(
                      data: CupertinoThemeData(
                        brightness: theme.brightness,
                        textTheme: CupertinoTextThemeData(
                          dateTimePickerTextStyle: theme.textTheme.titleLarge
                              ?.copyWith(color: scheme.onSurface),
                        ),
                      ),
                      // Its own layer, so the wheels repaint alone while
                      // they spin.
                      child: RepaintBoundary(
                        child: CupertinoDatePicker(
                          mode: CupertinoDatePickerMode.date,
                          // Reports the date once the wheels stop, as iOS
                          // does, so the screen is not rebuilt on every
                          // frame of the scroll.
                          changeReportingBehavior:
                              ChangeReportingBehavior.onScrollEnd,
                          initialDateTime: date ?? initialDate,
                          minimumDate: firstDate,
                          maximumDate: lastDate,
                          onDateTimeChanged: onChanged,
                        ),
                      ),
                    ),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
