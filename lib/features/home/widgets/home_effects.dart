import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';

/// Home ke "wow" effects: tairna, dhadakna, haath hilana, confetti, jahaz wala
/// progress bar. Sab reusable hain, data/backend se koi taluq nahi.

/// Child ko upar-neeche halka sa tairata hai (hamesha).
class Floating extends StatefulWidget {
  final Widget child;
  final double dy; // kitne pixel upar-neeche
  const Floating({super.key, required this.child, this.dy = 4});

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200))
    ..repeat(reverse: true);
  late final Animation<double> _a =
      CurvedAnimation(parent: _c, curve: Curves.easeInOut);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, (_a.value - 0.5) * 2 * widget.dy),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// Child ko dil ki tarah halka sa bada-chhota karta hai (hamesha).
class Pulse extends StatefulWidget {
  final Widget child;
  final double min;
  final double max;
  const Pulse({super.key, required this.child, this.min = 0.94, this.max = 1.1});

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);
  late final Animation<double> _a = Tween<double>(
    begin: widget.min,
    end: widget.max,
  ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _a, child: widget.child);
}

/// Greeting ke saath haath hilata emoji. Dabao to dobara hilta hai.
class WavingHand extends StatefulWidget {
  const WavingHand({super.key});

  @override
  State<WavingHand> createState() => _WavingHandState();
}

class _WavingHandState extends State<WavingHand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _wave() {
    HapticFeedback.selectionClick();
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _wave,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final t = _c.value;
          final angle = math.sin(t * math.pi * 6) * 0.4 * (1 - t);
          return Transform.rotate(
            angle: angle,
            alignment: Alignment.bottomRight,
            child: child,
          );
        },
        child: const Text('👋', style: TextStyle(fontSize: 28)),
      ),
    );
  }
}

/// Progress bar jis ke sire par chhota jahaz chalta hai (0.0 - 1.0).
class PlaneProgressBar extends StatelessWidget {
  final double value;
  final double barHeight;
  const PlaneProgressBar({super.key, required this.value, this.barHeight = 7});

  static const double _s = 24; // jahaz ke gole ka size

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.clamp(0.0, 1.0).toDouble()),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => LayoutBuilder(
        builder: (_, c) {
          final x = (c.maxWidth - _s) * v;
          return SizedBox(
            height: _s,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(barHeight),
                  child: LinearProgressIndicator(
                    value: v,
                    minHeight: barHeight,
                    backgroundColor: AppColors.softBlue,
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),
                Positioned(
                  left: x,
                  child: Container(
                    width: _s,
                    height: _s,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                      border: Border.all(color: AppColors.surface, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withAlpha(70),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Transform.rotate(
                      angle: math.pi / 2,
                      child: const Icon(Icons.flight_rounded,
                          size: 14, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Confetti ka dhamaka. [trigger] ki value badalte hi naya dhamaka hota hai.
/// Kisi bhi card ke Stack mein Positioned.fill ke andar lagao.
class ConfettiOverlay extends StatefulWidget {
  final int trigger;
  const ConfettiOverlay({super.key, required this.trigger});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800));
  late final List<_Particle> _ps = _makeParticles();

  List<_Particle> _makeParticles() {
    final r = math.Random(7);
    final colors = <Color>[
      AppColors.primary,
      AppColors.primaryLight,
      const Color(0xFFFFC857),
      const Color(0xFF34C38F),
      const Color(0xFFFF6B8B),
    ];
    return List<_Particle>.generate(
      42,
      (i) => _Particle(
        angle: -math.pi * (0.08 + 0.84 * r.nextDouble()),
        speed: 140 + r.nextDouble() * 220,
        size: 6 + r.nextDouble() * 6,
        spin: (r.nextDouble() - 0.5) * 2,
        color: colors[i % colors.length],
      ),
    );
  }

  @override
  void didUpdateWidget(covariant ConfettiOverlay old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => SizedBox.expand(
          child: CustomPaint(painter: _ConfettiPainter(_c.value, _ps)),
        ),
      ),
    );
  }
}

class _Particle {
  final double angle;
  final double speed;
  final double size;
  final double spin;
  final Color color;
  const _Particle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.spin,
    required this.color,
  });
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  final List<_Particle> ps;
  _ConfettiPainter(this.t, this.ps);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final origin = Offset(size.width / 2, size.height * 0.3);
    for (final p in ps) {
      final dx = math.cos(p.angle) * p.speed * t;
      final dy = math.sin(p.angle) * p.speed * t + 260 * t * t;
      final alpha =
          t < 0.7 ? 255 : (255 * (1 - (t - 0.7) / 0.3)).round().clamp(0, 255);
      final paint = Paint()..color = p.color.withAlpha(alpha);
      canvas.save();
      canvas.translate(origin.dx + dx, origin.dy + dy);
      canvas.rotate(p.spin * t * 6);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset.zero, width: p.size, height: p.size * 0.55),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
