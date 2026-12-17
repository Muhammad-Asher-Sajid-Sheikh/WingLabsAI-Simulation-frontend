import 'package:flutter/material.dart';

/// Daily Puzzle ka cockpit (game) theme: light/dark dono mode mein dark.
const kDeck = Color(0xFF0A1220);
const kPanel = Color(0xFF111D30);
const kKey = Color(0xFF26364F);
const kLine = Color(0xFF2A4466);
const kSky = Color(0xFF5AB8FF);
const kDim = Color(0xFF93A9C6);

BoxDecoration cockpitPanel({bool glow = false}) => BoxDecoration(
      color: kPanel,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: glow ? kSky : kLine, width: 1.3),
      boxShadow: glow
          ? [BoxShadow(color: kSky.withAlpha(60), blurRadius: 14)]
          : null,
    );

class CockpitBackground extends StatelessWidget {
  final Widget child;
  const CockpitBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _Grid(), child: child);
}

class _Grid extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = kSky.withAlpha(16)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (double y = 0; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  @override
  bool shouldRepaint(_Grid old) => false;
}

/// Airport departure board jaise letters, jo flip ho kar khulte hain.
class FlapBoard extends StatelessWidget {
  final int length;
  final List<String?> revealed;
  final String? answer;
  const FlapBoard(
      {super.key, required this.length, required this.revealed, this.answer});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < length; i++) _flap(i),
      ]),
    );
  }

  Widget _flap(int i) {
    final a = answer;
    final ch = a != null && i < a.length
        ? a[i]
        : (i < revealed.length ? revealed[i] : null);
    return TweenAnimationBuilder<double>(
      key: ValueKey('flap$i$ch'),
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + i * 90),
      builder: (_, v, child) => Transform.scale(scaleY: v, child: child),
      child: Container(
        width: 38,
        height: 52,
        margin: const EdgeInsets.symmetric(horizontal: 2.5),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF33445F), Color(0xFF1B273B)],
          ),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: kLine),
        ),
        child: Stack(alignment: Alignment.center, children: [
          Text(ch ?? '',
              style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Colors.white)),
          Container(height: 1.5, color: Colors.black54),
        ]),
      ),
    );
  }
}

/// Result card par blueprint jaisa jahaz.
class BlueprintPlane extends CustomPainter {
  const BlueprintPlane();

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = kSky
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final w = size.width, h = size.height;
    canvas.drawPath(
        Path()
          ..moveTo(w * .08, h * .62)
          ..lineTo(w * .92, h * .15)
          ..lineTo(w * .62, h * .9)
          ..lineTo(w * .48, h * .64)
          ..close()
          ..moveTo(w * .48, h * .64)
          ..lineTo(w * .92, h * .15),
        pen);
  }

  @override
  bool shouldRepaint(BlueprintPlane old) => false;
}
