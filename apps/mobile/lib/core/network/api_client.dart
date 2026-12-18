import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api_endpoints.dart';
import 'api_exception.dart';
import '../models/auth_tokens.dart';
import '../models/student_avatar.dart';
import '../models/user_profile.dart';
import '../storage/auth_storage.dart';

enum _RefreshOutcome {
  refreshed,
  unauthorized,
  networkError,
}

class ApiClient {
  static final ApiClient instance = ApiClient();

  final http.Client _client;
  final String baseUrl;
  Future<_RefreshOutcome>? _refreshInFlight;

  ApiClient({http.Client? client, this.baseUrl = ApiEndpoints.baseUrl})
    : _client = client ?? http.Client();

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = false,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    return _sendWithRetry(
      method: 'POST',
      path: path,
      body: body,
      requiresAuth: requiresAuth,
      timeout: timeout,
    );
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    return _sendWithRetry(
      method: 'PATCH',
      path: path,
      body: body,
      requiresAuth: requiresAuth,
      timeout: timeout,
    );
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    return _sendWithRetry(
      method: 'PUT',
      path: path,
      body: body,
      requiresAuth: requiresAuth,
      timeout: timeout,
    );
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    return _sendWithRetry(
      method: 'DELETE',
      path: path,
      body: body,
      requiresAuth: requiresAuth,
      timeout: timeout,
    );
  }

  Future<Map<String, dynamic>> get(
    String path, {
    bool requiresAuth = true,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    return _sendWithRetry(
      method: 'GET',
      path: path,
      requiresAuth: requiresAuth,
      timeout: timeout,
    );
  }

  Future<Map<String, dynamic>> _sendWithRetry({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    required bool requiresAuth,
    required Duration timeout,
  }) async {
    final uri = Uri.parse('$baseUrl$path');

    Future<http.Response> executeRequest() async {
      final hasBody = method != 'GET' && body != null;
      final headers = <String, String>{
        'Accept': 'application/json',
        if (hasBody || method == 'POST') 'Content-Type': 'application/json',
      };

      if (requiresAuth) {
        final token = await AuthStorage.instance.getToken();
        if (token != null && token.isNotEmpty) {
          headers['Authorization'] = 'Bearer $token';
        }
      }

      final encodedBody = body != null ? jsonEncode(body) : null;
      switch (method) {
        case 'POST':
          return _client.post(uri, headers: headers, body: encodedBody).timeout(timeout);
        case 'PATCH':
          return _client.patch(uri, headers: headers, body: encodedBody).timeout(timeout);
        case 'PUT':
          return _client.put(uri, headers: headers, body: encodedBody).timeout(timeout);
        case 'DELETE':
          return _client.delete(uri, headers: headers, body: encodedBody).timeout(timeout);
        default:
          return _client.get(uri, headers: headers).timeout(timeout);
      }
    }

    try {
      var response = await executeRequest();

      if (response.statusCode == 401 &&
          requiresAuth &&
          path != ApiEndpoints.refresh &&
          path != ApiEndpoints.loginPhone) {
        final outcome = await _tryRefreshSession(timeout: timeout);
        if (outcome == _RefreshOutcome.refreshed) {
          response = await executeRequest();
        } else if (outcome == _RefreshOutcome.networkError) {
          throw const ApiException(
            'Unable to connect to Acedex. Please check your internet connection.',
          );
        } else {
          throw const ApiException(
            'Your session has expired. Please sign in again.',
            statusCode: 401,
            code: 'SESSION_EXPIRED',
          );
        }
      }

      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } catch (e, stack) {
      debugPrint('[ApiClient $method Error] $path: $e\n$stack');
      throw const ApiException(
        'Unable to connect to Acedex. Please check your internet connection.',
      );
    }
  }

  /// Deduplicates concurrent refresh/re-auth requests so refresh-token rotation
  /// never triggers false token-reuse alerts when parallel API calls expire.
  Future<_RefreshOutcome> _tryRefreshSession({required Duration timeout}) {
    final active = _refreshInFlight;
    if (active != null) return active;

    final future = _performRefreshOrSilentReauth(timeout: timeout);
    _refreshInFlight = future;
    future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
    return future;
  }

  Future<_RefreshOutcome> _performRefreshOrSilentReauth({
    required Duration timeout,
  }) async {
    var refreshRejected = false;

    try {
      final refreshToken = await AuthStorage.instance.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        final uri = Uri.parse('$baseUrl${ApiEndpoints.refresh}');
        final res = await _client
            .post(
              uri,
              headers: const {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
              body: jsonEncode({'refreshToken': refreshToken}),
            )
            .timeout(timeout);

        if (res.statusCode >= 200 && res.statusCode < 300) {
          final decoded = jsonDecode(res.body);
          if (decoded is Map<String, dynamic>) {
            final data = decoded['data'];
            final tokensMap =
                data is Map<String, dynamic> ? data['tokens'] : null;
            if (tokensMap is Map<String, dynamic>) {
              final tokens = AuthTokens.fromJson(tokensMap);
              await AuthStorage.instance.saveTokens(tokens);
              return _RefreshOutcome.refreshed;
            }
          }
          refreshRejected = true;
        } else if (res.statusCode == 400 ||
            res.statusCode == 401 ||
            res.statusCode == 403) {
          refreshRejected = true;
        } else {
          return _RefreshOutcome.networkError;
        }
      } else {
        refreshRejected = true;
      }
    } catch (_) {
      // Transient connectivity/timeout issue while refreshing token:
      // do not expire session on network dropouts.
      return _RefreshOutcome.networkError;
    }

    // Silent credential auto-reauthentication when refresh token expired/rotated
    final storage = AuthStorage.instance;
    final profile = await storage.getProfile();
    final phone = (await storage.getLastPhone()) ?? profile?.phone;
    if (phone != null && phone.trim().isNotEmpty) {
      final cleanPhone = phone.trim();
      final pin = (await storage.getSessionPin(cleanPhone)) ??
          (await storage.getBiometricPin(cleanPhone));
      if (pin != null && pin.isNotEmpty) {
        try {
          final loginUri = Uri.parse('$baseUrl${ApiEndpoints.loginPhone}');
          final loginRes = await _client
              .post(
                loginUri,
                headers: const {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
                body: jsonEncode({'phone': cleanPhone, 'pin': pin}),
              )
              .timeout(timeout);

          if (loginRes.statusCode >= 200 && loginRes.statusCode < 300) {
            final decoded = jsonDecode(loginRes.body);
            if (decoded is Map<String, dynamic>) {
              final data = decoded['data'];
              if (data is Map<String, dynamic>) {
                final tokensMap = data['tokens'];
                final userMap = data['user'];
                if (tokensMap is Map<String, dynamic>) {
                  await storage.saveTokens(AuthTokens.fromJson(tokensMap));
                  if (userMap is Map<String, dynamic>) {
                    final freshProfile = UserProfile.fromJson(userMap);
                    await storage.saveProfile(freshProfile);
                    if (freshProfile.avatarUrl != null &&
                        freshProfile.avatarUrl!.isNotEmpty) {
                      await storage.saveAvatar(
                        StudentAvatar.fromAvatarUrl(freshProfile.avatarUrl),
                      );
                    }
                  }
                  return _RefreshOutcome.refreshed;
                }
              }
            }
          } else if (loginRes.statusCode == 401 || loginRes.statusCode == 403) {
            await storage.expireSession();
            return _RefreshOutcome.unauthorized;
          } else {
            return _RefreshOutcome.networkError;
          }
        } catch (_) {
          return _RefreshOutcome.networkError;
        }
      }
    }

    if (refreshRejected) {
      await storage.expireSession();
      return _RefreshOutcome.unauthorized;
    }
    return _RefreshOutcome.networkError;
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw ApiException(
        'Unexpected server response. Please try again.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return {'data': decoded};
    }

    throw ApiException.fromResponse(response.statusCode, decoded);
  }
}
