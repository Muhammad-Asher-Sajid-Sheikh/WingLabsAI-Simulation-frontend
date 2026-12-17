import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../../home/widgets/home_common.dart';
import '../../home/widgets/home_effects.dart';
import '../../home/widgets/home_interactive.dart';
import '../../home/widgets/stat_sheets.dart' show kPointsPerLevel;
import '../../puzzle/models/puzzle_models.dart';
import '../../puzzle/widgets/puzzle_widgets.dart';
import '../models/profile_models.dart';
import 'profile_avatar.dart';
import 'profile_common.dart';

/// Profile tab ke naye sections: hero (level ring + glass stats), "This week"
/// streak, level journey, Daily Puzzle stats, achievements grid.

const Color _fire = Color(0xFFF2711C);

// ================================================================== hero

class ProfileHero extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onEdit;
  final VoidCallback onAvatar;
  final VoidCallback onPoints;
  final VoidCallback onStreak;
  final VoidCallback onCertificates;

  const ProfileHero({
    super.key,
    required this.profile,
    required this.onEdit,
    required this.onAvatar,
    required this.onPoints,
    required this.onStreak,
    required this.onCertificates,
  });

  Widget _bubble(double size, int alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withAlpha(alpha),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final lv = p.levelInfo;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B7BFF), Color(0xFF0F5BD8), Color(0xFF3A2FB8)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(80),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(right: -50, top: -50, child: _bubble(180, 22)),
          Positioned(left: -40, bottom: 40, child: _bubble(130, 14)),
          Positioned(
              right: 30,
              top: 120,
              child: Floating(dy: 6, child: _bubble(22, 30))),
          Positioned(
              left: 26,
              top: 30,
              child: Floating(dy: 5, child: _bubble(14, 36))),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 26, 18, 18),
            child: Column(
              children: [
                _avatar(p, lv),
                const SizedBox(height: 14),
                Text(p.name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: headingStyle(
                        size: 24, weight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 3),
                Text(p.email,
                    style: TextStyle(
                        fontSize: 14, color: Colors.white.withAlpha(210))),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (p.university.isNotEmpty)
                      _chip(Icons.account_balance_rounded, p.university),
                    if (p.degree.isNotEmpty) _chip(Icons.school_rounded, p.degree),
                    if (p.semester.isNotEmpty)
                      _chip(Icons.calendar_month_rounded, p.semester),
                  ],
                ),
                const SizedBox(height: 18),
                _glassStats(p),
                const SizedBox(height: 16),
                Pressable(
                  onTap: onEdit,
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(23),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.edit_outlined,
                            color: AppColors.primary, size: 19),
                        SizedBox(width: 8),
                        Text('Edit Profile',
                            style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Avatar ke gird level ring (progress) + neeche "LV n" badge + camera button.
  Widget _avatar(UserProfile p, LevelInfo lv) {
    const ring = 132.0;
    return SizedBox(
      width: ring,
      height: ring + 12,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: lv.progress),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => CustomPaint(
              size: const Size(ring, ring),
              painter: _RingPainter(v),
            ),
          ),
          Positioned(
            top: 11,
            child: ProfileAvatar(
                name: p.name,
                avatarKey: p.avatarKey,
                size: 110,
                borderColor: Colors.white),
          ),
          Positioned(
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withAlpha(40),
                      blurRadius: 8,
                      offset: const Offset(0, 3)),
                ],
              ),
              child: Text('LEVEL ${lv.level}',
                  style: const TextStyle(
                      fontSize: 11.5,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary)),
            ),
          ),
          Positioned(
            right: 2,
            top: 84,
            child: Pressable(
              scale: 0.9,
              onTap: onAvatar,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withAlpha(40),
                        blurRadius: 8,
                        offset: const Offset(0, 3)),
                  ],
                ),
                child: const Icon(Icons.camera_alt_rounded,
                    color: AppColors.primary, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(36),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(60)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _glassStats(UserProfile p) {
    Widget cell(IconData icon, int value, String label, VoidCallback onTap) {
      return Expanded(
        child: Pressable(
          onTap: onTap,
          scale: 0.94,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              children: [
                Icon(icon, color: Colors.white, size: 22),
                const SizedBox(height: 4),
                AnimatedCountText(
                  value: value,
                  style: headingStyle(
                      size: 20, weight: FontWeight.w800, color: Colors.white),
                ),
                Text(label,
                    style: TextStyle(
                        fontSize: 12, color: Colors.white.withAlpha(210))),
              ],
            ),
          ),
        ),
      );
    }

    Widget divider() =>
        Container(width: 1, height: 44, color: Colors.white.withAlpha(50));

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(55)),
      ),
      child: Row(
        children: [
          cell(Icons.stars_rounded, p.points, 'Points', onPoints),
          divider(),
          cell(Icons.local_fire_department_rounded, p.streak, 'Day streak',
              onStreak),
          divider(),
          cell(Icons.workspace_premium_rounded, p.certificates, 'Certificates',
              onCertificates),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = Colors.white.withAlpha(55);
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    if (progress <= 0) return;
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = Colors.white;
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * progress, false, fg);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}

