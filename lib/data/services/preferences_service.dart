import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  static const String _onboardingKey = 'onboarding_completed';
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _notificationHourKey = 'notification_hour';
  static const String _notificationMinuteKey = 'notification_minute';

  static PreferencesService? _instance;
  static SharedPreferences? _prefs;

  PreferencesService._();

  static Future<PreferencesService> getInstance() async {
    _instance ??= PreferencesService._();
    _prefs ??= await SharedPreferences.getInstance();
    return _instance!;
  }

  // ═══════════════════════ Onboarding ═══════════════════════

  bool get isOnboardingCompleted =>
      _prefs?.getBool(_onboardingKey) ?? false;

  Future<void> setOnboardingCompleted(bool value) async {
    await _prefs?.setBool(_onboardingKey, value);
  }

  // ═══════════════════════ Notifications ═══════════════════════

  bool get isNotificationsEnabled =>
      _prefs?.getBool(_notificationsEnabledKey) ?? false;

  Future<void> setNotificationsEnabled(bool value) async {
    await _prefs?.setBool(_notificationsEnabledKey, value);
  }

  int get notificationHour => _prefs?.getInt(_notificationHourKey) ?? 17;

  Future<void> setNotificationHour(int hour) async {
    await _prefs?.setInt(_notificationHourKey, hour);
  }

  int get notificationMinute =>
      _prefs?.getInt(_notificationMinuteKey) ?? 0;

  Future<void> setNotificationMinute(int minute) async {
    await _prefs?.setInt(_notificationMinuteKey, minute);
  }

  String get notificationTime {
    final hour = notificationHour.toString().padLeft(2, '0');
    final minute = notificationMinute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  // ═══════════════════════ Clear ═══════════════════════

  /// مسح كل الإعدادات (عند تسجيل الخروج مثلاً)
  Future<void> clearAll() async {
    await _prefs?.clear();
  }
}