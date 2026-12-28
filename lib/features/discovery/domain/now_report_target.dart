/// What a WE CAN NOW report is about: a session somebody published, or an
/// invitation that the person received.
enum NowReportKind { session, invitation }

final class NowReportTarget {
  const NowReportTarget(this.kind, this.id);

  final NowReportKind kind;
  final String id;
}
