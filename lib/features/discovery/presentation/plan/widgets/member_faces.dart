import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

/// Who is going, as faces that overlap a little on navy. As many as fit.
class MemberFaces extends StatelessWidget {
  const MemberFaces({required this.people, super.key});

  /// Decorative: whatever is around it says how many are going.
  final List<({String name, String? photo})> people;

  static const _face = 46.0;
  static const _ring = 3.0;
  static const _step = 40.0;
  static const height = _face + _ring * 2;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, box) {
          final room = 1 + (box.maxWidth - height) ~/ _step;
          return Stack(
            children: [
              for (final (index, one) in people.take(room).indexed)
                PositionedDirectional(
                  start: index * _step,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppPanelColors.of(context).feature,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(_ring),
                      child: LetterFace(
                        photo: one.photo,
                        name: one.name,
                        size: _face,
                        isOnNavy: true,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}
