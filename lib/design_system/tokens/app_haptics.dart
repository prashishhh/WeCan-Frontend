import 'package:flutter/services.dart';

/// Vibrations with a meaning. Use them for moments that matter, never for
/// every tap: a phone that buzzes constantly feels cheap.
abstract final class AppHaptics {
  /// Pressing the main action on a screen.
  static Future<void> tap() => HapticFeedback.lightImpact();

  /// Changing a choice: a switch, a picker, a segmented control.
  static Future<void> selection() => HapticFeedback.selectionClick();

  /// Something finished well, such as completing registration.
  static Future<void> success() => HapticFeedback.successNotification();

  /// Something needs attention before going on.
  static Future<void> warning() => HapticFeedback.warningNotification();

  /// Something failed, such as a wrong verification code.
  static Future<void> error() => HapticFeedback.errorNotification();
}
