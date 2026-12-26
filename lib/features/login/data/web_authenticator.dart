import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:we_can/features/login/domain/sign_in_cancelled.dart';

/// Opens a page in the system's secure browser sheet and returns the
/// address it finally redirects to with [callbackScheme].
abstract interface class WebAuthenticator {
  /// Throws [SignInCancelled] when the person closes the sheet.
  Future<Uri> authenticate(Uri url, {required String callbackScheme});
}

/// Uses ASWebAuthenticationSession on iOS and Custom Tabs on Android.
///
/// The session is ephemeral: it shares no cookies with Safari or Chrome,
/// which also spares iOS's "wants to use … to sign in" prompt. The page
/// keeps no sign-in cookie anyway.
final class SystemWebAuthenticator implements WebAuthenticator {
  const SystemWebAuthenticator();

  @override
  Future<Uri> authenticate(Uri url, {required String callbackScheme}) async {
    try {
      final result = await FlutterWebAuth2.authenticate(
        url: url.toString(),
        callbackUrlScheme: callbackScheme,
        options: const FlutterWebAuth2Options(preferEphemeral: true),
      );
      return Uri.parse(result);
    } on PlatformException catch (error) {
      if (error.code == 'CANCELED') throw const SignInCancelled();
      rethrow;
    }
  }
}
