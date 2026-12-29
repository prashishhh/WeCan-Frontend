import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/item_ref.dart';
import 'package:we_can/features/discovery/domain/item_repository.dart';
import 'package:we_can/features/discovery/domain/now_report_target.dart';
import 'package:we_can/features/discovery/domain/report_reason.dart';
import 'package:we_can/features/discovery/domain/safety_repository.dart';

/// Answers at once with what a test puts in it, and writes down each change.
final class FakeItemRepository implements ItemRepository, SafetyRepository {
  FakeItemRepository(this.answer);

  ItemDetails answer;

  /// What the page is after a change that worked.
  ItemDetails? next;
  AppException? detailsFailure;
  AppException? changeFailure;
  bool saved = false;

  /// How often the page was loaded.
  int loads = 0;
  final changes = <String>[];

  Future<void> _change(String change) async {
    changes.add(change);
    if (changeFailure case final failure?) throw failure;
    if (next case final next?) answer = next;
  }

  @override
  Future<ItemPageData> page(ItemRef ref) async {
    loads++;
    if (detailsFailure case final failure?) throw failure;
    return ItemPageData(
      details: answer,
      isSaved: ref.canBeSaved ? saved : null,
    );
  }

  @override
  Future<void> setSaved(ItemRef ref, {required bool saved}) =>
      _change(saved ? 'save' : 'unsave');

  @override
  Future<void> join(ItemRef ref) => _change('join ${ref.id}');

  @override
  Future<void> leave(ItemRef ref) => _change('leave ${ref.id}');

  @override
  Future<void> apply(String opportunityId, {required String introduction}) =>
      _change('apply $opportunityId: $introduction');

  @override
  Future<void> withdrawApplication(
    String opportunityId, {
    required String applicationId,
  }) => _change('withdraw $applicationId');

  @override
  Future<void> report(ItemRef ref, ReportReason reason) =>
      _change('report ${ref.type.name} ${ref.id}: ${reason.code}');

  @override
  Future<void> reportNow(NowReportTarget target, ReportReason reason) =>
      _change('report ${target.kind.name} ${target.id}: ${reason.code}');

  @override
  Future<void> reportMessage(String messageId, ReportReason reason) =>
      _change('report message $messageId: ${reason.code}');

  @override
  Future<void> reportPhoto(String photoId, ReportReason reason) =>
      _change('report photo $photoId: ${reason.code}');

  @override
  Future<void> reportPost(String postId, ReportReason reason) =>
      _change('report post $postId: ${reason.code}');

  @override
  Future<void> reportReply(String replyId, ReportReason reason) =>
      _change('report reply $replyId: ${reason.code}');

  @override
  Future<void> reportRequest(String requestId, ReportReason reason) =>
      _change('report request $requestId: ${reason.code}');

  @override
  Future<void> block(String userId) => _change('block $userId');
}
