import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../Providers/auth_provider.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/services/preferences_service.dart';
import '../../../../data/services/notification_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/Utils/haptic_helper.dart';

/// بطاقة الإعدادات (الإشعارات + اللغة)
class ProfileSettingsCard extends StatefulWidget {
  final UserModel user;

  const ProfileSettingsCard({
    super.key,
    required this.user,
  });

  @override
  State<ProfileSettingsCard> createState() => _ProfileSettingsCardState();
}

class _ProfileSettingsCardState extends State<ProfileSettingsCard> {
  bool _notificationsEnabled = false;
  int _notificationHour = 17;
  int _notificationMinute = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await PreferencesService.getInstance();
    if (mounted) {
      setState(() {
        _notificationsEnabled = prefs.isNotificationsEnabled;
        _notificationHour = prefs.notificationHour;
        _notificationMinute = prefs.notificationMinute;
        _isLoading = false;
      });
    }
  }

  String get _notificationTime {
    final hour = _notificationHour.toString().padLeft(2, '0');
    final minute = _notificationMinute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _toggleNotifications(bool value) async {
    HapticHelper.selection();

    final prefs = await PreferencesService.getInstance();
    final notifService = NotificationService();

    if (value) {
      final granted = await notifService.requestPermission();
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('يجب السماح بالإشعارات أولاً'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
        return;
      }
      await notifService.scheduleDailyWorkoutReminder(
        hour: _notificationHour,
        minute: _notificationMinute,
      );
    } else {
      await notifService.cancelAll();
    }

    await prefs.setNotificationsEnabled(value);
    if (mounted) {
      setState(() => _notificationsEnabled = value);
    }
  }

  Future<void> _selectTime() async {
    HapticHelper.light();
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _notificationHour,
        minute: _notificationMinute,
      ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.primaryColor,
              surface: AppTheme.surfaceColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (time != null) {
      HapticHelper.success();
      final prefs = await PreferencesService.getInstance();
      await prefs.setNotificationHour(time.hour);
      await prefs.setNotificationMinute(time.minute);

      if (_notificationsEnabled) {
        final notifService = NotificationService();
        await notifService.cancelAll();
        await notifService.scheduleDailyWorkoutReminder(
          hour: time.hour,
          minute: time.minute,
        );
      }

      if (mounted) {
        setState(() {
          _notificationHour = time.hour;
          _notificationMinute = time.minute;
        });
      }
    }
  }

  Future<void> _changeLanguage() async {
    HapticHelper.light();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.textSecondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'اختار اللغة',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...AppLanguage.values.map((lang) {
              final isSelected = widget.user.language == lang;
              return ListTile(
                leading: Text(
                  lang.flag,
                  style: const TextStyle(fontSize: 28),
                ),
                title: Text(lang.displayName),
                trailing: isSelected
                    ? const Icon(
                  Icons.check_circle,
                  color: AppTheme.secondaryColor,
                )
                    : null,
                onTap: () async {
                  HapticHelper.success();
                  Navigator.pop(ctx);

                  final auth =
                  Provider.of<AuthProvider>(context, listen: false);
                  await auth.updateProfile(language: lang);

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('✅ تم تغيير اللغة إلى ${lang.displayName}'),
                        backgroundColor: AppTheme.secondaryColor,
                      ),
                    );
                  }
                },
              );
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.settings, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  'الإعدادات',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // الإشعارات
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('تنبيه يومي للتمرين'),
              subtitle: Text(
                _notificationsEnabled
                    ? 'يومياً الساعة $_notificationTime'
                    : 'الإشعارات معطلة',
                style: const TextStyle(fontSize: 12),
              ),
              value: _notificationsEnabled,
              activeColor: AppTheme.primaryColor,
              onChanged: _toggleNotifications,
            ),

            if (_notificationsEnabled) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.access_time,
                  color: AppTheme.textSecondary,
                ),
                title: const Text('وقت التنبيه'),
                trailing: Text(
                  _notificationTime,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                    fontSize: 16,
                  ),
                ),
                onTap: _selectTime,
              ),
            ],

            const Divider(),

            // اللغة
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.language,
                color: AppTheme.textSecondary,
              ),
              title: const Text('اللغة'),
              subtitle: Text(
                widget.user.language.displayName,
                style: const TextStyle(fontSize: 12),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.user.language.flag,
                    style: const TextStyle(fontSize: 24),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_left,
                    color: AppTheme.textSecondary,
                  ),
                ],
              ),
              onTap: _changeLanguage,
            ),
          ],
        ),
      ),
    );
  }
}