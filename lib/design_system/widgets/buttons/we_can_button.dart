import 'package:material_ui/material_ui.dart';

class WeCanButton extends StatelessWidget {
  const WeCanButton({required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(onPressed: onPressed, child: Text(label));
  }
}
