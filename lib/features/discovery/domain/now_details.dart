import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/now_choices.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/now_time.dart';

/// What a WE CAN NOW session says: for what, where and until when.
final class NowDetails with NowTime {
  const NowDetails({
    required this.area,
    required this.minutes,
    required this.endsAt,
    this.intents = const [],
    this.category,
    this.note = '',
    this.audience = NowAudience.nearby,
  });

  /// In somebody else's session these are the ones both people look for.
  final List<NowIntent> intents;

  /// Null when they did not say what they feel like.
  final Choice? category;

  /// May be empty.
  final String note;

  /// The city or municipality. Nothing closer is known.
  final Area area;
  final NowAudience audience;

  /// The whole length from the start, one of [NowChoices.lengths].
  final int minutes;

  @override
  final DateTime endsAt;

  DateTime get startsAt => endsAt.subtract(Duration(minutes: minutes));

  /// What the session can still be made. Empty at two hours.
  List<int> get longerLengths => [
    for (final length in NowChoices.lengths)
      if (length > minutes) length,
  ];

  /// When the session ends if it is made [length] minutes long.
  DateTime endsAtWith(int length) => startsAt.add(Duration(minutes: length));
}
