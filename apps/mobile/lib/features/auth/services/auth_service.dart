import 'dart:async';
import '../../../core/models/auth_tokens.dart';
import '../../../core/models/student_avatar.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/offline/offline_outbox_service.dart';
import '../../../core/services/avatar_presets_service.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/updater/services/app_update_service.dart';

class AuthService {
  final ApiClient _client;
  final AuthStorage _storage;

  AuthService({
    ApiClient? client,
    AuthStorage? storage,
  })  : _client = client ?? ApiClient.instance,
        _storage = storage ?? AuthStorage.instance;

  static final RegExp ethiopianPhoneRegex = RegExp(r'^\+251[79]\d{8}$');

  /// Normalizes any valid Ethiopian phone string into standard E.164: +2519XXXXXXXX or +2517XXXXXXXX
  /// Supports raw inputs like 09..., 07..., 9..., 7..., +2510..., +251...
  static String normalizePhone(String input) {
    var cleaned = input.replaceAll(RegExp(r'[\s\-\(\)\.]'), '');
    if (cleaned.startsWith('+2510')) {
      cleaned = '+251${cleaned.substring(5)}';
    } else if (cleaned.startsWith('2510')) {
      cleaned = '+251${cleaned.substring(4)}';
    } else if (cleaned.startsWith('+251')) {
      // kept as is
    } else if (cleaned.startsWith('251')) {
      cleaned = '+$cleaned';
    } else if (cleaned.startsWith('0')) {
      cleaned = '+251${cleaned.substring(1)}';
    } else if (cleaned.startsWith('9') || cleaned.startsWith('7')) {
      cleaned = '+251$cleaned';
    }
    return cleaned;
  }

  static bool isValidPhone(String input) {
    if (input.trim().isEmpty) return false;
    final normalized = normalizePhone(input);
    return ethiopianPhoneRegex.hasMatch(normalized);
  }

  /// Checks if a phone number is already registered in Acedex
  Future<bool> checkPhoneRegistered(String phone) async {
    try {
      final cleanPhone = normalizePhone(phone);
      if (!isValidPhone(cleanPhone)) return false;

      final response = await _client.get(
        '${ApiEndpoints.checkPhone}?phone=${Uri.encodeComponent(cleanPhone)}',
      );
      final data = response['data'] as Map<String, dynamic>;
      return data['registered'] == true;
    } catch (_) {
      // Graceful degradation when network/backend check is unavailable
      return false;
    }
  }

  Future<UserProfile> login({
    required String phone,
    required String pin,
  }) async {
    final cleanPhone = normalizePhone(phone);
    if (!isValidPhone(cleanPhone)) {
      throw const ApiException('Please enter a valid Ethiopian phone number.');
    }
    if (pin.length < 6) {
      throw const ApiException('PIN must be at least 6 digits.');
    }

    final response = await _client.post(
      ApiEndpoints.loginPhone,
      body: {
        'phone': cleanPhone,
        'pin': pin,
      },
    );

    final data = response['data'] as Map<String, dynamic>;
    final tokens = AuthTokens.fromJson(data['tokens'] as Map<String, dynamic>);
    final user = UserProfile.fromJson(data['user'] as Map<String, dynamic>);

    await _storage.saveTokens(tokens);
    await _storage.saveProfile(user);
    await _storage.saveLastPhone(cleanPhone);
    await _storage.saveSessionPin(cleanPhone, pin);
    await _storage.setSeenSplash(true);
    unawaited(AvatarPresetsService.instance.prefetchForGender(user.gender));
    final pendingAvatar = await OfflineOutboxService.instance.hasPendingAvatarUpdate();
    if (!pendingAvatar) {
      if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty) {
        final existing = await _storage.getAvatar();
        final cachedB64 = existing.imageUrl == user.avatarUrl ? existing.dataBase64 : null;
        final cachedFile = existing.imageUrl == user.avatarUrl ? existing.filePath : null;
        await _storage.saveAvatar(
          StudentAvatar.fromAvatarUrl(
            user.avatarUrl,
            cachedBase64: cachedB64,
            cachedFilePath: cachedFile,
          ),
        );
      } else {
        await _storage.saveAvatar(StudentAvatar.defaultInitials);
      }
    }
    if (user.isBetaTester) {
      await AppUpdateService.instance.notifyBetaTesterIfNeeded(user.id);
    }

