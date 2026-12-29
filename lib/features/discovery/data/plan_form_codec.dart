import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/domain/plan_link.dart';

/// Turns a half-finished plan into plain values, and back. Reading throws a
/// [FormatException] or [TypeError] on values that an app of another
/// version wrote.
abstract final class PlanFormCodec {
  static Map<String, Object?> encode(PlanForm form) => {
    'type': form.type.name,
    'clientId': form.clientId,
    'title': form.title,
    'description': form.description,
    'category': form.category,
    'area': switch (form.area) {
      final area? => {
        'code': area.code,
        'name': area.name,
        'district': area.district,
      },
      null => null,
    },
    'startsAt': form.startsAt.toUtc().toIso8601String(),
    'endsAt': form.endsAt.toUtc().toIso8601String(),
    'placeText': form.placeText,
    'place': _link(form.place),
    'isPlacePublic': form.isPlacePublic,
    'onlineLink': form.onlineLink,
    'capacity': form.capacity,
    'joining': form.joining.name,
    'visibility': form.visibility.name,
    'community': _link(form.community),
    'costNote': form.costNote,
    'registrationEndsAt': form.registrationEndsAt?.toUtc().toIso8601String(),
    'savedId': form.savedId,
    'wasSent': form.wasSent,
    'isChanged': form.isChanged,
  };

  static PlanForm decode(Map<String, Object?> values) => PlanForm(
    type: _named(PlanType.values, values['type']),
    clientId: values['clientId']! as String,
    title: values['title']! as String,
    description: values['description']! as String,
    category: values['category'] as String?,
    area: switch (values['area']) {
      final Map<String, Object?> area => Area(
        code: area['code']! as String,
        name: area['name']! as String,
        district: area['district']! as String,
      ),
      _ => null,
    },
    startsAt: DateTime.parse(values['startsAt']! as String),
    endsAt: DateTime.parse(values['endsAt']! as String),
    placeText: values['placeText']! as String,
    place: _readLink(values['place']),
    isPlacePublic: values['isPlacePublic']! as bool,
    onlineLink: values['onlineLink']! as String,
    capacity: values['capacity']! as int,
    joining: _named(JoiningRule.values, values['joining']),
    visibility: _named(PlanVisibility.values, values['visibility']),
    community: _readLink(values['community']),
    costNote: values['costNote']! as String,
    registrationEndsAt: switch (values['registrationEndsAt']) {
      final String moment => DateTime.parse(moment),
      _ => null,
    },
    savedId: values['savedId'] as String?,
    wasSent: values['wasSent']! as bool,
    isChanged: values['isChanged']! as bool,
  );

  static Map<String, Object?>? _link(PlanLink? link) =>
      link == null ? null : {'id': link.id, 'name': link.name};

  static PlanLink? _readLink(Object? value) => value is Map<String, Object?>
      ? (id: value['id']! as String, name: value['name']! as String)
      : null;

  static T _named<T extends Enum>(List<T> values, Object? name) =>
      values.asNameMap()[name] ??
      (throw FormatException('Unknown value of $T'));
}
