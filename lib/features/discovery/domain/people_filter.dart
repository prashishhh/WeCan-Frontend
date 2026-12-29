import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';

/// Whom the person would like to meet. An empty part does not narrow.
final class PeopleFilter {
  const PeopleFilter({
    this.intents = const {},
    this.interests = const {},
    this.area,
    this.ages,
    this.languages = const {},
  });

  final Set<NowIntent> intents;

  /// Codes, see `ProfileRepository.interests`.
  final Set<String> interests;

  /// Null means all of Nepal.
  final Area? area;

  /// Null means any age. Otherwise only people who show theirs are found.
  final AgeRange? ages;

  /// Codes, see `ProfileRepository.languages`.
  final Set<String> languages;

  /// The most the backend takes of each.
  static const mostInterests = 10;
  static const mostLanguages = 5;

  /// How many parts narrow the list.
  int get count => [
    intents.isNotEmpty,
    interests.isNotEmpty,
    area != null,
    ages != null,
    languages.isNotEmpty,
  ].where((isOn) => isOn).length;

  bool get isEmpty => count == 0;

  PeopleFilter copyWith({
    Set<NowIntent>? intents,
    Set<String>? interests,
    Area? Function()? area,
    AgeRange? Function()? ages,
    Set<String>? languages,
  }) => PeopleFilter(
    intents: intents ?? this.intents,
    interests: interests ?? this.interests,
    area: area == null ? this.area : area(),
    ages: ages == null ? this.ages : ages(),
    languages: languages ?? this.languages,
  );
}

/// From one age to another, both included.
typedef AgeRange = ({int from, int to});

/// The ages the filter offers. Nobody younger may use WeCan's discovery.
const AgeRange allAges = (from: 18, to: 80);
