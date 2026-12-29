import 'package:shared_preferences/shared_preferences.dart';
import 'package:we_can/features/discovery/domain/people_view_store.dart';

/// Keeps the way of looking in the phone's app preferences. They are not
/// encrypted, so nothing about a person or a filter may be kept here.
final class PreferencesPeopleViewStore implements PeopleViewStore {
  PreferencesPeopleViewStore(this._preferences);

  final SharedPreferencesAsync _preferences;

  static const viewKey = 'people.view.v1';

  @override
  Future<PeopleView> read() async {
    final name = await _preferences.getString(viewKey);
    return PeopleView.values.asNameMap()[name] ?? PeopleView.list;
  }

  @override
  Future<void> write(PeopleView view) =>
      _preferences.setString(viewKey, view.name);
}
