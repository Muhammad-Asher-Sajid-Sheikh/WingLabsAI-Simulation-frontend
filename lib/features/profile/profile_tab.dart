import '../activity/activity_screen.dart';
import '../certificates/certificate_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/background_blobs.dart';
import '../home/models/home_models.dart';
import '../home/widgets/home_common.dart';
import '../home/widgets/home_interactive.dart';
import '../home/widgets/stat_sheets.dart';
import '../puzzle/daily_puzzle_screen.dart';
import '../puzzle/data/puzzle_service.dart';
import '../puzzle/models/puzzle_models.dart';
import 'data/profile_service.dart';
import 'models/profile_models.dart';
import 'widgets/help_sheet.dart';
import 'widgets/profile_avatar.dart';
import 'widgets/profile_common.dart';
import 'widgets/profile_sections.dart';

/// Dashboard ka Profile tab (tab index 2).
/// Data ProfileService.repo se aata hai (abhi dummy). Backend lagane par is
/// file ko haath lagane ki zaroorat nahi.
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  UserProfile? _profile;
  List<DayActivity>? _week;
  PuzzleStats? _puzzle;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final p = await ProfileService.repo.getProfile();
      if (!mounted) return;
      setState(() {
        _profile = p;
        _loading = false;
        _error = null;
      });
      _loadExtras();
    } on ProfileException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        // Silent refresh fail ho to purana data rehne do.
        if (_profile == null || !silent) _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_profile == null || !silent) {
          _error = 'Something went wrong. Please try again.';
        }
      });
    }
  }

  /// Week strip aur puzzle stats alag se aate hain: fail hon to profile phir bhi chalta hai.
  Future<void> _loadExtras() async {
    ProfileService.repo.getWeekActivity().then((w) {
      if (mounted) setState(() => _week = w);
    }, onError: (_) {});
    PuzzleService.repo.getStats().then((s) {
      if (mounted) setState(() => _puzzle = s);
    }, onError: (_) {});
  }

  Future<void> _openPuzzle() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const DailyPuzzleScreen()));
    if (mounted) _load(silent: true); // points / stats badal sakte hain
  }

  Future<void> _openEdit() async {
    final changed =
        await Navigator.of(context)
            .pushNamed(AppRoutes.editProfile, arguments: _profile);
    if (changed == true && mounted) _load(silent: true);
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).pushNamed(AppRoutes.settings);
    // Settings se wapas aane par profile (naam/avatar) taza kar lo.
    if (mounted) _load(silent: true);
  }

  /// Avatar badalna: UI foran badalta hai, fail ho to wapas purana.
  Future<void> _pickAvatar() async {
    final p = _profile;
    if (p == null) return;
    HapticFeedback.selectionClick();
    final key = await showAvatarPicker(context,
        name: p.name, current: p.avatarKey);
    if (key == null || key == p.avatarKey || !mounted) return;
    setState(() => _profile = p.copyWith(avatarKey: key));
    try {
      final saved = await ProfileService.repo.updateAvatar(key);
      if (!mounted) return;
      setState(() => _profile = saved);
    } catch (_) {
      if (!mounted) return;
      setState(() => _profile = p);
      profileSnack(context, 'Could not update avatar. Try again.', error: true);
    }
  }

  void _openStat(StatKind kind, UserProfile p) {
    HapticFeedback.selectionClick();
    // Home ki existing detail sheet; sirf points/streak chahiye.
    showStatSheet(
        context, kind, HomeStats(points: p.points, streak: p.streak, progress: 0));
  }

  @override
  Widget build(BuildContext context) {
    return BackgroundBlobs(
      lightTop: true,
      child: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _load(silent: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _topBar(),
                const SizedBox(height: 18),
                if (_loading)
                  _skeleton()
                else if (_error != null)
                  ErrorRetry(message: _error!, onRetry: _load)
                else
                  _content(_profile!),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        Expanded(
          child: Text('Profile',
              style: headingStyle(
                  size: 28, weight: FontWeight.w800, letterSpacing: -0.6)),
        ),
        Pressable(
          scale: 0.92,
          onTap: _openSettings,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.softBlue, width: 1.2),
            ),
            child: Icon(Icons.settings_outlined, color: AppColors.navy),
          ),
        ),
      ],
    );
  }

  Widget _skeleton() {
    return const Column(
      children: [
        SkeletonBox(height: 250),
        SizedBox(height: 14),
        SkeletonBox(height: 84),
        SizedBox(height: 14),
        SkeletonBox(height: 120),
        SizedBox(height: 14),
        SkeletonBox(height: 200),
      ],
    );
  }

  Widget _content(UserProfile p) {
    var i = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FadeSlideIn(
          index: i++,
          child: ProfileHero(
            profile: p,
            onEdit: _openEdit,
            onAvatar: _pickAvatar,
            onPoints: () => _openStat(StatKind.points, p),
            onStreak: () => _openStat(StatKind.streak, p),
            onCertificates: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const MyCertificatesScreen())),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          index: i++,
          child: WeekStreakCard(days: _week, streak: p.streak),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(index: i++, child: LevelJourneyCard(level: p.levelInfo)),
        const SizedBox(height: 16),
        FadeSlideIn(
          index: i++,
          child: PuzzleProfileCard(stats: _puzzle, onPlay: _openPuzzle),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
            index: i++, child: AchievementsGrid(profile: p, puzzle: _puzzle)),
        const SizedBox(height: 16),
        FadeSlideIn(index: i++, child: _completionCard(p)),
        const SizedBox(height: 16),
        FadeSlideIn(index: i++, child: _quickAppearance()),
        const SizedBox(height: 16),
        FadeSlideIn(index: i++, child: _infoCard(p)),
        const SizedBox(height: 16),
        FadeSlideIn(index: i++, child: _menu()),
        const SizedBox(height: 16),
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

  // ---------------------------------------------------- profile completion
  Widget _completionCard(UserProfile p) {
    final checks = <String, bool>{
      'Name': p.name.trim().isNotEmpty,
      'University': p.university.trim().isNotEmpty,
      'Degree': p.degree.trim().isNotEmpty,
      'Semester': p.semester.trim().isNotEmpty,
      'Learning style': p.learningPreference.trim().isNotEmpty,
      'About me': p.about.trim().isNotEmpty,
    };
    final done = checks.values.where((v) => v).length;
    final pct = done / checks.length;
    final missing =
        checks.entries.where((e) => !e.value).map((e) => e.key).toList();
    final complete = missing.isEmpty;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBubble(complete
                  ? Icons.verified_rounded
                  : Icons.checklist_rtl_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                    complete ? 'Profile complete' : 'Complete your profile',
                    style: headingStyle(size: 17)),
              ),
              Text('${(pct * 100).round()}%',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedProgressBar(value: pct, minHeight: 9),
          const SizedBox(height: 12),
          if (complete)
            Text('Great job! Your AI quizzes are personalised for you.',
                style: TextStyle(
                    fontSize: 13.5, height: 1.4, color: AppColors.textGrey))
          else ...[
            Text('Add these to get better recommendations:',
                style: TextStyle(
                    fontSize: 13.5, height: 1.4, color: AppColors.textGrey)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in missing)
                  Pressable(
                    scale: 0.94,
                    onTap: _openEdit,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.softBlue2,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.softBlue),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_rounded,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text(m,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primary)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // --------------------------------------------------- quick appearance
  Future<void> _setTheme(String t) async {
    if (ThemeController.instance.mode == t) return;
    HapticFeedback.selectionClick();
    ThemeController.instance.setMode(t);
    try {
      final s = await ProfileService.repo.getSettings();
      await ProfileService.repo.updateSettings(s.copyWith(theme: t));
    } catch (_) {
      // Theme local mein lag chuka hai; backend save fail ho to chup raho.
    }
  }

  Widget _quickAppearance() {
    final mode = ThemeController.instance.mode;
    Widget seg(String key, String label, IconData icon) {
      final sel = mode == key;
      return Expanded(
        child: Pressable(
          scale: 0.95,
          onTap: () => _setTheme(key),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: sel ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 18, color: sel ? Colors.white : AppColors.textGrey),
                const SizedBox(width: 6),
                Text(label,
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: sel ? Colors.white : AppColors.textGrey)),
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
              Expanded(
                  child: Text('Appearance', style: headingStyle(size: 17))),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.softBlue2,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                seg('light', 'Light', Icons.wb_sunny_rounded),
                seg('dark', 'Dark', Icons.dark_mode_rounded),
                seg('system', 'Auto', Icons.brightness_6_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(UserProfile p) {
    final rows = <Widget>[
      _infoRow(Icons.account_balance_rounded, 'University', p.university),
      _infoRow(Icons.school_rounded, 'Degree', p.degree),
      _infoRow(Icons.calendar_month_rounded, 'Semester', p.semester),
      _infoRow(Icons.psychology_alt_rounded, 'Learning style',
          p.learningPreference),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('About me', style: headingStyle(size: 18))),
              GestureDetector(
                onTap: _openEdit,
                child: const Text('Edit',
                    style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            p.about.isEmpty
                ? 'Tell us a little about yourself.'
                : p.about,
            style: TextStyle(
                fontSize: 14.5, height: 1.5, color: AppColors.textGrey),
          ),
          const SizedBox(height: 14),
          ...rows,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Text(label,
              style:
                  TextStyle(fontSize: 14.5, color: AppColors.textGrey)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(value.isEmpty ? '—' : value,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy)),
          ),
        ],
      ),
    );
  }

  Widget _menu() {
    return SettingsCard(
      children: [
        SettingsTile(
          icon: Icons.history_rounded,
          title: 'My Activity',
          subtitle: 'Quiz history and flight simulator scores',
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ActivityScreen())),
        ),
        SettingsTile(
          icon: Icons.settings_outlined,
          title: 'Settings & Preferences',
          subtitle: 'Notifications, appearance, security',
          onTap: _openSettings,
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
          subtitle: 'Our mission and features',
          trailing: const TileBadge('v1.0.0'),
          onTap: () => Navigator.of(context).pushNamed(AppRoutes.about),
        ),
      ],
    );
  }
}
