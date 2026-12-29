import 'package:flutter_test/flutter_test.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_profile.dart';
import 'package:we_can/features/discovery/data/demo_profile_repository.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/own_profile.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_controller.dart';
import 'package:we_can/features/users/domain/account_names.dart';

import 'fake_profile_repository.dart';

Matcher _refused(String code) =>
    throwsA(isA<AppException>().having((error) => error.code, 'code', code));

void main() {
  ProfileData data({
    List<ProfileStep> missing = const [],
    List<ProfilePhoto> photos = const [],
    bool isVisible = false,
  }) => ProfileData(
    profile: OwnProfile(
      answers: const ProfileAnswers(),
      age: 29,
      missing: missing,
      isVisible: isVisible,
      consent: null,
    ),
    photos: photos,
    names: const AccountNames(displayName: 'Aayush', username: 'aayush.c'),
    interests: const [],
    languages: const [],
  );

  group('how the profile stands', () {
    final waiting = samplePhoto('w', state: PhotoState.waiting);
    final refused = samplePhoto(
      'r',
      state: PhotoState.refused,
      refusal: PhotoRefusal.unclear,
    );
    for (final (name, missing, photos, isVisible, standing) in [
      (
        'nothing answered',
        ProfileStep.values,
        <ProfilePhoto>[],
        false,
        ProfileStanding.needsPhoto,
      ),
      (
        'some answers',
        const [ProfileStep.bio, ProfileStep.photo],
        <ProfilePhoto>[],
        false,
        ProfileStanding.halfWay,
      ),
      (
        'a refused photo',
        const [ProfileStep.photo],
        [refused],
        false,
        ProfileStanding.photoRefused,
      ),
      (
        'another photo after a refused one',
        const [ProfileStep.photo],
        [refused, waiting],
        false,
        ProfileStanding.checking,
      ),
      (
        'everything there',
        const <ProfileStep>[],
        [samplePhoto('p')],
        false,
        ProfileStanding.hidden,
      ),
      (
        'shown',
        const <ProfileStep>[],
        [samplePhoto('p')],
        true,
        ProfileStanding.visible,
      ),
    ]) {
      test(name, () {
        final profile = data(
          missing: missing,
          photos: photos,
          isVisible: isVisible,
        );
        expect(profile.standing, standing);
      });
    }

    test('others see approved photos only', () {
      final approved = samplePhoto('p');
      expect(data(photos: [approved, waiting]).shown, [approved]);
      expect(data(photos: [waiting, refused]).shown, [waiting]);
    });
  });

  test('a photo that waits to replace another takes no place', () {
    final photos = [
      for (var i = 0; i < 3; i++) samplePhoto('$i'),
      samplePhoto('new', state: PhotoState.waiting, replaces: '0'),
    ];
    expect(photos.placed, hasLength(3));
    expect(photos.hasRoom, isTrue);
    expect(photos.isOnlyFace(photos.first), isFalse);
    expect([photos.first].isOnlyFace(photos.first), isTrue);
  });

  test('answers and names stay out of a log', () {
    expect(
      '${const ProfileAnswers(bio: 'secret')}'
      '${const AccountNames(displayName: 'secret', username: 'secret')}',
      isNot(contains('secret')),
    );
  });

  group('the demo answers like the backend', () {
    late DateTime now;
    late DemoDiscoveryRepository discovery;
    late DemoProfileRepository profile;

    void start({required bool isNewcomer}) {
      now = DateTime.utc(2026, 12, 27, 4, 15);
      discovery = DemoDiscoveryRepository(
        clock: () => now,
        isNewcomer: isNewcomer,
        delay: Duration.zero,
      );
      profile = DemoProfileRepository(discovery);
    }

    test('nobody is shown before the photo was checked', () async {
      start(isNewcomer: true);
      final area = (await discovery.searchAreas('pokhara')).first;
      final saved = await profile.save(
        ProfileAnswers(
          intents: const {NowIntent.friendship},
          interests: const {'hiking'},
          area: area,
          bio: 'I like long walks and strong tea.',
        ),
      );
      expect(saved.missing, [ProfileStep.photo]);
      await profile.addPhoto('me.jpg');
      final consent = saved.consent!.id;
      await expectLater(
        profile.show(consentId: consent),
        _refused('profile_incomplete'),
      );
      now = now.add(DemoProfile.checkTakes);
      expect((await profile.photos()).single.isMain, isTrue);
      await expectLater(
        profile.show(consentId: 'old'),
        _refused('consent_outdated'),
      );
      await profile.show(consentId: consent);
      expect((await profile.profile()).isVisible, isTrue);
    });

    test('a visible profile keeps its answers and its face', () async {
      start(isNewcomer: false);
      final before = (await profile.profile()).answers;
      await expectLater(
        profile.save(before.copyWith(bio: '')),
        _refused('profile_incomplete'),
      );
      await expectLater(
        profile.save(before.copyWith(bio: 'Write to me: +977 9841234567 ok')),
        _refused('contact_details_not_allowed'),
      );
      for (final photo in await profile.photos()) {
        await profile.removePhoto(photo.id);
      }
      expect((await profile.profile()).isVisible, isFalse);
    });

    test('photos have a limit and need all places in an order', () async {
      start(isNewcomer: false);
      while ((await profile.photos()).hasRoom) {
        await profile.addPhoto('more.jpg');
      }
      await expectLater(
        profile.addPhoto('one more.jpg'),
        _refused('limit_reached'),
      );
      await expectLater(profile.orderPhotos(['me']), _refused('invalid_input'));
      final ids = [for (final p in (await profile.photos()).placed) p.id];
      final turned = [ids.last, ...ids.take(ids.length - 1)];
      now = now.add(DemoProfile.checkTakes);
      expect((await profile.orderPhotos(turned)).first.isMain, isTrue);
    });
  });
}
