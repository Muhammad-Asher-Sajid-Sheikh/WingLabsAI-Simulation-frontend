import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../models/home_models.dart';
import 'home_common.dart';
import 'home_effects.dart';
import 'home_interactive.dart';
import 'progress_ring.dart';

/// Har level ke liye kitne points chahiye. Badalna ho to sirf yeh number badlo.
const int kPointsPerLevel = 500;

/// "How to earn points" ki list: [kaam, points].
/// (Read a page +2 / two pages +4 project ke rule se hai; baaki sample hain,
/// apne rules ke hisaab se badlo ya backend se mangwao.)
const List<List<String>> kEarnWays = [
  ['Read a page', '+2'],
  ['Read two pages', '+4'],
  ['Finish a daily quiz', '+10'],
  ['Keep your streak', '+5'],
];

enum StatKind { points, streak, progress }

/// Stat card dabane par khulne wali detail sheet.
/// Abhi sab kuch [HomeStats] se nikalta hai (koi naya endpoint nahi chahiye).
/// Level = points ~/ kPointsPerLevel + 1. Streak ke 7 din = pichle [streak] din.
/// Backend asli din-ba-din history de to _StreakBody ko usse jod dena.
Future<void> showStatSheet(
    BuildContext context, StatKind kind, HomeStats stats) {
  Widget body;
  if (kind == StatKind.points) {
    body = _PointsBody(points: stats.points);
  } else if (kind == StatKind.streak) {
    body = _StreakBody(streak: stats.streak);
  } else {
    body = _ProgressBody(progress: stats.progress);
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SheetShell(child: body),
  );
}

class _PointsBody extends StatelessWidget {
  final int points;
  const _PointsBody({required this.points});

  @override
  Widget build(BuildContext context) {
    final level = points ~/ kPointsPerLevel + 1;
    final into = points % kPointsPerLevel;
    final toNext = kPointsPerLevel - into;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const IconBubble(Icons.star_rounded),
            const SizedBox(width: 10),
            Text('Your points', style: headingStyle(size: 19)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedCountText(
                value: points,
                style: headingStyle(
                    size: 42, color: AppColors.primary, weight: FontWeight.w800)),
            const SizedBox(width: 10),
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.softBlue,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('Level $level',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedProgressBar(value: into / kPointsPerLevel, minHeight: 9),
        const SizedBox(height: 6),
        Text('$toNext points to Level ${level + 1}',
            style: TextStyle(fontSize: 13, color: AppColors.textGrey)),
        const SizedBox(height: 20),
        Text('How to earn points', style: headingStyle(size: 15)),
        const SizedBox(height: 8),
        for (int i = 0; i < kEarnWays.length; i++)
          FadeSlideIn(
            index: i,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded,
                      size: 20, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(kEarnWays[i][0],
                        style: TextStyle(
                            fontSize: 14.5, color: AppColors.navy)),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.softBlue2,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(kEarnWays[i][1],
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _StreakBody extends StatelessWidget {
  final int streak;
  const _StreakBody({required this.streak});

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String _message() {
    if (streak <= 0) return 'Study something today to start your streak!';
    if (streak >= 7) return 'A full week or more! Your flame is on fire 🔥';
    return 'Come back tomorrow to keep your $streak-day streak alive.';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Pulse(
              child: Icon(Icons.local_fire_department_rounded,
                  size: 46, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$streak day streak',
                    style: headingStyle(size: 22, weight: FontWeight.w800)),
                Text('Study every day to keep it going',
                    style: TextStyle(fontSize: 13, color: AppColors.textGrey)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (int j = 0; j < 7; j++)
              _DayDot(
                index: j,
                letter: _letters[
                    now.subtract(Duration(days: 6 - j)).weekday - 1],
                filled: (6 - j) < streak,
                today: j == 6,
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text(_message(),
            style: TextStyle(fontSize: 14, color: AppColors.textGrey)),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  final int index;
  final String letter;
  final bool filled;
  final bool today;
  const _DayDot({
    required this.index,
    required this.letter,
    required this.filled,
    required this.today,
  });

  @override
  Widget build(BuildContext context) {
    return FadeSlideIn(
      index: index,
      child: Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? AppColors.primary : AppColors.softBlue2,
              border: today
                  ? Border.all(color: AppColors.primaryLight, width: 2.5)
                  : null,
            ),
            child: Icon(
              filled
                  ? Icons.local_fire_department_rounded
                  : Icons.circle_outlined,
              size: filled ? 22 : 14,
              color: filled ? Colors.white : AppColors.softBlue,
            ),
          ),
          const SizedBox(height: 6),
          Text(letter,
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: today ? FontWeight.w800 : FontWeight.w500,
                  color: today ? AppColors.primary : AppColors.textGrey)),
        ],
      ),
    );
  }
}

class _ProgressBody extends StatelessWidget {
  final double progress;
  const _ProgressBody({required this.progress});

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();
    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text('Overall progress', style: headingStyle(size: 19)),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: 140,
          height: 140,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ProgressRing(value: progress, size: 140),
              AnimatedCountText(
                  value: pct,
                  suffix: '%',
                  style: headingStyle(size: 30, weight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          pct >= 100
              ? 'Everything done. Time for a certificate! 🎓'
              : 'You have completed $pct% of your learning plan. Keep going!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppColors.textGrey),
        ),
      ],
    );
  }
}
