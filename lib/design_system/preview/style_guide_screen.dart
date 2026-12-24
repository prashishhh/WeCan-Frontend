import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_status_colors.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/tokens/app_haptics.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';
import 'package:we_can/design_system/widgets/feedback/staggered_entrance.dart';
import 'package:we_can/design_system/widgets/inputs/we_can_text_field.dart';

/// Every design token on one screen, for checking them on real phones.
/// A development tool: its sample text is not translated, and the app only
/// offers it in debug builds.
class StyleGuideScreen extends StatefulWidget {
  const StyleGuideScreen({super.key});

  @override
  State<StyleGuideScreen> createState() => _StyleGuideScreenState();
}

class _StyleGuideScreenState extends State<StyleGuideScreen> {
  bool? _dark;

  @override
  Widget build(BuildContext context) {
    final systemDark = Theme.of(context).brightness == Brightness.dark;
    final dark = _dark ?? systemDark;
    return Theme(
      data: dark ? AppTheme.dark : AppTheme.light,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Styles'),
            actions: [
              Semantics(
                label: 'Dark mode',
                child: Switch(
                  value: dark,
                  onChanged: (value) {
                    AppHaptics.selection();
                    setState(() => _dark = value);
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.small),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.screenEdge),
              children: const [
                StaggeredEntrance(
                  children: [
                    _Section(title: 'Buttons', child: _Buttons()),
                    _Section(title: 'Text fields', child: _Fields()),
                    _Section(title: 'Text', child: _TextStyles()),
                    _Section(title: 'Colours', child: _Colours()),
                    _Section(title: 'Corners', child: _Corners()),
                    _Section(title: 'Spacing', child: _Spacing()),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.huge),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: AppSpacing.medium),
          child,
        ],
      ),
    );
  }
}

class _TextStyles extends StatelessWidget {
  const _TextStyles();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final note = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: name, value: spec)
            in AppTypography.all.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.mediumLarge),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$name · ${spec.family} ${spec.size.round()}/'
                  '${spec.lineHeight.round()} · ${spec.weight.value}',
                  style: note,
                ),
                const SizedBox(height: AppSpacing.extraSmall),
                Text(
                  'Life happens around you.',
                  style: spec.style(scheme.onSurface),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Colours extends StatelessWidget {
  const _Colours();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final status = AppStatusColors.of(context);
    final swatches = [
      ('Primary', s.primary, s.onPrimary),
      ('Primary container', s.primaryContainer, s.onPrimaryContainer),
      ('Secondary', s.secondary, s.onSecondary),
      ('Background', s.surface, s.onSurface),
      ('Card', s.surfaceContainer, s.onSurface),
      ('Field', s.surfaceContainerLow, s.onSurface),
      ('Secondary text', s.onSurfaceVariant, s.surface),
      ('Border', s.outline, s.surface),
      ('Divider', s.outlineVariant, s.onSurface),
      ('Error', s.error, s.onError),
      ('Success', status.success, status.onSuccess),
    ];
    return _TwoColumns(
      children: [
        for (final (name, fill, text) in swatches)
          Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.all(AppSpacing.smallMedium),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(AppRadius.medium),
              border: Border.all(color: s.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name, style: AppTypography.headline.style(text)),
                Text(
                  '#${fill.toARGB32().toRadixString(16).substring(2).toUpperCase()}',
                  style: AppTypography.footnote.style(text),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Buttons extends StatelessWidget {
  const _Buttons();

  @override
  Widget build(BuildContext context) {
    void tap() {}
    const gap = SizedBox(height: AppSpacing.smallMedium);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Press and hold: buttons shrink and dim, then spring back.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        gap,
        WeCanButton(label: 'Continue', onPressed: tap),
        gap,
        WeCanButton(
          label: 'Use email instead',
          kind: WeCanButtonKind.secondary,
          onPressed: tap,
        ),
        gap,
        WeCanButton(
          label: 'Forgot password?',
          kind: WeCanButtonKind.text,
          onPressed: tap,
        ),
        gap,
        const WeCanButton(label: 'Disabled', onPressed: null),
      ],
    );
  }
}

class _Fields extends StatelessWidget {
  const _Fields();

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.mediumLarge);
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WeCanTextField(label: 'Email', hint: 'name@example.com'),
        gap,
        WeCanTextField(
          label: 'Password',
          obscureText: true,
          helper: 'At least 15 characters',
        ),
        gap,
        WeCanTextField(label: 'Username', error: 'That username is taken'),
        gap,
        WeCanTextField(label: 'Disabled', enabled: false),
      ],
    );
  }
}

class _Corners extends StatelessWidget {
  const _Corners();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    const radii = {
      'Small 8': AppRadius.small,
      'Medium 12': AppRadius.medium,
      'Large 18': AppRadius.large,
      'Extra large 28': AppRadius.extraLarge,
      'Pill': AppRadius.pill,
    };
    return _TwoColumns(
      children: [
        for (final MapEntry(key: name, value: radius) in radii.entries)
          Container(
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: s.surfaceContainer,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: s.outline),
            ),
            child: Text(name, style: Theme.of(context).textTheme.bodySmall),
          ),
      ],
    );
  }
}

class _Spacing extends StatelessWidget {
  const _Spacing();

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    const steps = [
      AppSpacing.extraSmall,
      AppSpacing.small,
      AppSpacing.smallMedium,
      AppSpacing.medium,
      AppSpacing.mediumLarge,
      AppSpacing.large,
      AppSpacing.extraLarge,
      AppSpacing.huge,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final step in steps)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.small),
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Text(
                    '${step.round()}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Container(width: step * 4, height: 16, color: s.primary),
              ],
            ),
          ),
      ],
    );
  }
}

/// Lays children out two to a row, each half the width.
class _TwoColumns extends StatelessWidget {
  const _TwoColumns({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - AppSpacing.smallMedium) / 2;
        return Wrap(
          spacing: AppSpacing.smallMedium,
          runSpacing: AppSpacing.smallMedium,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}
