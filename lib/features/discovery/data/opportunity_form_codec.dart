import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/opportunity_form.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';

/// Turns a half-finished opportunity into plain values, and back. Reading
/// throws a [FormatException] or [TypeError] on values that an app of
/// another version wrote.
///
/// Only a new one is kept. One that others see already is changed on its
/// page in one go.
abstract final class OpportunityFormCodec {
  static Map<String, Object?> encode(OpportunityForm form) => {
    'title': form.title,
    'description': form.description,
    'category': switch (form.category) {
      final category? => _choice(category),
      null => null,
    },
    'arrangement': form.arrangement.name,
    'area': switch (form.area) {
      final area? => {
        'code': area.code,
        'name': area.name,
        'district': area.district,
      },
      null => null,
    },
    'skills': [for (final skill in form.skills) _choice(skill)],
    'deadline': form.deadline?.toUtc().toIso8601String(),
    'community': switch (form.community) {
      final community? => {'id': community.id, 'name': community.name},
      null => null,
    },
    'savedId': form.savedId,
    'wasSent': form.wasSent,
    'isChanged': form.isChanged,
  };

  static OpportunityForm decode(Map<String, Object?> values) => OpportunityForm(
    title: values['title']! as String,
    description: values['description']! as String,
    category: switch (values['category']) {
      final Map<String, Object?> category => _readChoice(category),
      _ => null,
    },
    arrangement:
        WorkArrangement.values.asNameMap()[values['arrangement']] ??
        (throw const FormatException('Unknown arrangement')),
    area: switch (values['area']) {
      final Map<String, Object?> area => Area(
        code: area['code']! as String,
        name: area['name']! as String,
        district: area['district']! as String,
      ),
      _ => null,
    },
    skills: [
      for (final skill in values['skills']! as List<Object?>)
        _readChoice(skill! as Map<String, Object?>),
    ],
    deadline: switch (values['deadline']) {
      final String moment => DateTime.parse(moment),
      _ => null,
    },
    community: switch (values['community']) {
      final Map<String, Object?> community => (
        id: community['id']! as String,
        name: community['name']! as String,
      ),
      _ => null,
    },
    savedId: values['savedId'] as String?,
    wasSent: values['wasSent']! as bool,
    isChanged: values['isChanged']! as bool,
  );

  static Map<String, Object?> _choice(Choice choice) => {
    'code': choice.code,
    'name': choice.name,
  };

  static Choice _readChoice(Map<String, Object?> values) =>
      Choice(code: values['code']! as String, name: values['name']! as String);
}
