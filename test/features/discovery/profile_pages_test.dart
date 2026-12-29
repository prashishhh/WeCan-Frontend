import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/links/external_link_opener.dart';
import 'package:we_can/core/photos/photo_picker.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/discovery_home.dart';
import 'package:we_can/features/discovery/domain/now_intent.dart';
import 'package:we_can/features/discovery/domain/own_profile.dart';
import 'package:we_can/features/discovery/domain/profile_photo.dart';
import 'package:we_can/features/discovery/domain/profile_step.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/profile/edit_profile_page.dart';
import 'package:we_can/features/discovery/presentation/profile/finish_profile_page.dart';
import 'package:we_can/features/discovery/presentation/profile/photos_page.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_page.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_question_page.dart';
import 'package:we_can/features/discovery/presentation/profile/show_profile_page.dart';
import 'package:we_can/features/discovery/presentation/profile/use_photo_page.dart';
import 'package:we_can/features/users/domain/account_names.dart';

import 'fake_discovery_repository.dart';
import 'fake_profile_repository.dart';
import 'page_harness.dart';

final class _Picker implements PhotoPicker {
  String? path = 'assets/demo/cafe.jpg';

  @override
  Future<String?> pick() async => path;
}

final class _Links implements ExternalLinkOpener {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri url) async => false;

  @override
  Future<bool> openChecked(Uri url) async {
    opened.add(url);
    return true;
  }
}

const _full = ProfileAnswers(
  intents: {NowIntent.friendship},
  interests: {'hiking', 'music'},
  area: Area(code: 'pokhara', name: 'Pokhara', district: 'Kaski'),
  bio: 'I like long walks and strong tea.',
  languages: {'ne'},
);

AppException _refusal(
  String code, {
  AppFailure failure = AppFailure.validation,
  int status = 409,
}) => AppException(failure, statusCode: status, code: code);

