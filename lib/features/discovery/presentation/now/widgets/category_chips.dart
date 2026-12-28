import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/inputs/choice_chips.dart';
import 'package:we_can/features/discovery/domain/choice.dart';

/// A row that scrolls sideways, for choosing one category or none. Pressing
/// the chosen one again clears it.
class CategoryChips extends StatelessWidget {
  const CategoryChips({
    required this.categories,
    required this.chosen,
    required this.onChanged,
    super.key,
  });

  final List<Choice> categories;

  /// The code of the chosen category.
  final String? chosen;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => ChoiceChips(
    label: AppLocalizations.of(context).nowCategories,
    options: [
      for (final category in categories) (category.code, category.name),
    ],
    chosen: chosen,
    onTap: (code) => onChanged(code == chosen ? null : code),
    inset: AppSpacing.large,
    onPanel: true,
  );
}
