import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The shortest time before a page loads again by itself, so a phone with a
/// wrong clock does not load over and over.
const _shortestReload = Duration(minutes: 5);

/// Picture links stop working after about an hour. A page that is still
/// open at [expiresAt] then loads again, unseen, to get new ones. [reload]
/// is for a page that would lose something by starting over.
void reloadWhenPhotosExpire(
  Ref ref,
  DateTime? expiresAt,
  DateTime now, {
  void Function()? reload,
}) {
  if (expiresAt == null || !ref.mounted) return;
  final left = expiresAt.difference(now);
  final timer = Timer(
    left > _shortestReload ? left : _shortestReload,
    reload ?? ref.invalidateSelf,
  );
  ref.onDispose(timer.cancel);
}