void main() {
  late FakeProfileRepository profile;
  late _Links links;
  late List<Object> events;
  var photoIsSent = true;

  setUpAll(loadFonts);

  setUp(() {
    profile = FakeProfileRepository(
      answers: _full,
      isVisible: true,
      photos: [samplePhoto('a', isMain: true), samplePhoto('b')],
    );
    links = _Links();
    events = [];
    photoIsSent = true;
  });

  Future<bool> usePhoto(ChosenPhoto photo) async {
    events.add('use ${photo.replaces ?? 'new'}');
    return photoIsSent;
  }

  VoidCallback note(String what) =>
      () => events.add(what);

  Widget own({bool photoWasApproved = false}) => ProfilePage(
    onOpen: events.add,
    onUsePhoto: usePhoto,
    onSignOut: () async => events.add('sign out'),
    onBack: note('back'),
    onSessionEnded: note('ended'),
    photoWasApproved: photoWasApproved,
  );

  Widget edit() => EditProfilePage(
    onOpen: events.add,
    onBack: note('back'),
    onSessionEnded: note('ended'),
  );

  Widget question(ProfileQuestion question) => ProfileQuestionPage(
    question: question,
    onClose: note('close'),
    onFinishProfile: note('finish'),
    onSessionEnded: note('ended'),
  );

  Widget photos() => PhotosPage(
    onUsePhoto: usePhoto,
    onBack: note('back'),
    onFinishProfile: note('finish'),
    onSessionEnded: note('ended'),
  );

  Widget preview({String? replaces}) => UsePhotoPage(
    photo: ChosenPhoto('cafe.jpg', replaces: replaces),
    onDone: ({required wasSent}) => events.add(wasSent ? 'sent' : 'left'),
    onSessionEnded: note('ended'),
  );

  Widget finish() => FinishProfilePage(
    onUsePhoto: usePhoto,
    onClose: note('close'),
    onSeeProfile: note('see'),
    onSessionEnded: note('ended'),
  );

  Widget consent() => ShowProfilePage(
    onClose: note('close'),
    onFinishProfile: note('finish'),
    onSessionEnded: note('ended'),
  );

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    bool isDark = false,
    double scale = 1,
    Size size = const Size(390, 844),
  }) => showPage(
    tester,
    page,
    isDark: isDark,
    scale: scale,
    size: size,
    overrides: [
      profileRepositoryProvider.overrideWithValue(profile),
      discoveryRepositoryProvider.overrideWithValue(
        FakeDiscoveryRepository(const DiscoveryHome(area: null))
          ..areas = [const Area(code: 'k', name: 'Kathmandu', district: 'K')],
      ),
      ownNamesProvider.overrideWith(
        (ref) async =>
            const AccountNames(displayName: 'Aayush', username: 'aayush.c'),
      ),
      photoPickerProvider.overrideWithValue(_Picker()),
      externalLinkOpenerProvider.overrideWithValue(links),
    ],
  );

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pumpAndSettle();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  for (final look in looks) {
    group('fits ${look.name}', () {
      final waiting = samplePhoto('w', state: PhotoState.waiting);
      final refused = samplePhoto(
        'r',
        state: PhotoState.refused,
        refusal: PhotoRefusal.contactDetails,
      );
      for (final (name, page, set)
          in <(String, Widget Function(), void Function())>[
            ('the profile', own, () {}),
            ('a hidden profile', own, () => profile.isVisible = false),
            (
              'an approved photo',
              () => own(photoWasApproved: true),
              () => profile.isVisible = false,
            ),
            (
              'a new profile',
              own,
              () => profile
                ..answers = const ProfileAnswers()
                ..missing = ProfileStep.values
                ..kept = []
                ..isVisible = false,
            ),
            (
              'a refused photo',
              own,
              () => profile
                ..missing = const [ProfileStep.photo]
                ..kept = [refused]
                ..isVisible = false,
            ),
            (
              'a half-finished profile',
              own,
              () => profile
                ..missing = const [ProfileStep.bio, ProfileStep.photo]
                ..kept = []
                ..isVisible = false,
            ),
            ('editing', edit, () {}),
            for (final one in ProfileQuestion.values)
              ('the question ${one.name}', () => question(one), () {}),
            (
              'the photos',
              photos,
              () => profile.kept.addAll([waiting, refused]),
            ),
            ('no photos', photos, () => profile.kept = []),
            ('a chosen photo', preview, () {}),
            (
              'the first step',
              finish,
              () => profile
                ..answers = const ProfileAnswers()
                ..missing = ProfileStep.values
                ..isVisible = false,
            ),
            (
              'the photo step',
              finish,
              () => profile
                ..missing = const [ProfileStep.photo]
                ..kept = []
                ..isVisible = false,
            ),
            (
              'the last page',
              finish,
              () => profile
                ..missing = const [ProfileStep.photo]
                ..kept = [waiting]
                ..isVisible = false,
            ),
            ('the consent', consent, () => profile.isVisible = false),
          ]) {
        testWidgets(name, (tester) async {
          set();
          await show(
            tester,
            page(),
            isDark: look.isDark,
            scale: look.scale,
            size: look.size,
          );
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          // The keyboard and its cursor must not outlive the test.
          await tester.pumpWidget(const SizedBox());
        });
      }
    });
  }

  group('the profile', () {
    testWidgets('hides after a question, and signs out', (tester) async {
      await show(tester, own());
      await tap(tester, find.bySemanticsLabel('More about your profile'));
      await tap(tester, find.text('Hide my profile'));
      expect(profile.log, isEmpty);
      await tap(tester, find.text('Hide my profile').last);
      expect(profile.log, ['hide']);
      expect(find.text('Only you can see this.'), findsOneWidget);
      await tap(tester, find.text('Show my profile'));
      expect(events.single, isA<ShowPart>());
      events.clear();

      await tap(tester, find.bySemanticsLabel('More about your profile'));
      expect(find.text('Hide my profile'), findsNothing);
      await tap(tester, find.text('Sign out'));
      expect(events, isEmpty);
      await tap(tester, find.text('Sign out').last);
      expect(events, ['sign out']);
    });

    testWidgets('says when it does not load, and tries again', (tester) async {
      profile.failure = const AppException(AppFailure.networkUnavailable);
      await show(tester, own());
      expect(find.text('Aayush'), findsNothing);
      profile.failure = null;
      await tap(tester, find.text('Try again'));
      expect(find.text('Aayush'), findsOneWidget);
    });

    testWidgets('ends with the session', (tester) async {
      profile.failure = const AppException(AppFailure.unauthorized);
      await show(tester, own());
      expect(events, contains('ended'));
    });
  });

  group('editing', () {
    testWidgets('leads to each answer and turns the age on', (tester) async {
      await show(tester, edit());
      await tap(tester, find.text('Pokhara'));
      expect((events.single as QuestionPart).question, ProfileQuestion.area);
      expect(find.textContaining('Only you see this.'), findsOneWidget);
      await tap(tester, find.byType(Switch));
      expect(profile.answers.showsAge, isTrue);
      expect(find.text('Others see: 29'), findsOneWidget);
    });

    testWidgets('puts the age back when saving fails', (tester) async {
      profile.refusal = const AppException(AppFailure.timeout);
      await show(tester, edit());
      await tap(tester, find.byType(Switch));
      expect(profile.answers.showsAge, isFalse);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('a visible profile cannot lose an answer', (tester) async {
      await show(tester, question(ProfileQuestion.interests));
      await tap(tester, find.text('Hiking'));
      await tap(tester, find.text('Music'));
      await tap(tester, find.text('Save'));
      expect(profile.log, isEmpty);
      await tap(tester, find.text('Music'));
      await tap(tester, find.text('Save'));
      expect(profile.answers.interests, {'music'});
      expect(events, ['close']);
    });

    testWidgets('a refused text stays and says why', (tester) async {
      await show(tester, question(ProfileQuestion.about));
      await tester.enterText(find.byType(TextField), 'Too short');
      await tester.pumpAndSettle();
      expect(find.text('11 more characters, please.'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        'Write to me at some number, please.',
      );
      await tester.pumpAndSettle();
      profile.refusal = _refusal('contact_details_not_allowed', status: 400);
      await tap(tester, find.text('Save'));
      expect(find.textContaining('Leave out phone numbers'), findsOneWidget);
      expect(find.textContaining('Write to me'), findsOneWidget);
      expect(events, isEmpty);
    });

    testWidgets('asks before a change is lost', (tester) async {
      await show(tester, question(ProfileQuestion.interests));
      await tap(tester, find.text('Music'));
      await tap(tester, find.bySemanticsLabel('Close'));
      await tap(tester, find.text('Leave without saving'));
      expect(profile.log, isEmpty);
      expect(events, ['close']);
    });
  });

  group('the photos', () {
    testWidgets('are ordered, changed and removed', (tester) async {
      await show(tester, photos());
      Future<void> menu(String photo) =>
          tap(tester, find.bySemanticsLabel('More about the $photo photo'));
      await menu('first');
      expect(find.text('Make it the first photo'), findsNothing);
      await tap(tester, find.text('Change this photo'));
      expect(events, ['use a']);
      await menu('second');
      await tap(tester, find.text('Make it the first photo'));
      expect(profile.log, ['order b,a']);
      await menu('second');
      await tap(tester, find.text('Remove'));
      await tap(tester, find.text('Remove photo'));
      expect(profile.log.last, 'remove a');

      // The last one that shows the person hides the profile too.
      await menu('first');
      await tap(tester, find.text('Remove'));
      await tap(tester, find.text('Keep it'));
      await menu('first');
      await tap(tester, find.text('Remove'));
      await tap(tester, find.text('Remove and hide me'));
      expect(find.text('You have no photo yet.'), findsOneWidget);
    });

    testWidgets('the first one has to show the face', (tester) async {
      profile.kept.last = samplePhoto('b', showsFace: false);
      await show(tester, photos());
      await tap(tester, find.bySemanticsLabel('More about the second photo'));
      await tap(tester, find.text('Make it the first photo'));
      expect(
        find.text('Your first photo has to show your face'),
        findsOneWidget,
      );
      await tap(tester, find.text('OK'));
      expect(profile.log, isEmpty);
    });

    testWidgets('four of them leave no room', (tester) async {
      profile.kept.addAll([samplePhoto('c'), samplePhoto('d')]);
      await show(tester, photos());
      expect(find.text('Add a photo'), findsNothing);
      expect(find.text('All four places are taken.'), findsOneWidget);
    });
  });

  group('sending a photo', () {
    testWidgets('is done once it arrived', (tester) async {
      await show(tester, preview(replaces: 'a'));
      await tap(tester, find.text('Use this photo'));
      expect(profile.log, ['add a']);
      expect(events, ['sent']);
    });

    testWidgets('counts when only the answer got lost', (tester) async {
      profile.onAdd = (_) async {
        profile.kept.add(samplePhoto('sent', state: PhotoState.waiting));
        throw const AppException(AppFailure.timeout);
      };
      await show(tester, preview());
      await tap(tester, find.text('Use this photo'));
      expect(events, ['sent']);
    });

    testWidgets('stays on the page when it got lost', (tester) async {
      profile.onAdd = (_) async =>
          throw const AppException(AppFailure.networkUnavailable);
      await show(tester, preview());
      await tap(tester, find.text('Use this photo'));
      expect(events, isEmpty);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Use this photo'), findsOneWidget);
    });

    testWidgets('can be stopped', (tester) async {
      profile.onAdd = (cancel) async {
        await cancel;
        throw const AppException(AppFailure.cancelled);
      };
      await show(tester, preview());
      await tester.tap(find.text('Use this photo'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Sending your photo…'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(events, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Use this photo'), findsOneWidget);
    });

    testWidgets('explains a small picture and too many', (tester) async {
      profile.refusal = _refusal('photo_too_small', status: 400);
      await show(tester, preview());
      await tap(tester, find.text('Use this photo'));
      expect(find.text('This picture is too small'), findsOneWidget);
      await tap(tester, find.text('Choose another').last);
      profile.refusal = _refusal(
        'rate_limited',
        failure: AppFailure.rateLimited,
        status: 429,
      );
      await tap(tester, find.text('Use this photo'));
      expect(find.textContaining('You can add 10'), findsOneWidget);
      await tap(tester, find.text('OK'));
      expect(events, ['left']);
    });
  });

  group('finishing', () {
    testWidgets('begins at the first open step and goes back', (tester) async {
      profile
        ..answers = _full.copyWith(interests: {}, bio: '')
        ..missing = const [
          ProfileStep.interests,
          ProfileStep.bio,
          ProfileStep.photo,
        ]
        ..kept = []
        ..isVisible = false;
      await show(tester, finish());
      expect(find.text('2 of 5'), findsOneWidget);
      await tap(tester, find.text('Next'));
      expect(profile.log, isEmpty);
      await tap(tester, find.text('Music'));
      await tap(tester, find.text('Next'));
      expect(find.text('3 of 5'), findsOneWidget);
      await tap(tester, find.bySemanticsLabel('Back'));
      expect(find.text('2 of 5'), findsOneWidget);
      await tap(tester, find.text('Next'));
      await tap(tester, find.text('Next'));
      expect(find.text('4 of 5'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Tea');
      await tester.pumpAndSettle();
      // Too short to keep, so leaving asks.
      await tap(tester, find.text('Later'));
      expect(find.text('Leave without saving?'), findsOneWidget);
      await tap(tester, find.text('Go on with it'));
      await tester.enterText(find.byType(TextField), _full.bio);
      await tester.pumpAndSettle();
      await tap(tester, find.text('Next'));
      expect(find.text('5 of 5'), findsOneWidget);
      photoIsSent = false;
      await tap(tester, find.text('Choose a photo'));
      expect(find.text('5 of 5'), findsOneWidget);
      photoIsSent = true;
      await tap(tester, find.text('Choose a photo'));
      await tap(tester, find.text('See my profile'));
      expect(events.last, 'see');
      expect(profile.log, ['save', 'save']);
    });

    testWidgets('asks about a hidden profile', (tester) async {
      profile.isVisible = false;
      await show(tester, finish());
      expect(find.text('Show your profile?'), findsOneWidget);
    });

    testWidgets('leads a visible profile to its page', (tester) async {
      await show(tester, finish());
      expect(events, ['see']);
    });
  });

  group('showing the profile', () {
    setUp(() => profile.isVisible = false);
    const agree = 'Agree and show my profile';

    testWidgets('agrees to the document it links', (tester) async {
      await show(tester, consent());
      expect(find.textContaining('your age'), findsNothing);
      await tap(tester, find.text('Read how your profile is used'));
      expect(links.opened, [FakeProfileRepository.sampleConsent.url]);
      await tap(tester, find.text(agree));
      expect(profile.log, ['show c1']);
      expect(events, ['close']);
    });

    testWidgets('asks again when the document changed', (tester) async {
      await show(tester, consent());
      profile
        ..refusal = _refusal('consent_outdated')
        ..consent = (id: 'c2', url: Uri.https('we-can.test', 'new'));
      await tap(tester, find.text(agree));
      expect(events, isEmpty);
      await tap(tester, find.text(agree));
      expect(profile.log, ['show c1', 'show c2']);
    });

    testWidgets('cannot be done without a document', (tester) async {
      profile.consent = null;
      await show(tester, consent());
      expect(find.text('Read how your profile is used'), findsNothing);
      await tap(tester, find.text(agree));
      expect(profile.log, isEmpty);
      expect(find.textContaining("can't be shown right now"), findsOneWidget);
    });

    testWidgets('says what is still missing', (tester) async {
      await show(tester, consent());
      profile
        ..refusal = _refusal('profile_incomplete')
        ..missing = const [ProfileStep.photo]
        ..kept = [];
      await tap(tester, find.text(agree));
      expect(find.text('One more thing first'), findsOneWidget);
      await tap(tester, find.text('Choose a photo'));
      expect(events, ['finish']);
    });
  });
}
