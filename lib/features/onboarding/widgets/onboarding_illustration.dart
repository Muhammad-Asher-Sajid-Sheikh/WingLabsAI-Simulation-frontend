import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

/// Code se bani illustration (koi image nahi => app halki).
/// Asli image chahiye to is widget ko Image.asset(...) se replace kar dena.
class OnboardingIllustration extends StatefulWidget {
  final IconData centerIcon;
  final List<IconData> floatingIcons;

  const OnboardingIllustration({
    super.key,
    required this.centerIcon,
    required this.floatingIcons,
  });

  @override
  State<OnboardingIllustration> createState() => _OnboardingIllustrationState();
}

class _OnboardingIllustrationState extends State<OnboardingIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float;

  static const _aligns = [
    Alignment(-0.85, -0.55),
    Alignment(0.88, -0.35),
    Alignment(0.62, 0.78),
  ];
  static const _phases = [0.0, 2.1, 4.2];

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final s = math.min(c.maxWidth, c.maxHeight);
      final centerSize = s * 0.56;
      final chip = s * 0.24;

      return Center(
        child: SizedBox(
          width: c.maxWidth,
          height: c.maxHeight,
          child: AnimatedBuilder(
            animation: _float,
            builder: (_, __) {
              double dy(int i) =>
                  math.sin(_float.value * 2 * math.pi + _phases[i]) * 6;
              return Stack(
                alignment: Alignment.center,
                children: [
                  // soft background blob
                  Container(
                    width: s * 0.92,
                    height: s * 0.92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [AppColors.softBlue, AppColors.softBlue2],
                      ),
                    ),
                  ),
                  // ground shadow
                  Align(
                    alignment: const Alignment(0, 0.72),
                    child: Container(
                      width: centerSize * 1.1,
                      height: 14,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: AppColors.primary.withAlpha(25),
                      ),
                    ),
                  ),
                  // main card
                  Transform.translate(
                    offset: Offset(0, dy(1) * 0.5),
                    child: Container(
                      width: centerSize,
                      height: centerSize,
                      decoration: BoxDecoration(
                        gradient: AppColors.brandGradient,
                        borderRadius: BorderRadius.circular(centerSize * 0.28),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withAlpha(80),
                            blurRadius: 30,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: Icon(widget.centerIcon,
                          size: centerSize * 0.52, color: Colors.white),
                    ),
                  ),
                  // floating cards
                  for (int i = 0; i < widget.floatingIcons.length && i < 3; i++)
                    Align(
                      alignment: _aligns[i],
                      child: Transform.translate(
                        offset: Offset(0, dy(i)),
                        child: Container(
                          width: chip,
                          height: chip,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(chip * 0.3),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withAlpha(35),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Icon(widget.floatingIcons[i],
                              size: chip * 0.52, color: AppColors.primary),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      );
    });
  }
}
