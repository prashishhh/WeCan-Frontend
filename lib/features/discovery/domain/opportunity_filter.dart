import 'package:we_can/features/discovery/domain/opportunity_parts.dart';

/// What the list of opportunities is narrowed to.
final class OpportunityFilter {
  const OpportunityFilter({
    this.categories = const {},
    this.arrangement,
    this.skills = const {},
  });

  static const none = OpportunityFilter();

  /// The most categories, and the most skills, the backend takes at once.
  static const most = 10;

  /// Codes, of which one is enough.
  final Set<String> categories;

  /// Null means anywhere. What is possible both ways is found by either.
  final WorkArrangement? arrangement;

  /// Codes, of which one is enough.
  final Set<String> skills;

  int get count =>
      categories.length + skills.length + (arrangement == null ? 0 : 1);

  OpportunityFilter toggleCategory(String code) => OpportunityFilter(
    categories: _toggled(categories, code),
    arrangement: arrangement,
    skills: skills,
  );

  OpportunityFilter toggleSkill(String code) => OpportunityFilter(
    categories: categories,
    arrangement: arrangement,
    skills: _toggled(skills, code),
  );

  OpportunityFilter withArrangement(WorkArrangement? arrangement) =>
      OpportunityFilter(
        categories: categories,
        arrangement: arrangement,
        skills: skills,
      );

  static Set<String> _toggled(Set<String> codes, String code) {
    if (codes.contains(code)) return {...codes}..remove(code);
    return codes.length < most ? {...codes, code} : codes;
  }

  @override
  bool operator ==(Object other) =>
      other is OpportunityFilter &&
      other.arrangement == arrangement &&
      _same(other.categories, categories) &&
      _same(other.skills, skills);

  @override
  int get hashCode => Object.hash(
    arrangement,
    Object.hashAllUnordered(categories),
    Object.hashAllUnordered(skills),
  );

  static bool _same(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);
}
