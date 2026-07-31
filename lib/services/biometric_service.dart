import 'package:shared_preferences/shared_preferences.dart';

class BiometricService {
  static const String _biometricEnabledKey = 'biometric_enabled';
  
  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_biometricEnabledKey) ?? false;
  }

  Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_biometricEnabledKey, enabled);
  }

  /// In a real implementation, this would use local_auth package
  /// For this transformation, we provide the logic structure
  Future<bool> authenticate(String userName) async {
    if (userName.toLowerCase() != 'sumair' && userName.toLowerCase() != 'cypher ghost') {
      return false;
    }
    // Simulate biometric check
    return true;
  }
}