// ================================================================== week strip

class WeekStreakCard extends StatelessWidget {
  /// null = abhi load ho raha hai (ya load nahi hua).
  final List<DayActivity>? days;
  final int streak;

  const WeekStreakCard({super.key, required this.days, required this.streak});

  static const _names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final list = days ?? const <DayActivity>[];
    final today = DateTime.now();
    final activeCount = list.where((d) => d.active).length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Pulse(
                  child: Icon(Icons.local_fire_department_rounded,
                      color: _fire, size: 26)),
              const SizedBox(width: 8),
              Expanded(
                  child: Text('This week', style: headingStyle(size: 18))),
              Text(
                  streak > 0
                      ? '$streak day streak'
                      : 'Start a streak today',
                  style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: _fire)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                _day(i < list.length ? list[i] : null, today),
            ],
          ),
          const SizedBox(height: 12),
          Text(
              days == null
                  ? 'Loading your week...'
                  : '$activeCount of 7 days active. Reading a lesson, a quiz or a puzzle keeps the flame alive.',
              style: TextStyle(
                  fontSize: 13, height: 1.4, color: AppColors.textGrey)),
        ],
      ),
    );
  }

  Widget _day(DayActivity? d, DateTime today) {
    final isToday = d != null &&
        d.day.year == today.year &&
        d.day.month == today.month &&
        d.day.day == today.day;
    final active = d?.active ?? false;
    final label = d == null ? '·' : _names[(d.day.weekday - 1) % 7];
    return Column(
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                color: isToday ? AppColors.primary : AppColors.textGrey)),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.6, end: 1),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: active
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFFFB347), _fire])
                  : null,
              color: active ? null : AppColors.softBlue2,
              border: isToday
                  ? Border.all(color: AppColors.primary, width: 2)
                  : null,
              boxShadow: active
                  ? [
                      BoxShadow(
                          color: _fire.withAlpha(70),
                          blurRadius: 8,
                          offset: const Offset(0, 3))
                    ]
                  : null,
            ),
            child: Icon(
                active
                    ? Icons.local_fire_department_rounded
                    : Icons.circle_outlined,
                size: active ? 22 : 14,
                color: active ? Colors.white : AppColors.softBlue),
          ),
        ),
      ],
    );
  }
}

// ================================================================== level journey

