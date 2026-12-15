import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

class PageDots extends StatelessWidget {
  final int count;
  final int current;
  const PageDots({super.key, required this.count, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 26 : 10,
          height: 10,
          decoration: BoxDecoration(
            color: active ? AppColors.primary : AppColors.softBlue,
            borderRadius: BorderRadius.circular(10),
          ),
        );
      }),
    );
  }
}
