import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/constants/app_colors.dart';
import '../models/home_models.dart';
import 'home_common.dart';

/// Task ka focus timer (countdown). Task ki duration (min) se shuru hota hai.
/// "Mark done" dabane par true return hota hai (caller task tick karega).
/// Timer sirf tab chalta hai jab sheet khuli ho. Koi backend nahi chahiye.
Future<bool?> showFocusTimerSheet(BuildContext context, StudyTask task) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SheetShell(child: _FocusBody(task: task)),
  );
}

class _FocusBody extends StatefulWidget {
  final StudyTask task;
  const _FocusBody({required this.task});

  @override
  State<_FocusBody> createState() => _FocusBodyState();
}

class _FocusBodyState extends State<_FocusBody> {
  late final int _total = widget.task.durationMin * 60;
  late int _left = _total;
  Timer? _timer;

  bool get _running => _timer != null;
  bool get _finished => _left == 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    HapticFeedback.selectionClick();
    if (_running) {
      _timer!.cancel();
      setState(() => _timer = null);
      return;
    }
    if (_finished) return;
    setState(() => _timer = Timer.periodic(const Duration(seconds: 1), _tick));
  }

  void _tick(Timer t) {
    if (!mounted) {
      t.cancel();
      return;
    }
    var ended = false;
    setState(() {
      _left--;
      if (_left <= 0) {
        _left = 0;
        t.cancel();
        _timer = null;
        ended = true;
      }
    });
    if (ended) HapticFeedback.heavyImpact();
  }

  void _reset() {
    HapticFeedback.selectionClick();
    _timer?.cancel();
    setState(() {
      _timer = null;
      _left = _total;
    });
  }

  String _clock() {
    final m = (_left ~/ 60).toString().padLeft(2, '0');
    final s = (_left % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Widget _control(IconData icon, String label, VoidCallback onTap,
      {bool big = false}) {
    final size = big ? 68.0 : 52.0;
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: big ? AppColors.primary : AppColors.softBlue2,
              boxShadow: big
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withAlpha(70),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Icon(icon,
                size: big ? 34 : 26,
                color: big ? Colors.white : AppColors.primary),
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: TextStyle(fontSize: 12.5, color: AppColors.textGrey)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final frac = _total == 0 ? 0.0 : _left / _total;
    return Column(
      children: [
        Text('Focus time', style: headingStyle(size: 19)),
        const SizedBox(height: 4),
        Text(widget.task.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.navy)),
        Text(widget.task.subject,
            style: TextStyle(fontSize: 13, color: AppColors.textGrey)),
        const SizedBox(height: 20),
        SizedBox(
          width: 210,
          height: 210,
          child: Stack(
            alignment: Alignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: frac),
                duration: const Duration(milliseconds: 1000),
                curve: Curves.linear,
                builder: (_, v, __) => CustomPaint(
                  size: const Size(210, 210),
                  painter: _TimerPainter(v),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_clock(),
                      style: headingStyle(
                          size: 42, weight: FontWeight.w800, letterSpacing: -1)),
                  Text(
                      _finished
                          ? "Time's up! 🎉"
                          : (_running ? 'Stay focused…' : 'Ready when you are'),
                      style: TextStyle(
                          fontSize: 13, color: AppColors.textGrey)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _control(Icons.refresh_rounded, 'Reset', _reset),
            _control(
              _running
                  ? Icons.pause_rounded
                  : (_finished ? Icons.check_rounded : Icons.play_arrow_rounded),
              _running ? 'Pause' : (_finished ? 'Finished' : 'Start'),
              _finished ? () {} : _toggle,
              big: true,
            ),
            _control(Icons.task_alt_rounded, 'Mark done', () {
              HapticFeedback.lightImpact();
              Navigator.of(context).pop(true);
            }),
          ],
        ),
      ],
    );
  }
}

class _TimerPainter extends CustomPainter {
  final double frac; // bacha hua hissa 0.0 - 1.0
  _TimerPainter(this.frac);

  @override
  void paint(Canvas canvas, Size size) {
    const w = 14.0;
    final rect = Rect.fromLTWH(w / 2, w / 2, size.width - w, size.height - w);
    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = AppColors.softBlue2;
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..color = AppColors.primary;
    canvas.drawArc(rect, 0, math.pi * 2, false, bg);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * frac, false, fg);
  }

  @override
  bool shouldRepaint(covariant _TimerPainter old) => old.frac != frac;
}
