import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_strings.dart';

/// Logo icon. Baad mein apna asli logo chahiye to sirf is widget ke andar
/// Image.asset('assets/logo.png') laga dena - poori app mein change ho jayega.
class WingLogoIcon extends StatelessWidget {
  final double size;
  const WingLogoIcon({super.key, this.size = 90});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (rect) => AppColors.brandGradient.createShader(rect),
      child: Icon(Icons.school_rounded, size: size, color: Colors.white),
    );
  }
}

/// "Wing" (dark) + "Labs" (blue)
class WingLogoText extends StatelessWidget {
  final double fontSize;
  const WingLogoText({super.key, this.fontSize = 44});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: -1,
        ),
        children: [
          TextSpan(
              text: AppStrings.nameFirst,
              style: TextStyle(color: AppColors.navy)),
          TextSpan(
              text: AppStrings.nameSecond,
              style: TextStyle(color: AppColors.primaryLight)),
        ],
      ),
    );
  }
}
