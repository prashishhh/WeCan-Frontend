import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:we_can/app/app.dart';
import 'package:we_can/app/settings_summary_source.dart';
import 'package:we_can/core/config/app_config.dart';
import 'package:we_can/core/logging/app_logger.dart';
import 'package:we_can/core/network/api_client.dart';
import 'package:we_can/features/discovery/data/demo_alert_repository.dart';
import 'package:we_can/features/discovery/data/demo_block_list_repository.dart';
import 'package:we_can/features/discovery/data/demo_chat_repository.dart';
import 'package:we_can/features/discovery/data/demo_community_repository.dart';
import 'package:we_can/features/discovery/data/demo_connection_repository.dart';
import 'package:we_can/features/discovery/data/demo_discovery_repository.dart';
import 'package:we_can/features/discovery/data/demo_item_repository.dart';
import 'package:we_can/features/discovery/data/demo_list_repository.dart';
import 'package:we_can/features/discovery/data/demo_notice_repository.dart';
import 'package:we_can/features/discovery/data/demo_notification_repository.dart';
import 'package:we_can/features/discovery/data/demo_now_repository.dart';
import 'package:we_can/features/discovery/data/demo_people_repository.dart';
import 'package:we_can/features/discovery/data/demo_plan_host.dart';
import 'package:we_can/features/discovery/data/demo_plan_maker.dart';
import 'package:we_can/features/discovery/data/demo_plan_repository.dart';
import 'package:we_can/features/discovery/data/demo_profile_repository.dart';
import 'package:we_can/features/discovery/data/demo_saved_repository.dart';
import 'package:we_can/features/discovery/data/demo_search_repository.dart';
import 'package:we_can/features/discovery/data/preferences_people_view_store.dart';
import 'package:we_can/features/discovery/data/secure_plan_form_store.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/login/data/demo_account_access.dart';
import 'package:we_can/features/login/data/demo_login_repository.dart';
import 'package:we_can/features/login/data/demo_password_reset_repository.dart';
import 'package:we_can/features/login/data/login_api.dart';
import 'package:we_can/features/login/data/password_reset_api.dart';
import 'package:we_can/features/login/data/remote_login_repository.dart';
import 'package:we_can/features/login/data/remote_password_reset_repository.dart';
import 'package:we_can/features/login/data/session_vault.dart';
import 'package:we_can/features/login/data/web_authenticator.dart';
import 'package:we_can/features/login/presentation/login_providers.dart';
import 'package:we_can/features/registration/data/demo_registration_repository.dart';
import 'package:we_can/features/registration/data/registration_api.dart';
import 'package:we_can/features/registration/data/registration_vault.dart';
import 'package:we_can/features/registration/data/remote_registration_repository.dart';
import 'package:we_can/features/registration/presentation/registration_providers.dart';
import 'package:we_can/features/settings/presentation/settings_providers.dart';
import 'package:we_can/features/users/data/demo_account_leaving_repository.dart';
import 'package:we_can/features/users/data/demo_account_names_repository.dart';
import 'package:we_can/features/users/presentation/users_providers.dart';
import 'package:we_can/features/welcome/data/preferences_welcome_repository.dart';
import 'package:we_can/features/welcome/presentation/welcome_providers.dart';

