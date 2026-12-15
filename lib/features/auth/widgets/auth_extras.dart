import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../utils/validators.dart';

/// Error / success message (SnackBar).
void showAuthMessage(BuildContext context, String message,
    {bool error = true}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        backgroundColor: error ? const Color(0xFFE5484D) : AppColors.snack,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline_rounded : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

/// Remember me / Terms wala rounded checkbox.
class AuthCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const AuthCheckbox({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: value ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: value ? AppColors.primary : AppColors.softBlue,
            width: 1.6,
          ),
        ),
        child: value
            ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
            : null,
      ),
    );
  }
}

/// "or continue with" wali line.
class OrDivider extends StatelessWidget {
  final String text;
  const OrDivider({super.key, this.text = 'or continue with'});

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(height: 1.2, color: AppColors.softBlue),
    );
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            text,
            style: TextStyle(color: AppColors.textGrey, fontSize: 14.5),
          ),
        ),
        line,
      ],
    );
  }
}

/// Password strength bar (signup mein).
class PasswordStrengthBar extends StatelessWidget {
  final TextEditingController controller;
  const PasswordStrengthBar({super.key, required this.controller});

  static const _labels = ['', 'Weak', 'Fair', 'Good', 'Strong'];
  static const _colors = [
    Colors.transparent,
    Color(0xFFE5484D),
    Color(0xFFF5A524),
    Color(0xFF2B7BFF),
    Color(0xFF1FA971),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final score = Validators.passwordStrength(value.text);
        if (score == 0) return const SizedBox(height: 0);
        return Padding(
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
          child: Row(
            children: [
              ...List.generate(4, (i) {
                final on = i < score;
                return Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 5,
                    margin: EdgeInsets.only(right: i == 3 ? 0 : 6),
                    decoration: BoxDecoration(
                      color: on ? _colors[score] : AppColors.softBlue,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                );
              }),
              const SizedBox(width: 12),
              SizedBox(
                width: 52,
                child: Text(
                  _labels[score],
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _colors[score],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
