import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/discovery/domain/discovery_repository.dart';

/// Supplies the discovery repository. Null until the one that talks to the
/// backend exists; the app then keeps its plain signed-in screen as home.
final discoveryRepositoryProvider = Provider<DiscoveryRepository?>(
  (ref) => null,
);

/// The current time, refreshed while a screen shows time left.
final currentTimeProvider = NotifierProvider.autoDispose<CurrentTime, DateTime>(
  CurrentTime.new,
);

class CurrentTime extends Notifier<DateTime> {
  static const _step = Duration(seconds: 30);

  @override
  DateTime build() {
    final clock = ref.watch(clockProvider);
    final timer = Timer.periodic(_step, (_) => state = clock());
    ref.onDispose(timer.cancel);
    return clock();
  }
}

/// Today's date in Nepal. Screens that only say "Today" watch this, so they
/// rebuild at midnight instead of with every tick.
final todayProvider = Provider.autoDispose<DateTime>(
  (ref) => ref.watch(currentTimeProvider.select(NepalTime.dayOf)),
);
