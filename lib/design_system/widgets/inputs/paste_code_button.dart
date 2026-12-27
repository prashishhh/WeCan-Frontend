import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// A small "Paste code" link for a one-time code screen.
///
/// It reads the clipboard once, only when tapped, and never on its own.
/// [onPasted] receives the code when the clipboard holds exactly [length]
/// digits; otherwise [onNothingToPaste] is called.
class PasteCodeButton extends StatelessWidget {
  const PasteCodeButton({
    required this.label,
    required this.onPasted,
    required this.onNothingToPaste,
    this.length = 6,
    this.enabled = true,
    super.key,
  });

  final String label;
  final ValueChanged<String> onPasted;
  final VoidCallback onNothingToPaste;
  final int length;
  final bool enabled;

  /// Reads a code from copied text, as WhatsApp's "Copy code" button leaves
  /// it. Spaces are ignored, so "654 321" works; anything else, including
  /// a longer message around the digits, gives null.
  static String? codeFrom(String? text, {int length = 6}) {
    if (text == null) return null;
    final compact = text.replaceAll(RegExp(r'\s'), '');
    return RegExp('^[0-9]{$length}\$').hasMatch(compact) ? compact : null;
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final code = codeFrom(data?.text, length: length);
    if (code == null) {
      onNothingToPaste();
    } else {
      onPasted(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: enabled ? _paste : null,
        icon: const Icon(Icons.content_paste_rounded, size: 18),
        label: Text(label),
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, AppSpacing.minTapTarget),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
    );
  }
}