void bootstrap(AppConfig config) {
  _registerLicences();
  final logger = AppLogger(enabled: config.loggingEnabled);
  FlutterError.onError = (details) {
    logger.reportUnhandled(
      'flutter.unhandled',
      details.exception,
      details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    logger.reportUnhandled('dart.unhandled', error, stackTrace);
    // Acknowledge only after recording the failure once.
    return true;
  };
  final demo = useDemoRegistration()
      ? DemoDiscoveryRepository(
          clock: DateTime.now,
          isNewcomer: const bool.fromEnvironment('DEMO_NEWCOMER'),
        )
      : null;
  final demoCommunities = demo == null ? null : DemoCommunityRepository(demo);
  final demoLogin = demo == null ? null : DemoLoginRepository();
  bool isRecentlySignedIn() => demoLogin?.isRecentlySignedIn ?? false;
  final demoAccess = demo == null
      ? null
      : DemoAccountAccess(
          clock: DateTime.now,
          isRecentlySignedIn: isRecentlySignedIn,
          device: defaultTargetPlatform == TargetPlatform.android
              ? 'Android device'
              : 'iPhone',
        );
  final demoItems = demo == null ? null : DemoItemRepository(demo);
  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        appLoggerProvider.overrideWithValue(logger),
        welcomeRepositoryProvider.overrideWithValue(
          PreferencesWelcomeRepository(SharedPreferencesAsync()),
        ),
        registrationRepositoryProvider.overrideWith(
          (ref) => useDemoRegistration()
              ? DemoRegistrationRepository(
                  termsUrl: config.termsOfServiceUrl,
                  privacyUrl: config.privacyPolicyUrl,
                )
              : RemoteRegistrationRepository(
                  RegistrationApi(ref.watch(apiClientProvider)),
                  RegistrationVault(),
                ),
        ),
        loginRepositoryProvider.overrideWith(
          (ref) =>
              demoLogin ??
              RemoteLoginRepository(
                api: LoginApi(ref.watch(apiClientProvider)),
                vault: SessionVault(),
                browser: const SystemWebAuthenticator(),
                issuer: config.apiBaseUrl,
              ),
        ),
        passwordResetRepositoryProvider.overrideWith(
          (ref) => useDemoRegistration()
              ? DemoPasswordResetRepository()
              : RemotePasswordResetRepository(
                  api: PasswordResetApi(ref.watch(apiClientProvider)),
                ),
        ),
        // Until the home page is connected to the backend, a real build
        // keeps the plain signed-in screen.
        discoveryRepositoryProvider.overrideWithValue(demo),
        if (demoItems != null) ...[
          itemRepositoryProvider.overrideWithValue(demoItems),
          safetyRepositoryProvider.overrideWithValue(demoItems),
        ],
        if (demoAccess != null) ...[
          sessionRepositoryProvider.overrideWithValue(demoAccess),
          signInMethodsRepositoryProvider.overrideWithValue(demoAccess),
          settingsSummaryProvider.overrideWith(summarizeSettings),
        ],
        if (demoCommunities != null) ...[
          communityPostsProvider.overrideWithValue(demoCommunities),
          communityPeopleProvider.overrideWithValue(demoCommunities),
          communityMakerProvider.overrideWithValue(demoCommunities),
        ],
        if (demo != null) ...[
          listRepositoryProvider.overrideWithValue(DemoListRepository(demo)),
          planRepositoryProvider.overrideWithValue(DemoPlanRepository(demo)),
          planMakerProvider.overrideWithValue(DemoPlanMaker(demo)),
          planHostProvider.overrideWithValue(DemoPlanHost(demo)),
          planFormStoreProvider.overrideWithValue(SecurePlanFormStore()),
          nowRepositoryProvider.overrideWithValue(DemoNowRepository(demo)),
          chatRepositoryProvider.overrideWithValue(DemoChatRepository(demo)),
          peopleRepositoryProvider.overrideWithValue(
            DemoPeopleRepository(demo),
          ),
          connectionRepositoryProvider.overrideWithValue(
            DemoConnectionRepository(demo),
          ),
          peopleViewStoreProvider.overrideWithValue(
            PreferencesPeopleViewStore(SharedPreferencesAsync()),
          ),
          profileRepositoryProvider.overrideWithValue(
            DemoProfileRepository(demo),
          ),
          accountNamesRepositoryProvider.overrideWithValue(
            DemoAccountNamesRepository(clock: DateTime.now),
          ),
          ownNamesProvider.overrideWith(
            (ref) => ref.watch(accountNamesProvider.future),
          ),
          accountLeavingRepositoryProvider.overrideWithValue(
            DemoAccountLeavingRepository(
              clock: DateTime.now,
              isRecentlySignedIn: isRecentlySignedIn,
            ),
          ),
          alertRepositoryProvider.overrideWithValue(DemoAlertRepository(demo)),
          blockListRepositoryProvider.overrideWithValue(
            DemoBlockListRepository(demo),
          ),
          noticeRepositoryProvider.overrideWithValue(
            DemoNoticeRepository(demo),
          ),
          savedRepositoryProvider.overrideWithValue(DemoSavedRepository(demo)),
          notificationRepositoryProvider.overrideWithValue(
            DemoNotificationRepository(demo),
          ),
          searchRepositoryProvider.overrideWithValue(
            DemoSearchRepository(demo),
          ),
        ],
      ],
      child: DevicePreview(
        enabled: showDevicePreview(),
        builder: (context) => const WeCanApp(),
      ),
    ),
  );
}

/// The licences of the bundled fonts, icons and sample photos, and of the
/// list of areas, ask to travel with the app. Flutter shows them on the licences page.
void _registerLicences() {
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [
      ('Inter', 'assets/fonts/Inter-OFL.txt'),
      ('Inter Tight', 'assets/fonts/InterTight-OFL.txt'),
      ('Phosphor Icons', 'assets/icons/phosphor/LICENSE'),
      ('flutter_gallery_assets', 'assets/demo/LICENSE'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString(file));
    }
    yield const LicenseEntryWithLineBreaks(
      ['Area data'],
      'Survey Department of Nepal and OCHA (CC BY 3.0 IGO), '
      'Nepali Canonical Local Levels and Open Knowledge Nepal (CC BY 4.0), '
      'modified.',
    );
  });
}

/// Whether sign-up and sign-in use [DemoRegistrationRepository] and
/// [DemoLoginRepository] instead of the backend. Debug and profile builds honour `DEMO_REGISTRATION=true`, so
/// smoothness can be judged at full speed; a release build always talks to
/// the real server.
@visibleForTesting
bool useDemoRegistration({
  bool release = kReleaseMode,
  bool requested = const bool.fromEnvironment('DEMO_REGISTRATION'),
}) => !release && requested;

/// Whether to wrap the app in Device Preview's phone frame and controls.
///
/// Only debug runs in a browser or on a desktop show it; on a real phone or
/// simulator the app already has the real screen, so it runs full size.
@visibleForTesting
bool showDevicePreview({
  bool debug = kDebugMode,
  bool web = kIsWeb,
  TargetPlatform? platform,
}) {
  if (!debug) return false;
  if (web) return true;
  return switch (platform ?? defaultTargetPlatform) {
    TargetPlatform.macOS ||
    TargetPlatform.windows ||
    TargetPlatform.linux => true,
    TargetPlatform.iOS ||
    TargetPlatform.android ||
    TargetPlatform.fuchsia => false,
  };
}
