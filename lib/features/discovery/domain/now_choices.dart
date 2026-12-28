import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';

/// Who can see that somebody is free.
enum NowAudience {
  /// People in the same city or municipality who look for the same things.
  nearby,

  /// Only the person's own connections, wherever they are.
  connections,
}

/// What somebody says when they are free. It names no position and no
/// place: people agree on where to meet in their chat.
final class NowChoices {
  const NowChoices({
    this.minutes = 60,
    this.intents = const {},
    this.category,
    this.note = '',
    this.audience = NowAudience.nearby,
    this.area,
  });

  /// The lengths the backend accepts, in minutes.
  static const lengths = [30, 60, 90, 120];
  static const longestNote = 140;

  final int minutes;

  /// The backend asks for at least one.
  final Set<NowIntent> intents;

  /// The code of a category, or null for anything.
  final String? category;

  /// May be empty. Strangers read it, so the backend refuses phone numbers,
  /// addresses and links.
  final String note;
  final NowAudience audience;

  /// Null for the area of the profile.
  final Area? area;
}
