import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/domain/contact.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/opportunity_parts.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_link.dart';
import 'package:we_can/features/discovery/domain/plan_people.dart';

/// One card of the first screen, a list or a search result, with the fields
/// of the backend's card that the app shows.
sealed class DiscoveryItem {
  const DiscoveryItem({required this.id});

  final String id;

  /// What a card or row shows of it. An activity and an
  /// opportunity have no picture of their own, so they show whose they are.
  PhotoLinks? get picture => switch (this) {
    Person(:final photo) => photo,
    Activity(:final hostPhoto) => hostPhoto,
    Event(:final cover) ||
    Community(:final cover) ||
    Place(:final cover) => cover,
    Opportunity(:final publisher) => publisher.photo,
  };
}

/// Someone who chose to appear in People.
final class Person extends DiscoveryItem {
  const Person({
    required super.id,
    required this.displayName,
    required this.area,
    required this.sameArea,
    required this.sharedInterests,
    this.username = '',
    this.age,
    this.intents = const [],
    this.contact = ContactState.none,
    this.contactId,
    this.photo,
  });

  final String displayName;

  /// Without the "@".
  final String username;

  /// In whole years. Null when they do not show it.
  final int? age;
  final Area area;

  /// Whether they chose the same area as the person who is looking.
  final bool sameArea;

  /// Names of the interests both have.
  final List<String> sharedInterests;

  /// What they are looking for.
  final List<NowIntent> intents;

  /// How the person who is looking stands with them.
  final ContactState contact;

  /// The request that waits, whoever sent it, or the connection. Null while
  /// there is neither.
  final String? contactId;
  final PhotoLinks? photo;

  /// The same card after something changed between the two.
  Person withContact(ContactState contact, [String? contactId]) => Person(
    id: id,
    displayName: displayName,
    username: username,
    age: age,
    area: area,
    sameArea: sameArea,
    sharedInterests: sharedInterests,
    intents: intents,
    contact: contact,
    contactId: contactId,
    photo: photo,
  );
}

/// A small plan that one person hosts. It never has a picture of its own.
final class Activity extends DiscoveryItem {
  const Activity({
    required super.id,
    required this.title,
    required this.startsAt,
    required this.hostName,
    required this.capacity,
    required this.going,
    this.hostPhoto,
  });

  final String title;
  final DateTime startsAt;
  final String hostName;
  final PhotoLinks? hostPhoto;

  /// How many people fit, with the host.
  final int capacity;

  /// How many are in, with the host.
  final int going;

  int get seatsLeft => going >= capacity ? 0 : capacity - going;
}

/// A checked, usually larger plan that people register for.
final class Event extends DiscoveryItem {
  const Event({
    required super.id,
    required this.title,
    required this.startsAt,
    this.cover,
  });

  final String title;
  final DateTime startsAt;
  final PhotoLinks? cover;
}

/// An ongoing group.
final class Community extends DiscoveryItem {
  const Community({
    required super.id,
    required this.name,
    required this.category,
    required this.members,
    this.cover,
  });

  final String name;
  final Choice category;
  final int members;
  final PhotoLinks? cover;
}

/// A public place to meet at. The data comes from OpenStreetMap or the
/// team. The page of a place says which.
final class Place extends DiscoveryItem {
  const Place({
    required super.id,
    required this.name,
    required this.category,
    required this.area,
    this.address,
    this.cover,
  });

  final String name;
  final Choice category;
  final Area area;
  final String? address;

  /// A photo the team added. Most places have none, and app users cannot
  /// add one.
  final PhotoLinks? cover;
}

/// Something to apply for, such as volunteering or a skill exchange.
final class Opportunity extends DiscoveryItem {
  const Opportunity({
    required super.id,
    required this.title,
    required this.category,
    required this.publisher,
    this.arrangement = WorkArrangement.inPerson,
    this.area,
    this.skills = const [],
    this.community,
    this.closesAt,
  });

  final String title;
  final Choice category;

  /// Always a person. Their photo and username are null while they do not
  /// appear in People for whoever is looking.
  final PlanPerson publisher;
  final WorkArrangement arrangement;

  /// Null only for something that is online.
  final Area? area;
  final List<Choice> skills;

  /// The community it is shared with, if the person may see that one.
  final PlanLink? community;

  /// Null until others have seen it, unless its publisher chose a last day.
  final DateTime? closesAt;
}