    return user;
  }

  Future<UserProfile> register({
    required String phone,
    required String pin,
    required String fullName,
    required String gender,
    required int grade,
    String? stream,
    String? candidateId,
  }) async {
    final cleanPhone = normalizePhone(phone);
    if (!isValidPhone(cleanPhone)) {
      throw const ApiException('Please enter a valid Ethiopian phone number.');
    }
    if (pin.length < 6) {
      throw const ApiException('PIN must be at least 6 digits.');
    }
    if (fullName.trim().length < 2) {
      throw const ApiException('Please enter your full name (at least 2 letters).');
    }
    if ((grade == 11 || grade == 12) && (stream == null || stream.isEmpty)) {
      throw const ApiException('Please select your study stream (Natural or Social Science).');
    }

    final body = <String, dynamic>{
      'phone': cleanPhone,
      'pin': pin,
      'fullName': fullName.trim(),
      'gender': gender.toLowerCase(),
      'grade': grade,
    };
    if (grade >= 11 && stream != null) {
      body['stream'] = stream.toLowerCase();
    }
    if (candidateId != null && candidateId.trim().isNotEmpty) {
      body['candidateId'] = candidateId.trim();
    }

    final response = await _client.post(
      ApiEndpoints.registerPhone,
      body: body,
    );

    final data = response['data'] as Map<String, dynamic>;
    final tokens = AuthTokens.fromJson(data['tokens'] as Map<String, dynamic>);
    final user = UserProfile.fromJson(data['user'] as Map<String, dynamic>);

    await _storage.saveTokens(tokens);
    await _storage.saveProfile(user);
    await _storage.saveLastPhone(cleanPhone);
    await _storage.saveSessionPin(cleanPhone, pin);
    await _storage.setSeenSplash(true);
    // Default for all newly registered users is always initials; prefetch gender-scoped Memojis once.
    await _storage.saveAvatar(StudentAvatar.defaultInitials);
    unawaited(
      AvatarPresetsService.instance.prefetchForGender(
        user.gender ?? gender,
      ),
    );
    if (user.isBetaTester) {
      await AppUpdateService.instance.notifyBetaTesterIfNeeded(user.id);
    }

    return user;
  }

  Future<UserProfile?> getProfile() async {
    try {
      final response = await _client.get(
        ApiEndpoints.me,
        requiresAuth: true,
      );
      final data = response['data'];
      if (data is! Map<String, dynamic>) {
        return await _storage.getProfile();
      }
      final userMap = (data['user'] is Map<String, dynamic>)
          ? data['user'] as Map<String, dynamic>
          : data;
      final user = UserProfile.fromJson(userMap);
      await _storage.saveProfile(user);
      if (user.gender != null && user.gender!.isNotEmpty) {
        unawaited(AvatarPresetsService.instance.saveLastGender(user.gender));
        unawaited(AvatarPresetsService.instance.fetchAndCachePresets(gender: user.gender));
      }
      // Never overwrite a local avatar update that is still waiting in the offline outbox!
      final pendingAvatar = await OfflineOutboxService.instance.hasPendingAvatarUpdate();
      if (!pendingAvatar) {
        if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty) {
          final existing = await _storage.getAvatar();
          final cachedB64 = existing.imageUrl == user.avatarUrl ? existing.dataBase64 : null;
          final cachedFile = existing.imageUrl == user.avatarUrl ? existing.filePath : null;
          await _storage.saveAvatar(
            StudentAvatar.fromAvatarUrl(
              user.avatarUrl,
              cachedBase64: cachedB64,
              cachedFilePath: cachedFile,
            ),
          );
        } else {
          await _storage.saveAvatar(StudentAvatar.defaultInitials);
        }
      }
      if (user.isBetaTester) {
        await AppUpdateService.instance.notifyBetaTesterIfNeeded(user.id);
      }
      return user;
    } catch (_) {
      return await _storage.getProfile();
    }
  }

  Future<String?> uploadMediaImage({
    required String dataUrl,
    String scope = 'avatar',
    String? contextRef,
  }) async {
    final response = await _client.post(
      ApiEndpoints.mediaUpload,
      body: {
        'dataUrl': dataUrl,
        'scope': scope,
        if (contextRef != null && contextRef.isNotEmpty) 'contextRef': contextRef,
      },
      requiresAuth: true,
      timeout: const Duration(seconds: 30),
    );
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      final url = data['url'] as String?;
      if (url != null && url.isNotEmpty) return url;
    }
    return null;
  }

  Future<UserProfile?> updateProfile({
    String? displayName,
    String? avatarUrl,
    String? gender,
    int? grade,
    String? stream,
  }) async {
    final body = <String, dynamic>{};
    if (displayName != null) body['displayName'] = displayName.trim();
    if (avatarUrl != null) body['avatarUrl'] = avatarUrl;
    if (gender != null) body['gender'] = gender.toLowerCase();
    if (grade != null) body['grade'] = grade;
    if (stream != null) body['stream'] = stream.toLowerCase();
    if (body.isEmpty) return await _storage.getProfile();

    final response = await _client.patch(
      ApiEndpoints.me,
      body: body,
      requiresAuth: true,
    );
    final data = response['data'];
    if (data is! Map<String, dynamic>) return null;
    final userMap = (data['user'] is Map<String, dynamic>)
        ? data['user'] as Map<String, dynamic>
        : data;
    final user = UserProfile.fromJson(userMap);
    await _storage.saveProfile(user);
    if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty) {
      final existing = await _storage.getAvatar();
      final cachedB64 = existing.imageUrl == user.avatarUrl ? existing.dataBase64 : null;
      await _storage.saveAvatar(
        StudentAvatar.fromAvatarUrl(user.avatarUrl, cachedBase64: cachedB64),
      );
    }
    return user;
  }

  Future<void> logout() async {
    await _storage.clear();
  }
}
