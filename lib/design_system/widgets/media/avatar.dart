import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';

/// A person's round photo, or a plain figure when they have none.
class Avatar extends StatelessWidget {
  const Avatar({required this.photo, required this.size, super.key});

  final String? photo;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    return SizedBox.square(
      dimension: size,
      child: ClipOval(
        child: photo != null
            ? Photo(photo)
            : ColoredBox(
                color: AppPanelColors.of(context).tint,
                child: Center(
                  child: AppIcon(
                    AppIcons.person,
                    size: size / 2,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
      ),
    );
  }
}
