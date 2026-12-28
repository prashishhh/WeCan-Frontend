import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/time/clock.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/domain/now_session.dart';
import 'package:we_can/features/discovery/domain/now_time.dart';

/// An accepted plan that the app has seen.
final class MetPlan with NowTime {
  const MetPlan({
    required this.invitationId,
    required this.person,
    required this.endsAt,
    required this.isOwn,
  });

  final String invitationId;
  final NowPerson person;

  @override
  final DateTime endsAt;

  /// Whether it belongs to the person's own session or to somebody else's.
  final bool isOwn;
}

/// Remembers accepted plans until their time is over, so the app can ask
/// once whether the meeting went well. The server lists no finished plans.
///
/// It is kept in memory only. Neither the plan nor the answer is stored on
/// the phone or sent anywhere.
final metPlansProvider = NotifierProvider<MetPlans, List<MetPlan>>(
  MetPlans.new,
);

class MetPlans extends Notifier<List<MetPlan>> {
  @override
  List<MetPlan> build() => const [];

  DateTime get _now => ref.read(clockProvider)();

  /// Takes over what the own session says. A plan that is gone before its
  /// end was cancelled, and nobody is asked about it.
  void seeOwn(NowSession? session) {
    final match = session?.match;
    _see(isOwn: true, [
      if (session != null && match != null)
        MetPlan(
          invitationId: match.invitationId,
          person: match.person,
          endsAt: session.endsAt,
          isOwn: true,
        ),
    ]);
  }

  /// The same for the requests the person sent.
  void seeSent(List<NowInvitation> sent) => _see(isOwn: false, [
    for (final one in sent)
      if (one.isAccepted)
        MetPlan(
          invitationId: one.id,
          person: one.person,
          endsAt: one.endsAt,
          isOwn: false,
        ),
  ]);

  void _see(List<MetPlan> plans, {required bool isOwn}) {
    final now = _now;
    final seen = {for (final plan in plans) plan.invitationId};
    state = [
      for (final plan in state)
        if (!seen.contains(plan.invitationId) &&
            (plan.isOwn != isOwn || !plan.isOpenAt(now)))
          plan,
      ...plans,
    ];
  }

  /// The person ended the meeting early.
  void end(String invitationId) {
    final now = _now;
    state = [
      for (final plan in state)
        plan.invitationId == invitationId
            ? MetPlan(
                invitationId: plan.invitationId,
                person: plan.person,
                endsAt: now,
                isOwn: plan.isOwn,
              )
            : plan,
    ];
  }

  /// The person answered, or blocked whom they met.
  void forget(String userId) => state = [
    for (final plan in state)
      if (plan.person.userId != userId) plan,
  ];
}
