import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/floating_book_illustration.dart';
import '../../../core/widgets/wing_logo.dart';

/// Login / Signup ke upar ka hissa: logo, bara title, subtitle, illustration.
class AuthHeader extends StatelessWidget {
  final String titleDark;
  final String titleBlue;
  final String subtitle;

  const AuthHeader({
    super.key,
    required this.titleDark,
    required this.titleBlue,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            WingLogoIcon(size: 40),
            SizedBox(width: 10),
            WingLogoText(fontSize: 30),
          ],
        ),
        const SizedBox(height: 28),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleDark,
                    style: TextStyle(
                      fontSize: 36,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                      letterSpacing: -1,
                    ),
                  ),
                  Text(
                    titleBlue,
                    style: const TextStyle(
                      fontSize: 36,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 15.5,
                      height: 1.5,
                      color: AppColors.textGrey,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const _AccentBar(),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const FloatingBookIllustration(size: 120),
          ],
        ),
      ],
    );
  }
}

class _AccentBar extends StatelessWidget {
  const _AccentBar();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 5,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        const SizedBox(width: 4),
        Container(
          width: 28,
          height: 5,
          decoration: BoxDecoration(
            color: AppColors.softBlue,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
      ],
    );
  }
}
