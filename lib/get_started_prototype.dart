import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/buttons/we_can_button.dart';

/// Prototype of the first screen a brand-new user sees after the logo
/// animation. The logo stays in the centre while the things WE CAN is about
/// (people, places, plans, events) orbit around it: "Life happens around you."
///
/// Orbit icons are placeholders until the icon set or mascot art is chosen.
class GetStartedPrototype extends StatelessWidget {
  const GetStartedPrototype({
    required this.logo,
    required this.onCreateAccount,
    required this.onSignIn,
    super.key,
  });

  /// The animated logo's landing slot, from LoginIntro.
  final Widget logo;
  final VoidCallback onCreateAccount;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return Scaffold(
            backgroundColor: theme.colorScheme.surfaceContainer,
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _Orbit(centre: logo)),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenEdge,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Life happens\naround you.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineLarge,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.smallMedium),
                          Text(
                            'Discover what’s on, meet your people, and '
                            'make plans together.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.extraLarge),
                          WeCanButton(
                            label: 'Create an account',
                            onPressed: onCreateAccount,
                          ),
                          const SizedBox(height: AppSpacing.small),
                          WeCanButton(
                            label: 'I have an account',
                            kind: WeCanButtonKind.text,
                            onPressed: onSignIn,
                          ),
                          const SizedBox(height: AppSpacing.medium),
                          const _LegalLine(),
                          const SizedBox(height: AppSpacing.small),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OrbitItem {
  const _OrbitItem(
    this.icon,
    this.label,
    this.ring,
    this.angle, {
    this.tint = false,
  });

  final IconData icon;
  final String label;

  /// 0 is the inner ring, 1 the outer.
  final int ring;

  /// Starting position in degrees, clockwise from the top.
  final double angle;

  /// Navy-tinted circle instead of white, for a little rhythm.
  final bool tint;
}

const _items = [
  _OrbitItem(Icons.person_rounded, 'People', 0, 300),
  _OrbitItem(Icons.event_rounded, 'Events', 0, 60, tint: true),
  _OrbitItem(Icons.chat_bubble_rounded, 'Chats', 0, 180),
  _OrbitItem(Icons.place_rounded, 'Places', 1, 20, tint: true),
  _OrbitItem(Icons.confirmation_number_rounded, 'Tickets', 1, 95),
  _OrbitItem(Icons.groups_rounded, 'Groups', 1, 150, tint: true),
  _OrbitItem(Icons.explore_rounded, 'Discover', 1, 225),
  _OrbitItem(Icons.calendar_month_rounded, 'Plans', 1, 290),
];

/// Two quiet rings with the logo at the centre and items circling slowly.
/// Items rise out from the centre once the page appears, then drift around
/// the rings, one turn every 90 seconds. Reduce motion shows them still.
class _Orbit extends StatefulWidget {
  const _Orbit({required this.centre});

  final Widget centre;

  @override
  State<_Orbit> createState() => _OrbitState();
}

class _OrbitState extends State<_Orbit> with TickerProviderStateMixin {
  // Matches LoginIntro: the page fades in from 81% of its 2.35 s.
  static const _pageAppears = Duration(milliseconds: 1900);

  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 90),
  );
  late final _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  Timer? _start;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _enter.value = 1;
      return;
    }
    _start = Timer(_pageAppears, () {
      _enter.forward();
      _spin.repeat();
    });
  }

  @override
  void dispose() {
    _start?.cancel();
    _spin.dispose();
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(constraints.maxWidth, constraints.maxHeight);
        // Short screens have no room for two rings around the logo, so
        // every item moves to the outer ring.
        final compact = side < 330;
        final radii = compact
            ? [side * .44, side * .44]
            : [side * .27, side * .46];
        final itemSize = (side * .14).clamp(40.0, 60.0);
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: _Rings(radii, scheme.surface),
              ),
            ),
            widget.centre,
            Positioned.fill(
              child: RepaintBoundary(
                child: Flow(
                  clipBehavior: Clip.none,
                  delegate: _OrbitFlow(
                    compact: compact,
                    spin: _spin,
                    enter: _enter,
                    radii: radii,
                    itemSize: itemSize,
                  ),
                  children: [
                    for (final item in _items)
                      _OrbitBubble(item: item, size: itemSize),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OrbitFlow extends FlowDelegate {
  _OrbitFlow({
    required this.compact,
    required this.spin,
    required this.enter,
    required this.radii,
    required this.itemSize,
  }) : super(repaint: Listenable.merge([spin, enter]));

  final bool compact;
  final Animation<double> spin;
  final Animation<double> enter;
  final List<double> radii;
  final double itemSize;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tight(Size.square(itemSize));

  @override
  void paintChildren(FlowPaintingContext context) {
    final centre = context.size.center(Offset.zero);
    for (var i = 0; i < context.childCount; i++) {
      final item = _items[i];
      // Staggered rise from the centre: 60 ms apart, each 500 ms.
      final start = (i * 60) / 900;
      final t = AppMotion.standard.transform(
        ((enter.value - start) / (500 / 900)).clamp(0.0, 1.0),
      );
      if (t == 0) continue;
      // The outer ring turns the other way, slightly slower, for depth.
      final ring = compact ? 1 : item.ring;
      final direction = ring == 0 ? 1 : -.7;
      // In compact mode all items share one ring, evenly spaced.
      final base = compact ? i * 360.0 / context.childCount : item.angle;
      final degrees = base + 360 * spin.value * direction;
      final angle = (degrees - 90) * math.pi / 180;
      final radius = radii[ring] * (.55 + .45 * t);
      final position =
          centre +
          Offset(math.cos(angle), math.sin(angle)) * radius -
          Offset(itemSize / 2, itemSize / 2);
      final scale = .8 + .2 * t;
      context.paintChild(
        i,
        opacity: t,
        transform: Matrix4.translationValues(position.dx, position.dy, 0)
          ..translateByDouble(itemSize / 2, itemSize / 2, 0, 1)
          ..scaleByDouble(scale, scale, 1, 1)
          ..translateByDouble(-itemSize / 2, -itemSize / 2, 0, 1),
      );
    }
  }

  @override
  bool shouldRepaint(_OrbitFlow old) =>
      old.compact != compact || old.radii != radii || old.itemSize != itemSize;
}

class _OrbitBubble extends StatelessWidget {
  const _OrbitBubble({required this.item, required this.size});

  final _OrbitItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: item.label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: item.tint ? scheme.primaryContainer : scheme.surface,
          border: Border.all(color: scheme.outlineVariant),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A0E121B),
              blurRadius: 16,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Icon(item.icon, size: size * .46, color: scheme.primary),
      ),
    );
  }
}

class _Rings extends CustomPainter {
  const _Rings(this.radii, this.color);

  final List<double> radii;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = color;
    for (final radius in radii) {
      canvas.drawCircle(size.center(Offset.zero), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_Rings old) => old.radii != radii || old.color != color;
}

class _LegalLine extends StatefulWidget {
  const _LegalLine();

  @override
  State<_LegalLine> createState() => _LegalLineState();
}

class _LegalLineState extends State<_LegalLine> {
  late final _terms = TapGestureRecognizer()..onTap = () => _open('Terms');
  late final _privacy = TapGestureRecognizer()
    ..onTap = () => _open('Privacy Notice');

  void _open(String title) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$title is a placeholder.')));

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.textTheme.bodySmall;
    final link = base?.copyWith(
      color: theme.colorScheme.onSurface,
      decoration: TextDecoration.underline,
    );
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'By continuing, you agree to our '),
          TextSpan(text: 'Terms', style: link, recognizer: _terms),
          const TextSpan(text: '. See how we use your data in our '),
          TextSpan(text: 'Privacy Notice', style: link, recognizer: _privacy),
          const TextSpan(text: '.'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
