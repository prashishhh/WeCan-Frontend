import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_colors.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/feedback/press_feedback.dart';

/// The look of a [WeCanButton], chosen by how important its action is.
enum WeCanButtonKind {
  /// Navy pill: the one main action on a screen.
  primary,

  /// Ink pill (near-black; light in dark mode): a main action where the
  /// screen's design calls for black instead of navy.
  dark,

  /// Outlined pill: an alternative action.
  secondary,

  /// Grey pill with text-coloured label: a quiet action.
  tonal,

  /// White pill with a thin border, in light and dark mode: "Continue with
  /// Apple" and "Continue with Google", whose brand rules set the colours.
  provider,

  /// White pill: the main action on the navy panel or over a photo.
  onFeature,

  /// See-through white pill: what is already done, on the same panels.
  onFeatureQuiet,

  /// Navy text only: links such as "Forgot password?".
  text,

  /// White text only, for a lesser step on the navy panel.
  onFeatureText,

  /// Red pill: takes something away for good. Only where the person is
  /// asked whether they are sure.
  danger,

  /// Red text only: leads to such a question.
  dangerText,
}

/// The app's button: themed Material buttons with Apple-style press feedback
/// (shrink and dim, no ripple) and a light tap vibration on main actions.
class WeCanButton extends StatefulWidget {
  const WeCanButton({
    required this.label,
    required this.onPressed,
    this.kind = WeCanButtonKind.primary,
    this.icon,
    this.iconGap = AppSpacing.small,
    this.loading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final WeCanButtonKind kind;

  /// Optional icon before the label, such as a sign-in provider's logo.
  /// Sized by the caller; 20 logical pixels suits the label.
  final Widget? icon;

  /// Space between [icon] and the label. Zero suits artwork that brings its
  /// own margins.
  final double iconGap;

  /// Shows a spinner in place of the label and ignores taps while work
  /// runs. The button keeps its size and its label for screen readers.
  final bool loading;

  @override
  State<WeCanButton> createState() => _WeCanButtonState();
}

class _WeCanButtonState extends State<WeCanButton> {
  final _states = WidgetStatesController();
  var _pressed = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStates);
  }

  void _onStates() {
    final pressed = _states.value.contains(WidgetState.pressed);
    if (pressed != _pressed) setState(() => _pressed = pressed);
  }

  @override
  void dispose() {
    _states
      ..removeListener(_onStates)
      ..dispose();
    super.dispose();
  }

  void _handlePressed() {
    if (widget.kind == WeCanButtonKind.primary ||
        widget.kind == WeCanButtonKind.dark ||
        widget.kind == WeCanButtonKind.onFeature) {
      AppHaptics.tap();
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    // While loading the button keeps its enabled colours, so the spinner
    // sits on the same fill; taps are absorbed below instead.
    final onPressed = widget.onPressed == null ? null : _handlePressed;
    final scheme = Theme.of(context).colorScheme;
    final panel = AppPanelColors.of(context);
    final spinnerColor = switch (widget.kind) {
      WeCanButtonKind.primary => scheme.onPrimary,
      WeCanButtonKind.dark => scheme.onInverseSurface,
      WeCanButtonKind.provider => AppColors.providerInk,
      WeCanButtonKind.onFeature => panel.feature,
      WeCanButtonKind.onFeatureQuiet ||
      WeCanButtonKind.onFeatureText => panel.onFeature,
      WeCanButtonKind.danger => scheme.onError,
      _ => scheme.onSurface,
    };
    final icon = widget.icon;
    final content = icon == null
        ? Text(widget.label, textAlign: TextAlign.center)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(child: icon),
              SizedBox(width: widget.iconGap),
              Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
            ],
          );
    final label = !widget.loading
        ? content
        : Semantics(
            label: widget.label,
            excludeSemantics: true,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(opacity: 0, child: content),
                SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: spinnerColor,
                  ),
                ),
              ],
            ),
          );
    final button = switch (widget.kind) {
      WeCanButtonKind.primary => FilledButton(
        onPressed: onPressed,
        statesController: _states,
        child: label,
      ),
      WeCanButtonKind.dark => FilledButton(
        onPressed: onPressed,
        statesController: _states,
        style: FilledButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.inverseSurface,
          foregroundColor: Theme.of(context).colorScheme.onInverseSurface,
        ),
        child: label,
      ),
      WeCanButtonKind.secondary => OutlinedButton(
        onPressed: onPressed,
        statesController: _states,
        child: label,
      ),
      WeCanButtonKind.tonal => FilledButton(
        onPressed: onPressed,
        statesController: _states,
        style: FilledButton.styleFrom(
          backgroundColor: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest,
          foregroundColor: Theme.of(context).colorScheme.onSurface,
        ),
        child: label,
      ),
      WeCanButtonKind.provider => OutlinedButton(
        onPressed: onPressed,
        statesController: _states,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.providerInk,
          side: const BorderSide(color: AppColors.providerBorder),
        ),
        child: label,
      ),
      WeCanButtonKind.onFeature => FilledButton(
        onPressed: onPressed,
        statesController: _states,
        style: FilledButton.styleFrom(
          backgroundColor: panel.onFeature,
          foregroundColor: panel.feature,
        ),
        child: label,
      ),
      WeCanButtonKind.onFeatureQuiet => FilledButton(
        onPressed: onPressed,
        statesController: _states,
        style: FilledButton.styleFrom(
          backgroundColor: panel.featureTrack,
          foregroundColor: panel.onFeature,
          disabledBackgroundColor: panel.featureTrack,
          disabledForegroundColor: panel.onFeature,
        ),
        child: label,
      ),
      WeCanButtonKind.text => TextButton(
        onPressed: onPressed,
        statesController: _states,
        child: label,
      ),
      WeCanButtonKind.onFeatureText => TextButton(
        onPressed: onPressed,
        statesController: _states,
        style: TextButton.styleFrom(foregroundColor: panel.onFeature),
        child: label,
      ),
      WeCanButtonKind.danger => FilledButton(
        onPressed: onPressed,
        statesController: _states,
        style: FilledButton.styleFrom(
          backgroundColor: scheme.error,
          foregroundColor: scheme.onError,
        ),
        child: label,
      ),
      WeCanButtonKind.dangerText => TextButton(
        onPressed: onPressed,
        statesController: _states,
        style: TextButton.styleFrom(foregroundColor: scheme.error),
        child: label,
      ),
    };
    return AbsorbPointer(
      absorbing: widget.loading,
      child: PressFeedback(pressed: _pressed, child: button),
    );
  }
}
