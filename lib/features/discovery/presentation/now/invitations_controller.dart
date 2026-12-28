import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_repository.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/now/now_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Supplies the invitations that wait for the person's answer.
final invitationsControllerProvider =
    AsyncNotifierProvider.autoDispose<
      InvitationsController,
      PagedItems<NowInvitation>
    >(InvitationsController.new, retry: (_, _) => null);

class InvitationsController extends PagedController<NowInvitation> {
  NowRepository get _repository => ref.read(nowRepositoryProvider);

  @override
  Future<ListPage<NowInvitation>> load(String? cursor) =>
      _repository.invitations(cursor: cursor);

  @override
  PhotoLinks? photoOf(NowInvitation item) => item.photo;

  @override
  String idOf(NowInvitation item) => item.id;

  Future<void> accept(String invitationId) async {
    await _repository.accept(invitationId);
    _remove(invitationId);
  }

  Future<void> decline(String invitationId) async {
    await _repository.decline(invitationId);
    _remove(invitationId);
  }

  /// Takes an answered invitation out of the list. The session behind it
  /// changed as well, on its own page and on the home page.
  void _remove(String invitationId) {
    if (!ref.mounted) return;
    change(
      (invitations) => [
        for (final invitation in invitations)
          if (invitation.id != invitationId) invitation,
      ],
    );
    ref
      ..invalidate(nowControllerProvider)
      ..invalidate(homeControllerProvider);
  }
}
