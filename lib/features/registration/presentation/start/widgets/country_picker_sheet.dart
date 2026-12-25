import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/features/registration/presentation/start/countries.dart';

/// Opens a searchable list of countries in a sheet and returns the one
/// picked, or null if the sheet was dismissed.
Future<Country?> showCountryPicker(
  BuildContext context, {
  required Country selected,
}) {
  return showModalBottomSheet<Country>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.large),
      ),
    ),
    builder: (context) => FractionallySizedBox(
      heightFactor: .9,
      child: CountryPickerSheet(selected: selected),
    ),
  );
}

/// The sheet's content: a search field above the list. Searching matches a
/// country's name, its two-letter code or its dialling code.
class CountryPickerSheet extends StatefulWidget {
  const CountryPickerSheet({required this.selected, super.key});

  /// The country currently chosen, marked with a check.
  final Country selected;

  @override
  State<CountryPickerSheet> createState() => _CountryPickerSheetState();
}

class _CountryPickerSheetState extends State<CountryPickerSheet> {
  var _query = '';

  /// Returns the countries matching [_query], with the selected one first
  /// when nothing is being searched for.
  List<Country> get _matches {
    final query = _query.trim().toLowerCase().replaceFirst('+', '');
    if (query.isEmpty) {
      return [
        widget.selected,
        for (final country in countries)
          if (country.isoCode != widget.selected.isoCode) country,
      ];
    }
    return [
      for (final country in countries)
        if (country.name.toLowerCase().contains(query) ||
            country.isoCode.toLowerCase() == query ||
            country.dialCode.startsWith(query))
          country,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final matches = _matches;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenEdge,
          ),
          child: Semantics(
            header: true,
            child: Text(
              strings.countryPickerTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.smallMedium),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenEdge,
          ),
          child: TextField(
            autofocus: true,
            textInputAction: TextInputAction.search,
            autocorrect: false,
            onChanged: (value) => setState(() => _query = value),
            style: theme.textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: strings.countrySearchHint,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.small),
        Expanded(
          child: matches.isEmpty
              ? Center(
                  child: Text(
                    strings.countrySearchEmpty,
                    style: theme.textTheme.bodyMedium,
                  ),
                )
              : ListView.builder(
                  itemCount: matches.length,
                  itemExtent: 56,
                  itemBuilder: (context, index) {
                    final country = matches[index];
                    final selected = country.isoCode == widget.selected.isoCode;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenEdge,
                      ),
                      selected: selected,
                      leading: Text(
                        country.flag,
                        style: const TextStyle(fontSize: 24),
                      ),
                      title: Text(
                        country.name,
                        style: theme.textTheme.bodyLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '+${country.dialCode}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (selected) ...[
                            const SizedBox(width: AppSpacing.small),
                            Icon(
                              Icons.check,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        ],
                      ),
                      onTap: () => Navigator.of(context).pop(country),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
