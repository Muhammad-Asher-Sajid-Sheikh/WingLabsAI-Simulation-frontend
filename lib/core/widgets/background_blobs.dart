import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Splash / Login / Signup ka common decorative background.
/// Sirf shapes hain (images nahi) isliye app halki rehti hai.
class BackgroundBlobs extends StatelessWidget {
  final Widget child;

  /// true = upar-left gradient circle hat jata hai (Login/Signup mein logo
  /// saaf dikhe) aur neeche ka circle chhota ho jata hai.
  final bool lightTop;

  const BackgroundBlobs({
    super.key,
    required this.child,
    this.lightTop = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: AppColors.background,
      child: Stack(
        children: [
          // top-left bada circle
          Positioned(
            top: -size.width * 0.45,
            left: -size.width * 0.35,
            child: _circle(size.width * 1.0, AppColors.softBlue2),
          ),
          if (!lightTop)
            Positioned(
              top: -size.width * 0.55,
              left: -size.width * 0.5,
              child: _gradCircle(size.width * 0.85),
            ),
          // right ring
          Positioned(
            top: size.height * 0.22,
            right: -size.width * 0.2,
            child: Container(
              width: size.width * 0.4,
              height: size.width * 0.4,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.softBlue, width: 14),
              ),
            ),
          ),
          // dots grid
          Positioned(
            top: size.height * 0.11,
            right: 24,
            child: const _DotsGrid(),
          ),
          // bottom-right
          Positioned(
            bottom: -size.width * (lightTop ? 0.68 : 0.45),
            right: -size.width * (lightTop ? 0.3 : 0.35),
            child: _gradCircle(size.width * 0.9),
          ),
          Positioned(
            bottom: -size.width * 0.2,
            left: -size.width * 0.5,
            child: _circle(size.width * 1.1, AppColors.softBlue2),
          ),
          child,
        ],
      ),
    );
  }

  Widget _circle(double d, Color c) => Container(
        width: d,
        height: d,
        decoration: BoxDecoration(shape: BoxShape.circle, color: c),
      );

  Widget _gradCircle(double d) => Container(
        width: d,
        height: d,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.brandGradient,
        ),
      );
}

class _DotsGrid extends StatelessWidget {
  const _DotsGrid();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        4,
        (_) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: List.generate(
              5,
              (_) => Container(
                width: 5,
                height: 5,
                margin: const EdgeInsets.only(left: 10),
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
