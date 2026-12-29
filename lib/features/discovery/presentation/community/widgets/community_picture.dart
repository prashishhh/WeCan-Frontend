import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';

/// The cover of a community or an event, or the first letter of its name
/// on navy. Fills the space it is given. Decorative: the name stands
/// beside it.
class CoverPicture extends StatelessWidget {
  const CoverPicture({required this.photo, required this.name, super.key});

  final String? photo;
  final String name;

  static const _large = 100.0;

  @override
  Widget build(BuildContext context) {
    final colors = AppPanelColors.of(context);
    return ExcludeSemantics(
      child: PhotoOr(
        source: photo,
        builder: (context, photo, onFailed) => photo != null
            ? Photo(photo, onFailed: onFailed)
            : ColoredBox(
                color: colors.feature,
                child: LayoutBuilder(
                  builder: (context, box) => Center(
                    child: Text(
                      name.trim().characters.take(1).toString().toUpperCase(),
                      textScaler: TextScaler.noScaling,
                      style:
                          (box.maxWidth > _large
                                  ? AppTypography.day
                                  : AppTypography.title1)
                              .style(colors.onFeature),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
