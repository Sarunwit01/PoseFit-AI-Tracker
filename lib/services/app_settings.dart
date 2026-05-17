import 'package:shared_preferences/shared_preferences.dart';

/// ⚙️ AppSettings — ตั้งค่าแอป (SharedPreferences)
class AppSettings {
  static const _keyTtsEnabled = 'tts_enabled';
  static const _keyHapticEnabled = 'haptic_enabled';
  static const _keyRestDuration = 'rest_duration';
  static const _keyOnboardingDone = 'onboarding_done';

  static Future<bool> getTtsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyTtsEnabled) ?? true;
  }

  static Future<void> setTtsEnabled(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyTtsEnabled, v);
  }

  static Future<bool> getHapticEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHapticEnabled) ?? true;
  }

  static Future<void> setHapticEnabled(bool v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHapticEnabled, v);
  }

  static Future<int> getRestDuration() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyRestDuration) ?? 15;
  }

  static Future<void> setRestDuration(int v) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyRestDuration, v);
  }

  static Future<bool> isOnboardingDone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboardingDone) ?? false;
  }

  static Future<void> setOnboardingDone() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboardingDone, true);
  }
}
