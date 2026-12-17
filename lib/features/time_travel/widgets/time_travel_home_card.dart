import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../time_travel_screen.dart';

/// Spinning time portal (Home card aur warp loading dono mein).
class TimePortal extends StatefulWidget {
  final double size;
  final bool fast;
  const TimePortal({super.key, this.size = 96, this.fast = false});

  @override
  State<TimePortal> createState() => _TimePortalState();
}

class _TimePortalState extends State<TimePortal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Duration(seconds: widget.fast ? 2 : 10))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) =>
              CustomPaint(painter: _PortalPainter(_c.value), child: child),
          child: Icon(Icons.flight_rounded,
              color: Colors.white, size: widget.size * .3),
        ),
      );
}

class _PortalPainter extends CustomPainter {
  final double t;
  _PortalPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (var i = 0; i < 4; i++) {
      final r = size.width / 2 - i * size.width * .075 - 2;
      final start = t * 2 * math.pi * (i.isEven ? 1 : -1) + i * 1.3;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.5
        ..color = (i.isEven ? const Color(0xFF5CE1FF) : const Color(0xFFFFC857))
            .withAlpha(230 - i * 40);
      final rect = Rect.fromCircle(center: center, radius: r);
      canvas.drawArc(rect, start, 2.2, false, paint);
      canvas.drawArc(rect, start + math.pi, 1.2, false, paint);
    }
  }

  @override
  bool shouldRepaint(_PortalPainter old) => old.t != t;
}

class TimeTravelHomeCard extends StatelessWidget {
  const TimeTravelHomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A0F2C), Color(0xFF23185C), Color(0xFF0F5BD8)],
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            HapticFeedback.mediumImpact();
            Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const TimeTravelScreen()));
          },
          child: const Padding(
            padding: EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TIME TRAVEL LEARNING',
                          style: TextStyle(
                              color: Color(0xFFFFC857),
                              fontSize: 11.5,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.w800)),
                      SizedBox(height: 8),
                      Text('Go back. Stop the crash.',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              height: 1.2,
                              fontWeight: FontWeight.w800)),
                      SizedBox(height: 8),
                      Text('Solve the case in 3 attempts  →',
                          style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
                SizedBox(width: 12),
                TimePortal(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
