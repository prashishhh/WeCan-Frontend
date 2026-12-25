import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supplies the current time. Countdowns read it instead of
/// [DateTime.now] so tests can move time forward.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
