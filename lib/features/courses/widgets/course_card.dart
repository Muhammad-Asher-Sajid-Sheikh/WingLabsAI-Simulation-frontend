import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../home/widgets/home_common.dart';
import '../../home/widgets/home_interactive.dart';
import '../../home/widgets/progress_ring.dart';
import '../models/course_models.dart';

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

/// Course library ki list wali row.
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
    return Pressable(
      onTap: onTap,
      scale: 0.985,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
        decoration: cardDeco(),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: AppColors.softBlue2,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(iconForKey(c.iconKey),
                  size: 32, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      LevelPill(c.level),
                      if (c.completed) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded,
                            size: 16, color: AppColors.primary),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(c.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: headingStyle(size: 15.5, height: 1.25)),
                  const SizedBox(height: 3),
                  Text(c.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: AppColors.textGrey)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 2,
                    children: [
                      MetaItem(Icons.schedule_rounded, c.durationLabel),
                      MetaItem(
                          Icons.play_circle_outline_rounded,
                          '${c.lessonCount} lessons'),
                      if (c.rating > 0)
                        MetaItem(Icons.star_rounded, '${c.rating}'),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onBookmark,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      c.isBookmarked
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      size: 24,
                      color: c.isBookmarked
                          ? AppColors.primary
                          : AppColors.textGrey,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                if (c.started)
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      ProgressRing(value: c.progress, size: 42),
                      Text('${(c.progress * 100).round()}',
                          style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy)),
                    ],
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Icon(Icons.chevron_right_rounded,
                        color: AppColors.textGrey, size: 26),
                  ),
              ],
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
