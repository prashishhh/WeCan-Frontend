import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/widgets/layout/action_row.dart';

/// A choice between on and off, read as one by screen readers.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: ActionRow(
      title: title,
      trailing: Switch.adaptive(value: value, onChanged: onChanged),
    ),
  );
}
