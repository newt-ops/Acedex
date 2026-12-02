import 'package:local_auth/local_auth.dart';
import '../../../core/storage/auth_storage.dart';

/// Biometric authentication & device-bound PIN autofill helper for [LoginPinScreen].
class BiometricAuthService {
  final LocalAuthentication _localAuth;

  BiometricAuthService({LocalAuthentication? localAuth})
    : _localAuth = localAuth ?? LocalAuthentication();

  Future<bool> isBiometricAvailable() async {
    try {
      final isSupported = await _localAuth.isDeviceSupported();
      if (!isSupported) return false;
      final canCheck = await _localAuth.canCheckBiometrics;
      final enrolled = await _localAuth.getAvailableBiometrics();
      return canCheck || enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate({
    String localizedReason =
        'Verify with biometrics to autofill your Acedex PIN',
  }) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  Future<String?> getSavedPin(String normalizedPhone) {
    return AuthStorage.instance.getBiometricPin(normalizedPhone);
  }

  Future<void> savePin(String normalizedPhone, String pin) {
    return AuthStorage.instance.saveBiometricPin(normalizedPhone, pin);
  }
}
