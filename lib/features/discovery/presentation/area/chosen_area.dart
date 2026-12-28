import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/presentation/area/area_picker.dart';

/// The area the person is looking at instead of their own. Null means their
/// own. The home page and the
/// lists behind it share it. It lasts until the app closes and never changes the saved area.
final chosenAreaProvider = NotifierProvider<ChosenArea, Area?>(ChosenArea.new);

class ChosenArea extends Notifier<Area?> {
  @override
  Area? build() => null;

  void choose(Area? area) => state = area;
}

/// Asks for another area and shows it on every page that has one.
Future<void> chooseArea(BuildContext context, WidgetRef ref) async {
  final choice = await showAreaPicker(
    context,
    isAway: ref.read(chosenAreaProvider) != null,
  );
  if (choice == null || !context.mounted) return;
  ref.read(chosenAreaProvider.notifier).choose(choice.area);
}
