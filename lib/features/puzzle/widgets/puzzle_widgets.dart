import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../models/puzzle_models.dart';
import 'cockpit.dart';

/// Puzzle ke chhote reusable widgets: rang, letter tile, blanks wali row,
/// flip hone wali guess row, aur agle puzzle ka countdown.

const Color kPuzzleGreen = Color(0xFF1FA971);
const Color kPuzzleAmber = Color(0xFFF59E0B);
const Color kPuzzleRed = Color(0xFFE5484D);
const Color kPuzzleViolet = Color(0xFF6D3FDB);
const Color kPuzzleIndigo = Color(0xFF1B2A6B);

const LinearGradient kPuzzleGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [kPuzzleIndigo, kPuzzleViolet],
);

/// Letter ki halat ('correct' / 'present' / 'absent') ka rang.
Color puzzleStateColor(String? state) {
  switch (state) {
    case 'correct':
      return kPuzzleGreen;
    case 'present':
      return kPuzzleAmber;
    case 'absent':
      return AppColors.isDark
          ? const Color(0xFF3A4568)
          : const Color(0xFF8E98B0);
    default:
      return AppColors.softBlue2;
  }
}

/// 6 baras mein "01:02:03".
String formatHms(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
}

/// Tile ka size: word ke letters ke hisaab se (chhote screen par bhi poori row fit).
double puzzleTileSize(double maxWidth, int n, {double gap = 6, double max = 48}) {
  if (n <= 0) return max;
  return ((maxWidth - gap * (n - 1)) / n).clamp(20.0, max).toDouble();
}

/// Aik letter ka box.
class LetterTile extends StatelessWidget {
  final String letter;
  final double size;
  final Color? fill;
  final Color? border;
  final Color? textColor;

  const LetterTile({
    super.key,
    required this.letter,
    required this.size,
    this.fill,
    this.border,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill ?? kKey,
        borderRadius: BorderRadius.circular(size * 0.22),
        border: Border.all(color: border ?? kLine, width: 1.6),
      ),
      child: Text(letter,
          style: TextStyle(
              fontSize: size * 0.5,
              fontWeight: FontWeight.w800,
              color: textColor ?? Colors.white)),
    );
  }
}

/// Jawab ke blanks: `_ _ A _ _`. Sahi jagah mile letters dikhte hain.
/// Game khatam ho to poora jawab (jeet par hara, haar par laal) pop hota hai.
/// Gradient hero ke upar lagane ke liye bana hai.
class AnswerSlots extends StatelessWidget {
  final int length;
  final List<String?> revealed;
  final String? answer;
  final bool won;

  const AnswerSlots({
    super.key,
    required this.length,
    required this.revealed,
    this.answer,
    this.won = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final size = puzzleTileSize(c.maxWidth, length, gap: 6, max: 44);
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            _slot(i, size),
          ],
        ],
      );
    });
  }

  Widget _slot(int i, double size) {
    final fixed = answer != null && i < answer!.length ? answer![i] : null;
    final found = i < revealed.length ? revealed[i] : null;
    final letter = fixed ?? found;

    if (letter == null) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.bottomCenter,
        padding: EdgeInsets.only(bottom: size * 0.2),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(30),
          borderRadius: BorderRadius.circular(size * 0.22),
          border: Border.all(color: Colors.white.withAlpha(70), width: 1.2),
        ),
        child: Container(
            width: size * 0.4, height: 2.5, color: Colors.white.withAlpha(150)),
      );
    }

    final color = fixed != null ? (won ? kPuzzleGreen : kPuzzleRed) : kPuzzleGreen;
    return TweenAnimationBuilder<double>(
      key: ValueKey('slot$i$letter${fixed != null}'),
      tween: Tween<double>(begin: 0.4, end: 1),
      duration: Duration(milliseconds: 380 + (fixed != null ? i * 60 : 0)),
      curve: Curves.easeOutBack,
      builder: (_, v, child) =>
          Transform.scale(scale: v.clamp(0.0, 1.4).toDouble(), child: child),
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.22),
          boxShadow: [
            BoxShadow(
                color: color.withAlpha(90),
                blurRadius: 10,
                offset: const Offset(0, 3)),
          ],
        ),
        child: Text(letter,
            style: TextStyle(
                fontSize: size * 0.52,
                fontWeight: FontWeight.w900,
                color: color)),
      ),
    );
  }
}

/// Jama ho chuki guess ki row. [animate] true ho to tiles ek ek karke palat kar
/// apna rang dikhate hain (Wordle jaisa flip).
class GuessRowView extends StatefulWidget {
  final GuessRow row;
  final bool animate;
  final double size;

  const GuessRowView({
    super.key,
    required this.row,
    required this.size,
    this.animate = false,
  });

  /// Flip animation ka poora waqt (screen is ke baad agla step karti hai).
  static Duration flipDuration(int letters) =>
      Duration(milliseconds: 380 + 130 * (letters - 1));

  @override
  State<GuessRowView> createState() => _GuessRowViewState();
}

class _GuessRowViewState extends State<GuessRowView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: GuessRowView.flipDuration(widget.row.guess.length));

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _c.forward();
    } else {
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.row.guess.length;
    final total = _c.duration!.inMilliseconds.toDouble();
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              _tile(i, total),
            ],
          ],
        );
      },
    );
  }

  Widget _tile(int i, double total) {
    final start = 130.0 * i / total;
    final end = (130.0 * i + 380) / total;
    final t = ((_c.value - start) / (end - start)).clamp(0.0, 1.0).toDouble();
    final flipped = t >= 0.5;
    final state = i < widget.row.letters.length ? widget.row.letters[i] : 'absent';
    final scaleY = math.cos(t * math.pi).abs();
    final tile = flipped
        ? LetterTile(
            letter: widget.row.guess[i],
            size: widget.size,
            fill: puzzleStateColor(state),
            border: puzzleStateColor(state),
            textColor: Colors.white)
        : LetterTile(
            letter: widget.row.guess[i],
            size: widget.size,
            border: AppColors.primary.withAlpha(150));
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.diagonal3Values(1, math.max(scaleY, 0.02), 1),
      child: tile,
    );
  }
}

/// "05:12:33" jaisa chalta hua countdown. Zero par [onDone] bulata hai.
class PuzzleCountdown extends StatefulWidget {
  final DateTime target;
  final TextStyle? style;
  final VoidCallback? onDone;

  const PuzzleCountdown(
      {super.key, required this.target, this.style, this.onDone});

  @override
  State<PuzzleCountdown> createState() => _PuzzleCountdownState();
}

class _PuzzleCountdownState extends State<PuzzleCountdown> {
  Timer? _t;
  late Duration _left = _remaining();
  bool _fired = false;

  Duration _remaining() {
    final d = widget.target.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _left = _remaining());
      if (_left == Duration.zero && !_fired) {
        _fired = true;
        widget.onDone?.call();
      }
    });
  }

  @override
  void didUpdateWidget(covariant PuzzleCountdown old) {
    super.didUpdateWidget(old);
    if (old.target != widget.target) {
      _fired = false;
      _left = _remaining();
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(formatHms(_left),
        style: (widget.style ?? const TextStyle()).copyWith(
            fontFeatures: const [FontFeature.tabularFigures()]));
  }
}
