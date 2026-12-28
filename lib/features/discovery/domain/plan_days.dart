/// Which days a list of plans is about. Days begin and end in Nepal.
enum PlanDays {
  any,
  today,
  tomorrow,

  /// Today and the six days after it.
  thisWeek,
}
