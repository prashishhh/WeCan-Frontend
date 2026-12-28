import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/widgets/media/avatar.dart';
import 'package:we_can/features/discovery/presentation/widgets/list_row.dart';

/// One person in a list of WE CAN NOW: face, name and one line.
class NowPersonRow extends StatelessWidget {
  const NowPersonRow({
    required this.photo,
    required this.title,
    required this.detail,
    required this.onTap,
    super.key,
  });

  final String? photo;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListRow(
    leading: Avatar(photo: photo, size: ListRow.picture),
    title: title,
    detail: detail,
    onTap: onTap,
  );
}
