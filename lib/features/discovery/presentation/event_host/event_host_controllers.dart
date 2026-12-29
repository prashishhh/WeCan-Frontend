import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Supplies who registered for the person's own event.
final eventGuestsProvider = AsyncNotifierProvider.autoDispose
    .family<EventGuestsController, PagedItems<EventGuest>, String>(
      EventGuestsController.new,
      retry: (_, _) => null,
    );

class EventGuestsController extends PagedController<EventGuest> {
  EventGuestsController(this.eventId);

  final String eventId;

  @override
  Future<ListPage<EventGuest>> load(String? cursor) =>
      ref.read(planHostProvider).guests(eventId, cursor: cursor);

  @override
  PhotoLinks? photoOf(EventGuest item) => null;

  @override
  String idOf(EventGuest item) => item.userId;
}

/// Supplies what the organizer of an event wrote, newest first.
final eventUpdatesProvider = AsyncNotifierProvider.autoDispose
    .family<EventUpdatesController, PagedItems<EventUpdate>, String>(
      EventUpdatesController.new,
      retry: (_, _) => null,
    );

class EventUpdatesController extends PagedController<EventUpdate> {
  EventUpdatesController(this.eventId);

  final String eventId;

  @override
  Future<ListPage<EventUpdate>> load(String? cursor) =>
      ref.read(planHostProvider).updates(eventId, cursor: cursor);

  @override
  PhotoLinks? photoOf(EventUpdate item) => null;

  @override
  String idOf(EventUpdate item) => item.id;
}
