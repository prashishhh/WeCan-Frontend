import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// Finds areas for what was typed. Null while the text is too short to
/// search for.
///
/// A new text drops the search before it, and the server is asked only
/// after a short pause in typing.
final areaSearchProvider = FutureProvider.autoDispose
    .family<List<Area>?, String>((ref, text) async {
      final query = text.trim();
      if (query.length < DiscoveryRepository.shortestAreaQuery) return null;
      var replaced = false;
      ref.onDispose(() => replaced = true);
      await Future<void>.delayed(_pause);
      if (replaced) return null;
      return ref.read(discoveryRepositoryProvider)?.searchAreas(query);
    }, retry: (_, _) => null);

const _pause = Duration(milliseconds: 300);
