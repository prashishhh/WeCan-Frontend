import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// Supplies how the person stands with whom they chat with. A chat does not
/// say so itself; the meeting or the request that opened it does.
///
/// Both are gone some time after the meeting. The answer is then "none",
/// and asking to connect finds a request that already waits.
final chatContactProvider = FutureProvider.autoDispose
    .family<NowContact, String>((ref, conversationId) async {
      final repository = ref.watch(nowRepositoryProvider);
      final match = (await repository.own()).session?.match;
      if (match?.conversationId == conversationId) return match!.contact;
      final sent = await repository.invitations(NowDirection.sent);
      return sent.items
              .where((one) => one.conversationId == conversationId)
              .firstOrNull
              ?.contact ??
          (state: ContactState.none, requestId: null);
    }, retry: (_, _) => null);
