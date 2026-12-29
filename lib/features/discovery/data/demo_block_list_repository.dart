import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/domain/block_list_repository.dart';
import 'package:we_can/features/discovery/domain/blocked_person.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';

/// Everybody who was blocked in the demo, and two invented people who were
/// blocked before.
final class DemoBlockListRepository implements BlockListRepository {
  DemoBlockListRepository(this._discovery)
    : _earlier = _discovery.isNewcomer
          ? []
          : [
              for (final (index, (name, username)) in const [
                ('Rohan', 'rohan.k'),
                ('Sarita', 'sarita_m'),
              ].indexed)
                BlockedPerson(
                  userId: username,
                  displayName: name,
                  username: username,
                  blockedAt: _discovery.clock().subtract(
                    Duration(days: 5 + index * 20),
                  ),
                ),
            ];

  final DemoDiscoveryRepository _discovery;
  final List<BlockedPerson> _earlier;

  @override
  Future<ListPage<BlockedPerson>> blockedPeople({String? cursor}) async {
    await Future<void>.delayed(_discovery.delay);
    return ListPage([
      for (final id in _discovery.participation.blocked.toList().reversed)
        BlockedPerson(
          userId: id,
          displayName: '${id[0].toUpperCase()}${id.substring(1)}',
          username: id,
          blockedAt: _discovery.clock(),
        ),
      ..._earlier,
    ]);
  }

  @override
  Future<void> unblock(String userId) async {
    await Future<void>.delayed(_discovery.delay);
    _discovery.participation.blocked.remove(userId);
    _earlier.removeWhere((one) => one.userId == userId);
  }
}