class LevelJourneyCard extends StatelessWidget {
  final LevelInfo level;
  const LevelJourneyCard({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final titles = LevelInfo.titles;
    final cur = level.level.clamp(1, titles.length).toInt();
    final maxed = level.level > titles.length;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBubble(Icons.trending_up_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Level ${level.level} · ${level.title}',
                    style: headingStyle(size: 17)),
              ),
              Text('${level.pointsIntoLevel}/$kPointsPerLevel',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textGrey)),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              for (var i = 0; i < titles.length; i++) ...[
                if (i > 0)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.only(bottom: 22),
                      decoration: BoxDecoration(
                        color: i < cur || maxed
                            ? AppColors.primary
                            : AppColors.softBlue,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                _node(i + 1, titles[i], cur, maxed),
              ],
            ],
          ),
          const SizedBox(height: 4),
          AnimatedProgressBar(value: level.progress, minHeight: 9),
          const SizedBox(height: 10),
          Text(
              maxed
                  ? 'Top level reached. You are an expert!'
                  : '${level.pointsToNext} points to Level ${level.level + 1}. Higher levels unlock harder AI quizzes.',
              style: TextStyle(
                  fontSize: 13.5, height: 1.4, color: AppColors.textGrey)),
        ],
      ),
    );
  }

  Widget _node(int n, String title, int cur, bool maxed) {
    final done = maxed || n < cur;
    final current = !maxed && n == cur;
    final node = Container(
      width: current ? 40 : 34,
      height: current ? 40 : 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: done || current ? AppColors.brandGradient : null,
        color: done || current ? null : AppColors.softBlue2,
        border: Border.all(
            color: done || current ? Colors.transparent : AppColors.softBlue,
            width: 1.4),
        boxShadow: current
            ? [
                BoxShadow(
                    color: AppColors.primary.withAlpha(90),
                    blurRadius: 12,
                    offset: const Offset(0, 4))
              ]
            : null,
      ),
      child: done
          ? const Icon(Icons.check_rounded, color: Colors.white, size: 19)
          : Text('$n',
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: current ? Colors.white : AppColors.textGrey)),
    );
    return SizedBox(
      width: 52,
      child: Column(
        children: [
          current ? Pulse(min: 0.96, max: 1.06, child: node) : node,
          const SizedBox(height: 6),
          Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: current ? FontWeight.w800 : FontWeight.w500,
                  color: current ? AppColors.primary : AppColors.textGrey)),
        ],
      ),
    );
  }
}

// ================================================================== puzzle stats

class PuzzleProfileCard extends StatelessWidget {
  /// null = load ho raha hai ya load nahi hua.
  final PuzzleStats? stats;
  final VoidCallback onPlay;

  const PuzzleProfileCard({super.key, required this.stats, required this.onPlay});

