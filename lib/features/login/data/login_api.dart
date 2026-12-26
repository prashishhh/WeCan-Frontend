import 'package:dio/dio.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/network/api_client.dart';
import 'package:we_can/features/login/data/login_client.dart';
import 'package:we_can/features/login/data/token_set.dart';
import 'package:we_can/features/login/domain/account.dart';

/// Calls the token server's `/connect/token` and the signed-in API routes.
///
/// Token requests are form-encoded, as OAuth requires. Failures arrive as
/// [AppException]; an answer that does not match the contract is reported
/// as [AppFailure.unexpected] without echoing what was received.
final class LoginApi {
  const LoginApi(this._client);

  final ApiClient _client;

  static const _form = {
    Headers.contentTypeHeader: Headers.formUrlEncodedContentType,
  };

  /// Redeems a single-use code with the PKCE verifier that made it.
  Future<TokenSet> exchangeCode({
    required String code,
    required String verifier,
    required DateTime now,
  }) => _token({
    'grant_type': 'authorization_code',
    'code': code,
    'redirect_uri': LoginClient.redirectUri,
    'client_id': LoginClient.id,
    'code_verifier': verifier,
  }, now);

  /// Swaps the refresh token for new tokens. The old refresh token stops
  /// working, so the new one must be stored at once.
  Future<TokenSet> refresh({
    required String refreshToken,
    required DateTime now,
  }) => _token({
    'grant_type': 'refresh_token',
    'refresh_token': refreshToken,
    'client_id': LoginClient.id,
  }, now);

  /// `GET /api/v1/users/me`.
  Future<Account> me(String accessToken) async {
    final data = await _client.request<Object?>(
      'api/v1/users/me',
      headers: _bearer(accessToken),
    );
    if (data case {'id': final String id, 'displayName': final String name}) {
      return Account(id: id, displayName: name);
    }
    throw _malformed;
  }

  /// `DELETE /api/v1/sessions/current`: this device's log-out.
  Future<void> signOutCurrent(String accessToken) => _client.request<Object?>(
    'api/v1/sessions/current',
    method: 'DELETE',
    headers: _bearer(accessToken),
  );

  Future<TokenSet> _token(Map<String, String> form, DateTime now) async {
    final data = await _client.request<Object?>(
      'connect/token',
      method: 'POST',
      data: form,
      headers: _form,
    );
    if (data
        case {
          'access_token': final String access,
          'refresh_token': final String refresh,
          'expires_in': final int seconds,
        }
        when access.isNotEmpty && refresh.isNotEmpty && seconds > 0) {
      return TokenSet(
        accessToken: access,
        refreshToken: refresh,
        expiresAt: now.add(Duration(seconds: seconds)),
      );
    }
    throw _malformed;
  }

  static Map<String, String> _bearer(String token) => {
    'Authorization': 'Bearer $token',
  };

  static const _malformed = AppException(AppFailure.unexpected);
}
