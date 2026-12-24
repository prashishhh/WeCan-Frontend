import 'dart:io';

/// Compatibility repair for Flutter 3.50.1's gen-l10n template after the
/// Material/Cupertino package split. Run after gen-l10n, before analysis.
void main() {
  final file = File('lib/core/localization/generated/app_localizations.dart');
  // shortcut: pinned SDK template repair; remove when gen-l10n uses new UI delegates.
  const oldImport =
      "import 'package:flutter_localizations/flutter_localizations.dart';";
  const replacement = '''import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;''';
  final source = file.readAsStringSync();
  if (source.contains(oldImport)) {
    file.writeAsStringSync(source.replaceFirst(oldImport, replacement));
  } else if (!source.contains("show GlobalMaterialLocalizations;")) {
    throw StateError(
      'Localization template changed; review compatibility repair.',
    );
  }
}
