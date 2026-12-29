import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';

/// The answers that make a community, while they are written.
final class CommunityForm {
  const CommunityForm({
    this.name = '',
    this.description = '',
    this.rules = '',
    this.category,
    this.scope = CommunityScope.local,
    this.area,
    this.visibility = CommunityVisibility.public,
    this.joining = JoiningRule.open,
  });

  /// The answers a community has now. A change that waits for the team
  /// stands in for the approved answer, because the backend replaces it.
  factory CommunityForm.of(CommunityDetails details) {
    final change = details.change;
    return CommunityForm(
      name: change?.name ?? details.item.name,
      description: change?.description ?? details.description,
      rules: change?.rules ?? details.rules,
      category: change?.category ?? details.item.category.code,
      scope: change?.scope ?? details.scope,
      area: change == null ? details.area : change.area,
      visibility: change?.visibility ?? details.visibility,
      joining: details.joining,
    );
  }

  static const longestName = 80;
  static const longestDescription = 1000;
  static const longestRules = 2000;

  final String name;
  final String description;
  final String rules;

  /// A category's code.
  final String? category;
  final CommunityScope scope;
  final Area? area;
  final CommunityVisibility visibility;
  final JoiningRule joining;

  bool get hasName => name.trim().isNotEmpty && category != null;

  bool get hasWords => description.trim().isNotEmpty && rules.trim().isNotEmpty;

  /// A local community needs its city.
  bool get hasPlace => scope != CommunityScope.local || area != null;

  bool get isComplete => hasName && hasWords && hasPlace;

  bool get isEmpty =>
      name.trim().isEmpty && description.trim().isEmpty && rules.trim().isEmpty;

  /// The area to send: a community for everywhere has none.
  Area? get sentArea => scope == CommunityScope.global ? null : area;

  CommunityForm copyWith({
    String? name,
    String? description,
    String? rules,
    String? category,
    CommunityScope? scope,
    Area? area,
    CommunityVisibility? visibility,
    JoiningRule? joining,
  }) => CommunityForm(
    name: name ?? this.name,
    description: description ?? this.description,
    rules: rules ?? this.rules,
    category: category ?? this.category,
    scope: scope ?? this.scope,
    area: area ?? this.area,
    visibility: visibility ?? this.visibility,
    joining: joining ?? this.joining,
  );

  @override
  bool operator ==(Object other) =>
      other is CommunityForm &&
      other.name.trim() == name.trim() &&
      other.description.trim() == description.trim() &&
      other.rules.trim() == rules.trim() &&
      other.category == category &&
      other.scope == scope &&
      other.sentArea?.code == sentArea?.code &&
      other.visibility == visibility &&
      other.joining == joining;

  @override
  int get hashCode => Object.hash(
    name.trim(),
    description.trim(),
    rules.trim(),
    category,
    scope,
    sentArea?.code,
    visibility,
    joining,
  );
}
