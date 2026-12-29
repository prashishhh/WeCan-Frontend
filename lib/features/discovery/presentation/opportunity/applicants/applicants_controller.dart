import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/list_page.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/opportunity_publisher.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_controller.dart';
import 'package:we_can/features/discovery/presentation/paged/paged_items.dart';

/// Which applicants of which opportunity to load.
typedef ApplicantsQuery = ({String opportunityId, ApplicationStatus status});

/// Supplies who applied for the person's own opportunity.
final applicantsProvider = AsyncNotifierProvider.autoDispose
    .family<ApplicantsController, PagedItems<Applicant>, ApplicantsQuery>(
      ApplicantsController.new,
      retry: (_, _) => null,
    );

class ApplicantsController extends PagedController<Applicant> {
  ApplicantsController(this.query);

  final ApplicantsQuery query;

  @override
  Future<ListPage<Applicant>> load(String? cursor) => ref
      .read(opportunityPublisherProvider)
      .applicants(query.opportunityId, query.status, cursor: cursor);

  @override
  PhotoLinks? photoOf(Applicant item) => item.person.photo;

  @override
  String idOf(Applicant item) => item.applicationId;
}
