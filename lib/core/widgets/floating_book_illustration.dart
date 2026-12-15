import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Login / Signup ki 3D-look illustration: 3 books + graduation cap.
/// Code se bani hai (koi asset nahi). Halka upar-neeche float karti hai,
/// neeche ka shadow bhi saath saath chhota/bara hota hai.
class FloatingBookIllustration extends StatefulWidget {
  final double size;
  const FloatingBookIllustration({super.key, this.size = 132});

  @override
  State<FloatingBookIllustration> createState() =>
      _FloatingBookIllustrationState();
}

class _FloatingBookIllustrationState extends State<FloatingBookIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 3))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s,
      height: s,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = Curves.easeInOut.transform(_c.value); // 0..1
          final lift = (t - 0.5) * 2; // -1..1
          return Stack(
            alignment: Alignment.center,
            children: [
              // soft glow circle
              Container(
                width: s * 0.92,
                height: s * 0.92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [AppColors.surface, AppColors.softBlue2],
                    stops: [0.1, 1],
                  ),
                ),
              ),
              // ground shadow (upar jaye to chhota + halka)
              Positioned(
                bottom: s * 0.06,
                child: Container(
                  width: s * (0.52 - 0.07 * (-lift)),
                  height: s * 0.07,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(s),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary
                            .withAlpha((50 - 20 * (-lift)).round()),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
              // floating books + cap
              Transform.translate(
                offset: Offset(0, -lift * s * 0.045 - s * 0.02),
                child: Transform.rotate(
                  angle: lift * 0.025,
                  child: SizedBox(
                    width: s * 0.86,
                    height: s * 0.86,
                    child: CustomPaint(painter: _BooksPainter()),
                  ),
                ),
              ),
              // twinkling sparkles
              _spark(s, 0.12, 0.22, 5, (t * 1.0)),
              _spark(s, 0.84, 0.30, 4, 1 - t),
              _spark(s, 0.80, 0.72, 3, t),
            ],
          );
        },
      ),
    );
  }

  Widget _spark(double s, double x, double y, double r, double o) {
    return Positioned(
      left: s * x,
      top: s * y,
      child: Opacity(
        opacity: 0.35 + 0.65 * o.clamp(0.0, 1.0),
        child: Container(
          width: r * 2,
          height: r * 2,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primaryLight,
          ),
        ),
      ),
    );
  }
}

class _BooksPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // design 140x140 grid par hai, yahan scale kar rahe hain
    final k = size.width / 140;
    canvas.scale(k, k);

    _book(canvas, const Rect.fromLTRB(20, 106, 120, 124),
        const [Color(0xFF1B6CF0), Color(0xFF0A45B0)]);
    _book(canvas, const Rect.fromLTRB(28, 88, 114, 106),
        const [Color(0xFF5B9BFF), Color(0xFF2B7BFF)]);
    _book(canvas, const Rect.fromLTRB(24, 70, 108, 88),
        const [Color(0xFF1A2F63), Color(0xFF0B1B3F)]);

    _cap(canvas);
  }

  void _book(Canvas canvas, Rect r, List<Color> cols) {
    final cover = RRect.fromRectAndRadius(r, const Radius.circular(5));
    // shadow
    canvas.drawRRect(
      cover.shift(const Offset(0, 3)),
      Paint()
        ..color = const Color(0x22000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // cover
    canvas.drawRRect(
      cover,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: cols,
        ).createShader(r),
    );
    // pages (right side)
    final pages = RRect.fromRectAndRadius(
      Rect.fromLTRB(r.left + 14, r.top + 3.5, r.right - 2.5, r.bottom - 3.5),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      pages,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFFFFF), Color(0xFFDDE8FA)],
        ).createShader(pages.outerRect),
    );
    final line = Paint()
      ..color = const Color(0x33355C9E)
      ..strokeWidth = 0.8;
    final midY = (pages.top + pages.bottom) / 2;
    canvas.drawLine(Offset(pages.left + 4, midY - 2.2),
        Offset(pages.right - 3, midY - 2.2), line);
    canvas.drawLine(Offset(pages.left + 4, midY + 2.2),
        Offset(pages.right - 3, midY + 2.2), line);
    // spine highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(r.left + 3, r.top + 2.5, r.left + 6, r.bottom - 2.5),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0x40FFFFFF),
    );
  }

  void _cap(Canvas canvas) {
    const navyTop = Color(0xFF16306B);
    const navyDark = Color(0xFF0B1B3F);

    // skull cap (neeche wala hissa)
    final base = Path()
      ..moveTo(44, 44)
      ..lineTo(44, 58)
      ..quadraticBezierTo(70, 74, 96, 58)
      ..lineTo(96, 44)
      ..close();
    canvas.drawPath(
      base,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A2F63), navyDark],
        ).createShader(const Rect.fromLTRB(44, 44, 96, 70)),
    );

    // board thickness
    final diamond = Path()
      ..moveTo(70, 18)
      ..lineTo(124, 38)
      ..lineTo(70, 58)
      ..lineTo(16, 38)
      ..close();
    canvas.drawPath(diamond.shift(const Offset(0, 4)),
        Paint()..color = navyDark);

    // board top
    canvas.drawPath(
      diamond,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A4C9E), navyTop],
        ).createShader(const Rect.fromLTRB(16, 18, 124, 58)),
    );
    // top highlight edge
    canvas.drawPath(
      Path()
        ..moveTo(16, 38)
        ..lineTo(70, 18)
        ..lineTo(124, 38),
      Paint()
        ..color = const Color(0x55FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // button + tassel
    final gold = Paint()..color = const Color(0xFFFFB800);
    canvas.drawCircle(const Offset(70, 38), 3.2, gold);
    canvas.drawPath(
      Path()
        ..moveTo(70, 38)
        ..lineTo(108, 43)
        ..lineTo(108, 62),
      Paint()
        ..color = const Color(0xFFFFB800)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTRB(105, 60, 111, 70), const Radius.circular(2)),
      gold,
    );
    // little sheen
    canvas.drawCircle(const Offset(52, 31), math.max(0.1, 1.5),
        Paint()..color = const Color(0x66FFFFFF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
