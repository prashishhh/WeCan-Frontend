import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/photo_expiry.dart';

/// Supplies the activity whose people share a chat, by its id. Null when it
/// cannot be read: the chat works without it and only says less.
final chatActivityProvider = FutureProvider.autoDispose
    .family<ActivityDetails?, String>((ref, activityId) async {
      final ItemDetails details;
      try {
        final page = await ref
            .watch(itemRepositoryProvider)
            .page(ItemRef(ItemType.activity, activityId));
        details = page.details;
      } on AppException {
        return null;
      }
      return details is ActivityDetails ? details : null;
    }, retry: (_, _) => null);

/// Supplies everybody else in an activity, the host first, by its id. A
/// message only names its sender; their photo comes from here. Empty when
/// the list cannot be read, and faces then show a letter.
final chatMembersProvider = FutureProvider.autoDispose
    .family<List<PlanPerson>, String>((ref, activityId) async {
      final host = ref.watch(planHostProvider);
      final people = <PlanPerson>[];
      try {
        String? cursor;
        for (var page = 0; page < _memberPages; page++) {
          final list = await host.members(
            activityId,
            MemberStatus.accepted,
            cursor: cursor,
          );
          people.addAll(list.items.map((member) => member.person));
          cursor = list.nextCursor;
          if (cursor == null) break;
        }
      } on AppException {
        // Whoever was read already has a face.
      }
      if (!ref.mounted) return people;
      final expiries =
          people.map((person) => person.photo?.expiresAt).nonNulls.toList()
            ..sort();
      reloadWhenPhotosExpire(
        ref,
        expiries.firstOrNull,
        ref.read(clockProvider)(),
      );
      return [
        for (final person in people)
          if (!person.isYou) person,
      ];
    }, retry: (_, _) => null);

/// An activity takes 50 people, and a page holds at least ten of them.
const _memberPages = 5;
