import 'dart:async';
import 'dart:ui';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/theme/app_theme.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_page.dart';

/// Scrolls the home page down and up by itself and prints how many frames
/// came too late for the screen.
///
/// Run it on a real phone, in profile mode, because a simulator and a debug
/// build say nothing about speed:
///
/// `flutter run --profile -t tool/performance/home_scroll.dart`
void main() {
  runApp(
    ProviderScope(
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(
          DemoDiscoveryRepository(clock: DateTime.now),
        ),
      ],
      child: const _HomeScroll(),
    ),
  );
}

class _HomeScroll extends StatefulWidget {
  const _HomeScroll();

  @override
  State<_HomeScroll> createState() => _HomeScrollState();
}

class _HomeScrollState extends State<_HomeScroll> {
  static const _rounds = 4;
  static const _oneWay = Duration(milliseconds: 2500);

  /// Time for the page to load and the first pictures to be decoded.
  static const _settle = Duration(seconds: 3);

  /// Flutter hands over frame times in batches, at most a second late.
  static const _lastBatch = Duration(milliseconds: 1500);

  final _scroll = ScrollController();
  final _frames = <FrameTiming>[];

  @override
  void initState() {
    super.initState();
    unawaited(_measure());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _measure() async {
    await Future<void>.delayed(_settle);
    if (!mounted) return;
    final display = View.of(context).display;
    SchedulerBinding.instance.addTimingsCallback(_frames.addAll);
    for (var round = 0; round < _rounds; round++) {
      for (final down in [true, false]) {
        await _scroll.animateTo(
          down ? _scroll.position.maxScrollExtent : 0,
          duration: _oneWay,
          curve: Curves.easeInOut,
        );
      }
    }
    await Future<void>.delayed(_lastBatch);
    SchedulerBinding.instance.removeTimingsCallback(_frames.addAll);
    _report(display);
  }

  void _report(Display display) {
    final budget = Duration(
      microseconds:
          Duration.microsecondsPerSecond ~/ display.refreshRate.clamp(60, 240),
    );
    // Building and drawing run side by side, each with a budget of its own.
    final slow = _frames.where(
      (frame) => frame.buildDuration > budget || frame.rasterDuration > budget,
    );
    String worst(Duration Function(FrameTiming) of) {
      final longest = _frames
          .map(of)
          .fold(Duration.zero, (a, b) => a > b ? a : b);
      return (longest.inMicroseconds / Duration.microsecondsPerMillisecond)
          .toStringAsFixed(1);
    }

    debugPrint(
      'Home scroll: ${_frames.length} frames, ${slow.length} slow '
      '(over ${budget.inMicroseconds / 1000} ms). Worst: build '
      '${worst((frame) => frame.buildDuration)} ms, drawing '
      '${worst((frame) => frame.rasterDuration)} ms.',
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: HomePage(
        scrollController: _scroll,
        onOpen: (_) {},
        onSessionEnded: () {},
      ),
    ),
  );
}
