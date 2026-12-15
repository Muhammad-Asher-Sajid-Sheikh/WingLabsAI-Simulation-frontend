import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/theme_controller.dart';
import '../home/widgets/home_common.dart';
import '../home/widgets/home_interactive.dart';
import 'data/profile_service.dart';
import 'models/profile_models.dart';
import 'widgets/change_password_sheet.dart';
import 'widgets/help_sheet.dart';
import 'widgets/profile_common.dart';

/// Settings & App Preferences.
/// Switch dabane par UI foran badalta hai, phir backend ko batata hai
/// (fail ho to wapas purani halat).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppSettings? _settings;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await ProfileService.repo.getSettings();
      if (!mounted) return;
      setState(() {
        _settings = s;
        _loading = false;
      });
    } on ProfileException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  Future<void> _change(AppSettings next) async {
    final old = _settings;
    if (old == null) return;
    HapticFeedback.selectionClick();
    setState(() => _settings = next);
    try {
      await ProfileService.repo.updateSettings(next);
    } catch (_) {
      if (!mounted) return;
      setState(() => _settings = old);
      profileSnack(context, 'Could not save setting. Try again.', error: true);
    }
  }

  void _theme(String t) {
    final s = _settings;
    if (s == null || s.theme == t) return;
    // Theme foran lagta hai (poori app badal jati hai), phir backend ko batate hain.
    ThemeController.instance.setMode(t);
    _change(s.copyWith(theme: t));
  }

  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Settings',
      child: _loading
          ? const Column(children: [
              SkeletonBox(height: 90),
              SizedBox(height: 14),
              SkeletonBox(height: 220),
              SizedBox(height: 14),
              SkeletonBox(height: 160),
            ])
          : _error != null
              ? ErrorRetry(message: _error!, onRetry: _load)
              : _content(_settings!),
    );
  }

  Widget _content(AppSettings s) {
    var i = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FadeSlideIn(
          index: i++,
          child: SettingsCard(children: [
            SettingsTile(
              icon: Icons.person_outline_rounded,
              title: 'Profile Settings',
              subtitle: 'Update your personal information',
              onTap: () =>
                  Navigator.of(context).pushNamed(AppRoutes.editProfile),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        FadeSlideIn(index: i++, child: _appearance(s)),
        const SizedBox(height: 18),
        FadeSlideIn(index: i++, child: _notifications(s)),
        const SizedBox(height: 18),
        FadeSlideIn(
          index: i++,
          child: SettingsCard(children: [
            SettingsTile(
              icon: Icons.shield_outlined,
              title: 'Privacy & Security',
              subtitle: 'Change your password',
              onTap: () => showChangePasswordSheet(context),
            ),
            SettingsTile(
              icon: Icons.support_agent_rounded,
              title: 'Help & Support',
              subtitle: 'FAQs and contact',
              onTap: () => showHelpSheet(context),
            ),
            SettingsTile(
              icon: Icons.info_outline_rounded,
              title: 'About WingLabs',
              subtitle: 'App version 1.0.0',
              trailing: const TileBadge('v1.0.0'),
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.about),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        FadeSlideIn(
          index: i++,
          child: SettingsCard(
            borderColor: kDanger.withAlpha(60),
            color: kDanger.withAlpha(10),
            children: [
              SettingsTile(
                icon: Icons.logout_rounded,
                title: 'Log Out',
                subtitle: 'Sign out from your account',
                danger: true,
                onTap: () => confirmAndLogout(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _appearance(AppSettings s) {
    Widget tile(String key, String label, IconData icon) {
      final selected = s.theme == key;
      return Expanded(
        child: Pressable(
          onTap: () => _theme(key),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: selected ? AppColors.softBlue2 : AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.softBlue,
                width: selected ? 1.8 : 1.2,
              ),
            ),
            child: Column(
              children: [
                Icon(icon,
                    color: selected ? AppColors.primary : AppColors.textGrey),
                const SizedBox(height: 6),
                Text(label,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color:
                            selected ? AppColors.primary : AppColors.navy)),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBubble(Icons.palette_outlined),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Appearance', style: headingStyle(size: 16.5)),
                  Text('Choose your preferred theme',
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textGrey)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              tile('light', 'Light', Icons.wb_sunny_rounded),
              const SizedBox(width: 10),
              tile('dark', 'Dark', Icons.dark_mode_rounded),
              const SizedBox(width: 10),
              tile('system', 'System', Icons.brightness_6_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _notifications(AppSettings s) {
    Widget sw(IconData icon, String title, bool value,
        ValueChanged<bool> onChanged) {
      return SettingsTile(
        icon: icon,
        title: title,
        trailing: Switch(value: value, onChanged: onChanged),
        onTap: () => onChanged(!value),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text('Notifications', style: headingStyle(size: 18)),
        ),
        SettingsCard(children: [
          sw(Icons.alarm_rounded, 'Study Reminders', s.studyReminders,
              (v) => _change(s.copyWith(studyReminders: v))),
          sw(Icons.emoji_events_outlined, 'Achievement Alerts',
              s.achievementAlerts,
              (v) => _change(s.copyWith(achievementAlerts: v))),
          sw(Icons.campaign_outlined, 'Course Updates', s.courseUpdates,
              (v) => _change(s.copyWith(courseUpdates: v))),
          sw(Icons.quiz_outlined, 'Quiz Reminders', s.quizReminders,
              (v) => _change(s.copyWith(quizReminders: v))),
        ]),
      ],
    );
  }
}
