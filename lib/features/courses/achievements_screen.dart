import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/background_blobs.dart';
import '../home/widgets/home_common.dart';
import '../home/widgets/home_interactive.dart';
import 'data/courses_service.dart';
import 'leaderboard_screen.dart';
import 'models/course_models.dart';

/// Achievements: level, streak, is hafte ki activity aur badges.
/// Data CoursesService.repo.getAchievements() se aata hai.
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  AchievementsData? _data;
  String? _error;
  bool _loading = true;
  String _show = 'All';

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
      final d = await CoursesService.repo.getAchievements();
      if (!mounted) return;
      setState(() {
        _data = d;
        _loading = false;
      });
    } on CoursesException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Could not load achievements. Try again.');
    }
  }

  void _fail(String msg) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = msg;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BackgroundBlobs(
        lightTop: true,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    Pressable(
                      onTap: () => Navigator.of(context).maybePop(),
                      scale: 0.9,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surface,
                          border:
                              Border.all(color: AppColors.softBlue, width: 1.2),
                        ),
                        child: Icon(Icons.arrow_back_rounded,
                            color: AppColors.navy),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text('Achievements', style: headingStyle(size: 22)),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Leaderboard',
                      icon: Icon(Icons.leaderboard_rounded,
                          color: AppColors.navy),
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const LeaderboardScreen())),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    children: [
                      if (_loading)
                        const Column(
                          children: [
                            SkeletonBox(height: 150),
                            SizedBox(height: 16),
                            SkeletonBox(height: 190),
                            SizedBox(height: 16),
                            SkeletonBox(height: 300),
                          ],
                        )
                      else if (_error != null)
                        ErrorRetry(message: _error!, onRetry: _load)
                      else
                        ..._content(_data!),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(AchievementsData d) {
    final unlocked = d.badges.where((b) => b.unlocked).length;
    final shown = d.badges
        .where((b) => _show == 'All' || b.unlocked == (_show == 'Unlocked'))
        .toList();
    return [
      FadeSlideIn(index: 0, child: _levelCard(d)),
      const SizedBox(height: 16),
      FadeSlideIn(index: 1, child: _streakCard(d)),
      const SizedBox(height: 24),
      FadeSlideIn(
        index: 2,
        child: SectionTitle('Badges ($unlocked/${d.badges.length})'),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final f in const ['All', 'Unlocked', 'Locked'])
          ChoiceChip(
            label: Text(f),
            selected: _show == f,
            onSelected: (_) => setState(() => _show = f),
          ),
      ]),
      const SizedBox(height: 12),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: shown.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: 190,
        ),
        itemBuilder: (_, i) => FadeSlideIn(
          index: 3 + (i < 4 ? i : 4),
          child: _badgeCard(shown[i]),
        ),
      ),
    ];
  }

  Widget _levelCard(AchievementsData d) {
    final toNext = d.nextLevelPoints - d.points;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(70),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                    color: Color(0x33FFFFFF), shape: BoxShape.circle),
                child: const Icon(Icons.workspace_premium_rounded,
                    color: Colors.white, size: 30),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Level ${d.level}',
                        style: const TextStyle(
                            color: Color(0xDDFFFFFF), fontSize: 13)),
                    Text(d.levelName,
                        style: headingStyle(
                            size: 24, color: Colors.white, weight: FontWeight.w800)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${d.points}',
                      style: headingStyle(
                          size: 24, color: Colors.white, weight: FontWeight.w800)),
                  const Text('points',
                      style:
                          TextStyle(color: Color(0xDDFFFFFF), fontSize: 12.5)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: d.levelProgress),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 8,
                backgroundColor: const Color(0x40FFFFFF),
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            toNext > 0
                ? '$toNext points to the next level'
                : 'Top level reached!',
            style: const TextStyle(color: Color(0xDDFFFFFF), fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  Widget _streakCard(AchievementsData d) {
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final mins = d.weeklyMinutes.length == 7
        ? d.weeklyMinutes
        : List<int>.filled(7, 0);
    int maxMin = 1;
    for (final m in mins) {
      if (m > maxMin) maxMin = m;
    }
    final today = DateTime.now().weekday - 1; // Mon = 0
    final total = mins.fold<int>(0, (a, b) => a + b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBubble(Icons.local_fire_department_rounded),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${d.streak}-day streak',
                        style: headingStyle(size: 17)),
                    Text('Longest: ${d.longestStreak} days',
                        style: TextStyle(
                            fontSize: 12.5, color: AppColors.textGrey)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$total min',
                      style: headingStyle(size: 15, color: AppColors.primary)),
                  Text('this week',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textGrey)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 100,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                              begin: 0,
                              end: mins[i] == 0 ? 6 : 8 + 56 * mins[i] / maxMin),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (_, h, __) => Container(
                            width: 18,
                            height: h,
                            decoration: BoxDecoration(
                              color: mins[i] == 0
                                  ? AppColors.softBlue
                                  : (i == today
                                      ? AppColors.primary
                                      : AppColors.primaryLight.withAlpha(150)),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(labels[i],
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: i == today
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: i == today
                                    ? AppColors.primary
                                    : AppColors.textGrey)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _tierNames = ['Bronze', 'Silver', 'Gold'];
  static const _tierColors = [
    [Color(0xFFE09A62), Color(0xFF9C5428)],
    [Color(0xFFB7C6DA), Color(0xFF66788F)],
    [Color(0xFFFFD34E), Color(0xFFD98A00)],
  ];

  Widget _medal(AchievementBadge b, double size) {
    final colors = _tierColors[b.tier.clamp(0, 2).toInt()];
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: const StarBorder.polygon(sides: 6, pointRounding: 0.25),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: b.unlocked
              ? colors
              : [AppColors.softBlue2, AppColors.softBlue],
        ),
      ),
      child: Icon(b.unlocked ? iconForKey(b.iconKey) : Icons.lock_rounded,
          size: size * 0.45,
          color: b.unlocked ? Colors.white : AppColors.textGrey),
    );
  }

  void _showBadge(AchievementBadge b) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.4, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: _medal(b, 120),
            ),
            const SizedBox(height: 14),
            Text(b.title, style: headingStyle(size: 20)),
            Text('${_tierNames[b.tier.clamp(0, 2).toInt()]} badge',
                style: TextStyle(color: AppColors.textGrey)),
            const SizedBox(height: 8),
            Text(b.description,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.navy)),
            const SizedBox(height: 14),
            AnimatedProgressBar(value: b.progress),
            const SizedBox(height: 6),
            Text(b.unlocked ? 'Unlocked' : '${(b.progress * 100).round()}% there',
                style: const TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.w800)),
          ]),
        ),
      ),
    );
  }

  Widget _badgeCard(AchievementBadge b) {
    return Pressable(
      onTap: () => _showBadge(b),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: cardDeco(),
        child: Column(children: [
          _medal(b, 72),
          const SizedBox(height: 8),
          Text(b.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: headingStyle(size: 14.5)),
          const SizedBox(height: 2),
          Text(b.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12, height: 1.3, color: AppColors.textGrey)),
          const Spacer(),
          AnimatedProgressBar(value: b.progress, minHeight: 5),
        ]),
      ),
    );
  }
}
