import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';

/// Google login abhi band hai. Chalana ho to build mein --dart-define=SHOW_GOOGLE=true do.
const bool kShowGoogleLogin = bool.fromEnvironment('SHOW_GOOGLE');

/// "Continue with Google" button (sirf Google, Apple nahi).
class GoogleButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool loading;
  final String text;

  const GoogleButton({
    super.key,
    required this.onPressed,
    this.loading = false,
    this.text = 'Continue with Google',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(29),
        border: Border.all(color: AppColors.softBlue, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withAlpha(18),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(29),
          onTap: loading ? null : onPressed,
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: AppColors.primary,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const GoogleLogo(size: 24),
                      const SizedBox(width: 12),
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Google "G" code se bana hua (asset ki zaroorat nahi).
class GoogleLogo extends StatelessWidget {
  final double size;
  const GoogleLogo({super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _GoogleGPainter());
  }
}

class _GoogleGPainter extends CustomPainter {
  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  double _rad(double deg) => deg * 3.1415926535897932 / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.22;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, s - stroke, s - stroke);

    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    // Angles: 0 = right, clockwise. Upar-right mein gap rehta hai.
    canvas.drawArc(rect, _rad(0), _rad(45), false, p(_blue));
    canvas.drawArc(rect, _rad(45), _rad(90), false, p(_green));
    canvas.drawArc(rect, _rad(135), _rad(65), false, p(_yellow));
    canvas.drawArc(rect, _rad(200), _rad(115), false, p(_red));

    // Beech ki blue patti.
    canvas.drawRect(
      Rect.fromLTRB(s * 0.5, s * 0.5 - stroke / 2, s - 0.5, s * 0.5 + stroke / 2),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