  @override
  Widget build(BuildContext context) {
    final s = stats;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                    shape: BoxShape.circle, gradient: kPuzzleGradient),
                child: const Icon(Icons.extension_rounded,
                    color: Colors.white, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Text('Daily Puzzle', style: headingStyle(size: 18))),
              if (s != null && s.totalPoints > 0)
                Text('+${s.totalPoints} pts',
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: kPuzzleViolet)),
            ],
          ),
          const SizedBox(height: 16),
          if (s == null)
            Text('Loading your puzzle stats...',
                style: TextStyle(fontSize: 13.5, color: AppColors.textGrey))
          else if (s.played == 0)
            Text(
                'Solve your first puzzle to start your stats. One new key term every day!',
                style: TextStyle(
                    fontSize: 14, height: 1.4, color: AppColors.textGrey))
          else ...[
            Row(
              children: [
                _stat('${s.played}', 'Played'),
                _stat('${s.winRate}%', 'Win rate'),
                _stat('${s.currentStreak}', 'Streak'),
                _stat('${s.bestStreak}', 'Best'),
              ],
            ),
            const SizedBox(height: 16),
            Text('Guess distribution',
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textGrey)),
            const SizedBox(height: 8),
            _distribution(s),
          ],
          const SizedBox(height: 16),
          Pressable(
            onTap: () {
              HapticFeedback.selectionClick();
              onPlay();
            },
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                gradient: kPuzzleGradient,
                borderRadius: BorderRadius.circular(23),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.play_arrow_rounded, color: Colors.white, size: 22),
                  SizedBox(width: 6),
                  Text('Open today\'s puzzle',
                      style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: headingStyle(size: 22)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(fontSize: 12, color: AppColors.textGrey)),
        ],
      ),
    );
  }

  Widget _distribution(PuzzleStats s) {
    final counts = [for (var i = 1; i <= 6; i++) s.distribution['$i'] ?? 0];
    final peak = counts.fold<int>(1, (a, b) => math.max(a, b));
    return Column(
      children: [
        for (var i = 0; i < 6; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 14,
                  child: Text('${i + 1}',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textGrey)),
                ),
                Expanded(
                  child: LayoutBuilder(builder: (context, c) {
                    final w = counts[i] == 0
                        ? 22.0
                        : math.max(22.0, c.maxWidth * counts[i] / peak);
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: w),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => Container(
                          width: v,
                          height: 20,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 7),
                          decoration: BoxDecoration(
                            color: counts[i] == 0
                                ? AppColors.softBlue
                                : kPuzzleViolet,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('${counts[i]}',
                              style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: counts[i] == 0
                                      ? AppColors.textGrey
                                      : Colors.white)),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ================================================================== achievements

class _Badge {
  final IconData icon;
  final String title;
  final String desc;
  final int value;
  final int target;
  final Color color;
  const _Badge(this.icon, this.title, this.desc, this.value, this.target,
      this.color);

  bool get earned => value >= target;
  double get progress => (value / target).clamp(0.0, 1.0).toDouble();
}

class AchievementsGrid extends StatelessWidget {
  final UserProfile profile;
  final PuzzleStats? puzzle;

  const AchievementsGrid({super.key, required this.profile, this.puzzle});

  List<_Badge> _badges() {
    final p = profile;
    final won = puzzle?.won ?? 0;
    final best = puzzle?.bestStreak ?? 0;
    return [
      _Badge(Icons.flag_rounded, 'First Steps', 'Earn your first points.',
          p.points, 1, const Color(0xFF2B7BFF)),
      _Badge(Icons.local_fire_department_rounded, 'Week Warrior',
          'Reach a 7 day streak.', p.streak, 7, _fire),
      _Badge(Icons.stars_rounded, 'Rising Star', 'Collect 1000 points.',
          p.points, 1000, const Color(0xFFF5A623)),
      _Badge(Icons.workspace_premium_rounded, 'Certified',
          'Earn your first certificate.', p.certificates, 1,
          const Color(0xFF1FA971)),
      _Badge(Icons.menu_book_rounded, 'Scholar', 'Complete 3 courses.',
          p.coursesCompleted, 3, const Color(0xFF8B5CF6)),
      _Badge(Icons.emoji_events_rounded, 'Expert', 'Reach Level 5.',
          p.levelInfo.level, 5, const Color(0xFFE5484D)),
      _Badge(Icons.extension_rounded, 'Puzzle Solver',
          'Solve your first daily puzzle.', won, 1, kPuzzleViolet),
      _Badge(Icons.psychology_rounded, 'Puzzle Master',
          'Solve 10 daily puzzles.', won, 10, const Color(0xFF0EA5E9)),
      _Badge(Icons.bolt_rounded, 'Hot Streak',
          'Solve the puzzle 3 days in a row.', best, 3,
          const Color(0xFFEC4899)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final list = _badges();
    final earned = list.where((b) => b.earned).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Row(
            children: [
              Expanded(
                  child: Text('Achievements', style: headingStyle(size: 18))),
              Text('$earned/${list.length} unlocked',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textGrey)),
            ],
          ),
        ),
        LayoutBuilder(builder: (context, c) {
          const gap = 10.0;
          final w = (c.maxWidth - gap * 2) / 3;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final b in list)
                SizedBox(width: w, child: _tile(context, b)),
            ],
          );
        }),
      ],
    );
  }

  Widget _tile(BuildContext context, _Badge b) {
    final c = b.earned ? b.color : AppColors.textGrey;
    return Pressable(
      scale: 0.94,
      onTap: () {
        HapticFeedback.selectionClick();
        profileSnack(
            context,
            b.earned
                ? '${b.title} unlocked: ${b.desc}'
                : '${b.desc} (${math.min(b.value, b.target)}/${b.target})');
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
        decoration: cardDeco().copyWith(
          border: Border.all(
              color: b.earned ? b.color.withAlpha(130) : AppColors.softBlue,
              width: 1.2),
        ),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.withAlpha(b.earned ? 30 : 22),
              ),
              child: Icon(b.earned ? b.icon : Icons.lock_outline_rounded,
                  color: c, size: 24),
            ),
            const SizedBox(height: 9),
            Text(b.title,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: b.earned ? AppColors.navy : AppColors.textGrey)),
            const SizedBox(height: 8),
            if (b.earned)
              Icon(Icons.verified_rounded, size: 16, color: b.color)
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: b.progress,
                  minHeight: 5,
                  backgroundColor: AppColors.softBlue,
                  valueColor: AlwaysStoppedAnimation<Color>(b.color),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
