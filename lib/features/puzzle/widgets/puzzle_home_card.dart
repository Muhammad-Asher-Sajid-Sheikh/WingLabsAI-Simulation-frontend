import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../home/widgets/home_common.dart';
import '../../home/widgets/home_effects.dart';
import '../../home/widgets/home_interactive.dart';
import '../daily_puzzle_screen.dart';
import '../data/puzzle_service.dart';
import '../models/puzzle_models.dart';
import 'puzzle_widgets.dart';

/// Home screen ka "Daily Puzzle" card. Khud data load karta hai (Home ke baqi
/// data se alag), isliye puzzle mein masla ho to Home kharab nahi hota.
///
/// Halatein: load ho raha hai / nahi khula / adhura / hal ho gaya / haar gaya.
class PuzzleHomeCard extends StatefulWidget {
  const PuzzleHomeCard({super.key});

  @override
  State<PuzzleHomeCard> createState() => _PuzzleHomeCardState();
}

class _PuzzleHomeCardState extends State<PuzzleHomeCard> {
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (PuzzleService.today.value == null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      await PuzzleService.refresh();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = null;
      });
    } on PuzzleException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (PuzzleService.today.value == null) _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (PuzzleService.today.value == null) {
          _error = 'Could not load today\'s puzzle.';
        }
      });
    }
  }

  Future<void> _open() async {
    HapticFeedback.selectionClick();
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const DailyPuzzleScreen()));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DailyPuzzle?>(
      valueListenable: PuzzleService.today,
      builder: (_, p, __) {
        if (p == null) {
          if (_loading) return const SkeletonBox(height: 150, radius: 24);
          return _errorCard(_error ?? 'Could not load today\'s puzzle.');
        }
        return Pressable(onTap: _open, child: _card(p));
      },
    );
  }

  Widget _errorCard(String msg) {
    return Pressable(
      onTap: _load,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: cardDeco(),
        child: Row(
          children: [
            const IconBubble(Icons.extension_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Daily Puzzle', style: headingStyle(size: 17)),
                  const SizedBox(height: 2),
                  Text('$msg Tap to retry.',
                      style: const TextStyle(fontSize: 13, height: 1.3)),
                ],
              ),
            ),
            const Icon(Icons.refresh_rounded),
          ],
        ),
      ),
    );
  }

  Widget _card(DailyPuzzle p) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: kPuzzleGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: kPuzzleViolet.withAlpha(80),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(right: -30, top: -34, child: _bubble(130, 20)),
          Positioned(left: -24, bottom: -46, child: _bubble(110, 14)),
          Positioned(
            right: 16,
            top: 14,
            child: Floating(
              dy: 5,
              child: Transform.rotate(
                angle: 0.18,
                child: _floatTile(p.isOver ? (p.isWon ? '✓' : '!') : '?'),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.extension_rounded,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 6),
                    Text('DAILY PUZZLE · #${p.number}',
                        style: TextStyle(
                            fontSize: 11.5,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withAlpha(215))),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 56),
                  child: Text(_title(p),
                      style: headingStyle(
                          size: 21,
                          weight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.2)),
                ),
                const SizedBox(height: 6),
                Text(_subtitle(p),
                    style: TextStyle(
                        fontSize: 13.5,
                        height: 1.35,
                        color: Colors.white.withAlpha(220))),
                const SizedBox(height: 14),
                _slots(p),
                const SizedBox(height: 14),
                _footer(p),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _title(DailyPuzzle p) {
    if (p.isWon) return 'Solved in ${p.guesses.length}/${p.maxGuesses}! 🎉';
    if (p.isOver) return 'So close today';
    if (p.hasStarted) return 'Keep going!';
    return 'Guess today\'s key term';
  }

  String _subtitle(DailyPuzzle p) {
    if (p.isWon) {
      return '+${p.pointsAwarded} points earned. Your streak is safe 🔥';
    }
    if (p.isOver) return 'The word was ${p.answer ?? ''}. New puzzle tomorrow.';
    if (p.hasStarted) {
      return '${p.guessesLeft} guesses left · ${p.clues.length} of ${p.totalClues} clues unlocked';
    }
    return 'One clue, 6 guesses. Solve it for up to +${p.potentialPoints} points.';
  }

  Widget _slots(DailyPuzzle p) {
    return Align(
      alignment: Alignment.centerLeft,
      child: LayoutBuilder(builder: (context, c) {
        final size = puzzleTileSize(c.maxWidth, p.length, gap: 5, max: 34);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < p.length; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              _slot(p, i, size),
            ],
          ],
        );
      }),
    );
  }

  Widget _slot(DailyPuzzle p, int i, double size) {
    final fixed = p.answer != null && i < p.answer!.length ? p.answer![i] : null;
    final found = i < p.revealed.length ? p.revealed[i] : null;
    final letter = fixed ?? found;
    final color = fixed != null && !p.isWon ? kPuzzleRed : kPuzzleGreen;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: letter == null ? Colors.white.withAlpha(30) : Colors.white,
        borderRadius: BorderRadius.circular(size * 0.25),
        border: Border.all(
            color: Colors.white.withAlpha(letter == null ? 80 : 0), width: 1.2),
      ),
      child: letter == null
          ? Container(
              width: size * 0.38,
              height: 2.2,
              margin: EdgeInsets.only(top: size * 0.42),
              color: Colors.white.withAlpha(160))
          : Text(letter,
              style: TextStyle(
                  fontSize: size * 0.54,
                  fontWeight: FontWeight.w900,
                  color: color)),
    );
  }

  Widget _footer(DailyPuzzle p) {
    if (p.isOver) {
      return Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 2,
              children: [
                for (final g in p.guesses)
                  Text(g.square, style: const TextStyle(fontSize: 17)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Icon(Icons.timer_outlined,
              size: 16, color: Colors.white.withAlpha(215)),
          const SizedBox(width: 4),
          PuzzleCountdown(
            target: p.nextAt,
            onDone: _load,
            style: const TextStyle(
                fontSize: 14.5, fontWeight: FontWeight.w800, color: Colors.white),
          ),
        ],
      );
    }
    return Row(
      children: [
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(21),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(p.hasStarted ? 'Continue' : 'Play now',
                  style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: kPuzzleIndigo)),
              const SizedBox(width: 6),
              const Icon(Icons.arrow_forward_rounded,
                  size: 18, color: kPuzzleIndigo),
            ],
          ),
        ),
        const Spacer(),
        Icon(Icons.timer_outlined, size: 16, color: Colors.white.withAlpha(215)),
        const SizedBox(width: 4),
        PuzzleCountdown(
          target: p.nextAt,
          onDone: _load,
          style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Colors.white.withAlpha(230)),
        ),
      ],
    );
  }

  Widget _bubble(double size, int alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withAlpha(alpha),
        ),
      );

  Widget _floatTile(String ch) => Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(36),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: Colors.white.withAlpha(90), width: 1.4),
        ),
        child: Text(ch,
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white)),
      );
}
