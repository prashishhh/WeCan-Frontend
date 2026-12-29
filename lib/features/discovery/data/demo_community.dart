import 'package:we_can/features/discovery/domain/community_form.dart';
import 'package:we_can/features/discovery/domain/community_people.dart';
import 'package:we_can/features/discovery/domain/community_terms.dart';
import 'package:we_can/features/discovery/domain/item_details.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';

/// A sample community, with everybody in it.
final class DemoCommunity {
  DemoCommunity(
    this.id,
    this.form, {
    this.status = CommunityStatus.active,
    this.cover,
    this.others = 0,
    this.newPosts = 0,
    this.closesAt,
    Map<String, DemoCommunityMember> people = const {},
    List<DemoPost> posts = const [],
  }) : people = {...people},
       posts = [...posts];

  final String id;

  /// What others see.
  CommunityForm form;
  CommunityStatus status;
  PhotoLinks? cover;
  NewCover? newCover;

  /// Answers that wait for the team, while others see [form].
  CommunityForm? change;

  /// What the team wrote when it sent the draft back.
  String? refusal;
  DateTime? closesAt;

  /// By their id, in the order they came.
  final Map<String, DemoCommunityMember> people;

  /// Members beyond [people], who turned their profile off.
  final int others;

  /// Newest first.
  final List<DemoPost> posts;
  int newPosts;

  int get members =>
      others +
      people.values
          .where((one) => one.list == CommunityPeopleList.accepted)
          .length;

  /// The owner's id. Null while there is none.
  String? get owner => people.entries
      .where((one) => one.value.role == CommunityRole.owner)
      .firstOrNull
      ?.key;
}

/// How somebody stands with a sample community.
typedef DemoCommunityMember = ({
  CommunityPeopleList list,
  CommunityRole role,
  DateTime since,
});

/// What somebody wrote in one. A null [text] is an empty place.
final class DemoPost {
  DemoPost({
    required this.id,
    required this.author,
    required this.writtenAt,
    required this.text,
    List<DemoPost> replies = const [],
  }) : replies = [...replies];

  final String id;
  final String author;
  final DateTime writtenAt;
  String? text;

  /// Oldest first. A reply has none of its own.
  final List<DemoPost> replies;
}
