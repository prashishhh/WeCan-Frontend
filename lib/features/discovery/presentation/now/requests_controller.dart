import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/now/met_plans.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Supplies the requests to meet that the person received, or sent.
final requestsProvider = AsyncNotifierProvider.autoDispose
    .family<RequestsController, PagedItems<NowInvitation>, NowDirection>(
      RequestsController.new,
      retry: (_, _) => null,
    );

class RequestsController extends PagedController<NowInvitation> {
  RequestsController(this.direction);

  final NowDirection direction;

  @override
  Future<ListPage<NowInvitation>> load(String? cursor) async {
    final page = await ref
        .read(nowRepositoryProvider)
        .invitations(direction, cursor: cursor);
    if (direction == NowDirection.sent && cursor == null && ref.mounted) {
      ref.read(metPlansProvider.notifier).seeSent(page.items);
    }
    return page;
  }

  @override
  PhotoLinks? photoOf(NowInvitation item) => item.person.photo;

  @override
  String idOf(NowInvitation item) => item.id;
}

/// Supplies one request, for the tap on a notification about it.
final requestProvider = FutureProvider.autoDispose
    .family<NowInvitation, String>(
      (ref, id) => ref.watch(nowRepositoryProvider).invitation(id),
      retry: (_, _) => null,
    );
