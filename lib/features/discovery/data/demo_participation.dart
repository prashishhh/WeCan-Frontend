import 'package:we_can/features/discovery/domain/item_ref.dart';

/// What the person did in the demo. The home page and the pages of single
/// things share it, so joining on one shows on the other. It is forgotten
/// when the app closes.
final class DemoParticipation {
  DemoParticipation({bool isNewcomer = false}) {
    if (isNewcomer) return;
    joined.addAll(const [
      ItemRef(ItemType.event, 'hike'),
      ItemRef(ItemType.community, 'cyclists'),
    ]);
    saved.add(const ItemRef(ItemType.event, 'hike'));
  }

  /// Activities, events and communities the person is in.
  final joined = <ItemRef>{};

  /// Requests and applications that wait for an answer.
  final asked = <ItemRef>{};
  final connected = <String>{};

  /// People whose request the person declined.
  final declined = <String>{};
  final saved = <ItemRef>{};
  final blocked = <String>{};
}
