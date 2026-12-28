import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';

/// A face that fills its box, or the first letter of the name without a
/// photo.
class FacePicture extends StatelessWidget {
  const FacePicture({required this.photo, required this.name, super.key});

  final String? photo;
  final String name;

  @override
  Widget build(BuildContext context) => PhotoOr(
    source: photo,
    builder: (context, photo, onFailed) => photo != null
        ? Photo(photo, onFailed: onFailed)
        : ColoredBox(
            color: AppPanelColors.of(context).tint,
            child: Center(
              child: Text(
                name.characters.take(1).toString(),
                textScaler: TextScaler.noScaling,
                style: AppTypography.poster.style(
                  Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ),
  );
}
