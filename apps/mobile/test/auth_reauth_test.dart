import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/models/auth_tokens.dart';
import 'package:acedex/core/models/student_avatar.dart';
import 'package:acedex/core/network/api_client.dart';
import 'package:acedex/core/network/api_endpoints.dart';
import 'package:acedex/core/storage/auth_storage.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AuthStorage.instance.clear();
  });

  test('ApiClient silently reauthenticates via saved PIN when refresh token fails', () async {
    final storage = AuthStorage.instance;
    await storage.saveTokens(
      const AuthTokens(
        accessToken: 'expired-access-token',
        refreshToken: 'expired-refresh-token',
        expiresIn: 900,
      ),
    );
    await storage.saveLastPhone('+251911223344');
    await storage.saveSessionPin('+251911223344', '123456');

    var protectedCalls = 0;
    var refreshCalls = 0;
    var loginCalls = 0;

    final client = ApiClient(
      baseUrl: 'https://example.test',
      client: MockClient((request) async {
        final path = request.url.path;
        if (path == ApiEndpoints.refresh) {
          refreshCalls++;
          return http.Response(
            jsonEncode({'success': false, 'error': {'message': 'Refresh expired'}}),
            401,
          );
        }
        if (path == ApiEndpoints.loginPhone) {
          loginCalls++;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'user': {
                  'id': 'u1',
                  'acedexId': 'ACX-26-0001',
                  'displayName': 'Aymen',
                  'phone': '+251911223344',
                  'avatarUrl': 'preset:scholar',
                  'role': 'student',
                  'status': 'active',
                },
                'tokens': {
                  'accessToken': 'fresh-access-token',
                  'refreshToken': 'fresh-refresh-token',
                },
              },
            }),
            200,
          );
        }
        if (path == '/api/v1/protected') {
          protectedCalls++;
          final auth = request.headers['Authorization'];
          if (auth == 'Bearer expired-access-token') {
            return http.Response(
              jsonEncode({'success': false, 'error': {'message': 'Expired'}}),
              401,
            );
          }
          if (auth == 'Bearer fresh-access-token') {
            return http.Response(
              jsonEncode({'success': true, 'data': {'ok': true}}),
              200,
            );
          }
        }
        return http.Response('{}', 404);
      }),
    );

    final res = await client.get('/api/v1/protected', requiresAuth: true);
    expect(res['data']['ok'], isTrue);
    expect(protectedCalls, 2);
    expect(refreshCalls, 1);
    expect(loginCalls, 1);
    expect(storage.sessionExpiredNotifier.value, isFalse);
    expect(await storage.getToken(), 'fresh-access-token');
    expect(storage.avatarNotifier.value.presetId, 'default');
  });

  test('StudentAvatar serializes and restores memoji preset and base64 custom avatars', () {
    const presetAvatar = StudentAvatar.memoji(
      id: 'memoji_male_1',
      imageUrl: 'https://cdn.alpha-cut.com/acedex/presets/avatars/male/memoji1.png',
    );
    final presetUrl = presetAvatar.toAvatarUrl();
    expect(presetUrl, 'https://cdn.alpha-cut.com/acedex/presets/avatars/male/memoji1.png');
    expect(StudentAvatar.fromAvatarUrl(presetUrl).imageUrl, presetUrl);

    expect(
      StudentAvatar.fromAvatarUrl('preset:scholar'),
      StudentAvatar.defaultInitials,
    );

    const customAvatar = StudentAvatar.custom(dataBase64: 'YWJjMTIz');
    final customUrl = customAvatar.toAvatarUrl();
    expect(customUrl, 'data:image/jpeg;base64,YWJjMTIz');
    expect(StudentAvatar.fromAvatarUrl(customUrl).dataBase64, 'YWJjMTIz');
    expect(StudentAvatar.fromAvatarUrl(customUrl).type, StudentAvatarType.custom);
  });
}
