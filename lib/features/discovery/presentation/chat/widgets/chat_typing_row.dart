import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// Says who is writing, over three dots that move gently. In a group their
/// faces stand beside it.
class ChatTypingRow extends StatelessWidget {
  const ChatTypingRow({required this.words, this.faces = const [], super.key});

  /// "Riya is typing".
  final String words;

  /// Empty between two people.
  final List<({String name, String? photo})> faces;

  static const _face = 40.0;
  static const _step = 28.0;
  static const _mostFaces = 3;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    final shown = faces.take(_mostFaces).toList();
    return Semantics(
      container: true,
      label: words,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.smallMedium),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: AppSpacing.small,
          children: [
            if (shown.isNotEmpty)
              SizedBox(
                height: _face,
                width: _face + (shown.length - 1) * _step,
                child: Stack(
                  children: [
                    for (final (index, one) in shown.indexed)
                      PositionedDirectional(
                        start: index * _step,
                        child: LetterFace(
                          photo: one.photo,
                          name: one.name,
                          size: _face,
                        ),
                      ),
                  ],
                ),
              ),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.extraSmall,
                children: [
                  Text(
                    words,
                    style: AppTypography.footnote
                        .withWeight(FontWeight.w600)
                        .style(Theme.of(context).colorScheme.onSurface),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.card,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(AppSpacing.medium),
                      child: _Dots(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Three dots that rise one after the other. They stand still when the
/// phone asks for less motion.
class _Dots extends StatefulWidget {
  const _Dots();

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  static const _count = 3;
  static const _size = 8.0;
  static const _rise = 3.0;
  static const _round = Duration(milliseconds: 1200);

  /// How far each dot is behind the one before it, as a share of a round.
  static const _delay = 0.16;
  static const _restOpacity = 0.45;

  late final _motion = AnimationController(vsync: this, duration: _round);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _motion.reset();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  /// From 0 at rest to 1 at the top. A dot moves in half of a round.
  double _height(int index) =>
      max(0, sin(((_motion.value - index * _delay) % 1) * 2 * pi));

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _motion,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.small,
        children: [
          for (var index = 0; index < _count; index++) _dot(_height(index)),
        ],
      ),
    ),
  );

  Widget _dot(double height) => Transform.translate(
    offset: Offset(0, -_rise * height),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AppPanelColors.of(context).secondary
            .withValues(alpha: _restOpacity + (1 - _restOpacity) * height),
        shape: BoxShape.circle,
      ),
      child: const SizedBox.square(dimension: _size),
    ),
  );
}
