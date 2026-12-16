import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../models/home_models.dart';
import 'home_common.dart';
import 'home_effects.dart';
import 'home_interactive.dart';

/// "Continue learning" wala bada card.
class ContinueCard extends StatelessWidget {
  final ContinueCourse course;
  final VoidCallback onContinue;
  const ContinueCard(
      {super.key, required this.course, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    final pct = (course.progress * 100).round();
    return Pressable(
      onTap: onContinue,
      scale: 0.985,
      child: Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDeco(),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.softBlue2,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Floating(
                  dy: 3,
                  child: Icon(iconForKey(course.iconKey),
                      size: 36, color: AppColors.primary),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.softBlue,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('IN PROGRESS',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary)),
                    ),
                    const SizedBox(height: 6),
                    Text(course.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: headingStyle(size: 16.5, height: 1.25)),
                    const SizedBox(height: 2),
                    Text(course.chapter,
                        style: TextStyle(
                            fontSize: 13, color: AppColors.textGrey)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PlaneProgressBar(value: course.progress, barHeight: 7),
              ),
              const SizedBox(width: 10),
              Text('$pct%',
                  style: TextStyle(
                      fontWeight: FontWeight.w700, color: AppColors.navy)),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton(
              onPressed: onContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Continue learning',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  SizedBox(width: 6),
                  Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }
}

/// "Your learning plan" ki ek row.
class PlanTile extends StatelessWidget {
  final PlanItem item;
  final VoidCallback onTap;
  const PlanTile({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: cardDeco(),
        child: Row(
          children: [
            Icon(iconForPlanType(item.type),
                color: AppColors.primary, size: 30),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy)),
                  Text(item.subtitle,
                      style: TextStyle(
                          fontSize: 13.5, color: AppColors.textGrey)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: AppColors.navy, size: 26),
          ],
        ),
      ),
    );
  }
}

/// "Recommended for you" ka chhota card (horizontal list mein).
class RecommendedCard extends StatelessWidget {
  final RecommendedCourse data;
  final VoidCallback onTap;
  const RecommendedCard({super.key, required this.data, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = data.progress;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: cardDeco(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.softBlue2,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(iconForKey(data.iconKey),
                      color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(data.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14.5,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy)),
                ),
              ],
            ),
            Row(
              children: [
                Flexible(
                  child: Text(data.level,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.textGrey)),
                ),
                if (data.rating > 0) ...[
                  const SizedBox(width: 4),
                  const Icon(Icons.star_rounded,
                      size: 15, color: AppColors.primary),
                  Text('${data.rating}',
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.textGrey)),
                ],
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: AnimatedProgressBar(
                      value: p ?? 0.0, minHeight: 6, radius: 5),
                ),
                const SizedBox(width: 8),
                Text(p != null ? '${(p * 100).round()}%' : 'Start',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: p != null ? AppColors.navy : AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


/// "Recommended for you" ka swipe carousel: beech wala card bada, baaki thode
/// chhote. Data [items] se aata hai, tap par [onTap].
class RecommendedCarousel extends StatefulWidget {
  final List<RecommendedCourse> items;
  final ValueChanged<RecommendedCourse> onTap;
  const RecommendedCarousel(
      {super.key, required this.items, required this.onTap});

  @override
  State<RecommendedCarousel> createState() => _RecommendedCarouselState();
}

class _RecommendedCarouselState extends State<RecommendedCarousel> {
  static const double _fraction = 0.68;
  final _controller = PageController(viewportFraction: _fraction);
  final ValueNotifier<double> _page = ValueNotifier<double>(0);

  @override
  void dispose() {
    _controller.dispose();
    _page.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.viewportDimension > 0) {
      _page.value = n.metrics.pixels / (n.metrics.viewportDimension * _fraction);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 134,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: PageView.builder(
          controller: _controller,
          padEnds: false,
          clipBehavior: Clip.none,
          itemCount: widget.items.length,
          itemBuilder: (context, i) {
            final item = widget.items[i];
            return ValueListenableBuilder<double>(
              valueListenable: _page,
              builder: (_, page, child) {
                final d = (page - i).abs().clamp(0.0, 1.0).toDouble();
                return Transform.scale(
                  scale: 1 - 0.07 * d,
                  alignment: Alignment.centerLeft,
                  child: child,
                );
              },
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: RecommendedCard(data: item, onTap: () => widget.onTap(item)),
              ),
            );
          },
        ),
      ),
    );
  }
}
