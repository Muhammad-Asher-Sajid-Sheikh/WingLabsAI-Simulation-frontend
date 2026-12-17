import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../home/widgets/home_common.dart';
import '../../home/widgets/home_interactive.dart';
import '../models/course_models.dart';
import '../../quiz/quiz_screen.dart';
import '../study_lab_screen.dart';

/// Chhota level badge: Beginner / Intermediate / Advanced.
class LevelPill extends StatelessWidget {
  final String level;
  const LevelPill(this.level, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.softBlue2,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(level,
          style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.primary)),
    );
  }
}

/// Icon + chhota text (duration, lessons, rating).
class MetaItem extends StatelessWidget {
  final IconData icon;
  final String text;
  const MetaItem(this.icon, this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textGrey),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(fontSize: 12, color: AppColors.textGrey)),
      ],
    );
  }
}

/// Har course ka apna rang (icon ke hisaab se).
const List<List<Color>> _covers = [
  [Color(0xFF0F5BD8), Color(0xFF3C8CFF)],
  [Color(0xFF5B34C9), Color(0xFF8A5CF6)],
  [Color(0xFF0B7A6B), Color(0xFF16A891)],
  [Color(0xFFB4462B), Color(0xFFE5763F)],
  [Color(0xFF172554), Color(0xFF3B5BA9)],
];

/// Course library ka card: rangeen cover + seedhe action buttons.
class CourseCard extends StatelessWidget {
  final Course course;
  final VoidCallback onTap;
  final VoidCallback onBookmark;
  const CourseCard({
    super.key,
    required this.course,
    required this.onTap,
    required this.onBookmark,
  });

  @override
  Widget build(BuildContext context) {
    final c = course;
    final colors =
        _covers[c.iconKey.codeUnits.fold<int>(0, (x, y) => x + y) % _covers.length];
    void push(Widget screen) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

    Widget tool(IconData icon, String tip, Widget screen) => IconButton(
          tooltip: tip,
          onPressed: () => push(screen),
          icon: Icon(icon, color: colors[1]),
          style: IconButton.styleFrom(backgroundColor: AppColors.softBlue2),
        );

    return Pressable(
      onTap: onTap,
      scale: 0.98,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: cardDeco(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration:
                  BoxDecoration(gradient: LinearGradient(colors: colors)),
              child: Stack(
                children: [
                  Positioned(
                    right: -10,
                    bottom: -18,
                    child: Icon(iconForKey(c.iconKey),
                        size: 110, color: Colors.white.withAlpha(45)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 6, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(c.completed ? '${c.level}, completed' : c.level,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700)),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Save course',
                              onPressed: onBookmark,
                              icon: Icon(
                                  c.isBookmarked
                                      ? Icons.bookmark_rounded
                                      : Icons.bookmark_border_rounded,
                                  color: Colors.white),
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 56),
                          child: Text(c.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: headingStyle(
                                  size: 19,
                                  height: 1.25,
                                  color: Colors.white,
                                  weight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: AppColors.textGrey)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 12, runSpacing: 4, children: [
                    MetaItem(Icons.schedule_rounded, c.durationLabel),
                    MetaItem(Icons.play_circle_outline_rounded,
                        '${c.lessonCount} lessons'),
                    if (c.rating > 0)
                      MetaItem(Icons.star_rounded, '${c.rating}'),
                  ]),
                  if (c.started) ...[
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: AnimatedProgressBar(value: c.progress)),
                      const SizedBox(width: 8),
                      Text('${(c.progress * 100).round()}%',
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy)),
                    ]),
                  ],
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: onTap,
                        style: FilledButton.styleFrom(
                            backgroundColor: colors[0],
                            foregroundColor: Colors.white),
                        child: Text(c.started ? 'Continue' : 'Start course'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    tool(Icons.quiz_rounded, 'AI quiz',
                        QuizScreen(courseSlug: c.id, title: c.title)),
                    tool(Icons.science_rounded, 'Study Lab',
                        StudyLabScreen(courseSlug: c.id, courseTitle: c.title)),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "My learning" ka chhota card (horizontal list mein).
class MyLearningCard extends StatelessWidget {
  final Course course;
  final VoidCallback onContinue;
  final VoidCallback onPlan;
  const MyLearningCard({
    super.key,
    required this.course,
    required this.onContinue,
    required this.onPlan,
  });

  @override
  Widget build(BuildContext context) {
    final c = course;
    final pct = (c.progress * 100).round();
    return Container(
      width: 272,
      padding: const EdgeInsets.all(14),
      decoration: cardDeco(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.softBlue2,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(iconForKey(c.iconKey),
                    size: 24, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(c.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: headingStyle(size: 14.5, height: 1.25)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(c.currentChapter ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: AppColors.textGrey)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: AnimatedProgressBar(value: c.progress)),
              const SizedBox(width: 8),
              Text('$pct%',
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navy)),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    onPressed: onContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(19)),
                    ),
                    child: const Text('Continue',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Pressable(
                onTap: onPlan,
                scale: 0.92,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.softBlue2,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.event_available_rounded,
                      size: 20, color: AppColors.primary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
