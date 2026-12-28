import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/discovery/domain/plan_days.dart';

/// The moments the backend's `from` and `to` stand for.
extension PlanDaysRange on PlanDays {
  /// The first moment, and the first one after the last day. Null for any
  /// day.
  (DateTime, DateTime)? rangeAt(DateTime now) => switch (this) {
    PlanDays.any => null,
    PlanDays.today => _days(now, 0, 1),
    PlanDays.tomorrow => _days(now, 1, 2),
    PlanDays.thisWeek => _days(now, 0, 7),
  };

  static (DateTime, DateTime) _days(DateTime now, int from, int to) {
    final today = NepalTime.dayOf(now);
    DateTime start(int days) =>
        NepalTime.at(today.year, today.month, today.day + days);
    return (start(from), start(to));
  }
}
