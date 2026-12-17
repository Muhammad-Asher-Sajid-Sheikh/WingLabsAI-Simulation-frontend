import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../home/widgets/home_common.dart';
import '../home/widgets/home_effects.dart';
import '../home/widgets/home_interactive.dart';
import 'data/puzzle_service.dart';
import 'models/puzzle_models.dart';
import 'widgets/puzzle_widgets.dart';
import 'widgets/cockpit.dart';

const List<String> _kKeyRows = ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM'];

/// Daily Puzzle ki game screen: blanks, clues jo galat guess par khulte hain,
/// apna keyboard (rang badalta hai), flip animation, confetti, share result.
class DailyPuzzleScreen extends StatefulWidget {
  const DailyPuzzleScreen({super.key});

  @override
  State<DailyPuzzleScreen> createState() => _DailyPuzzleScreenState();
}

class _DailyPuzzleScreenState extends State<DailyPuzzleScreen>
    with SingleTickerProviderStateMixin {
  DailyPuzzle? _p;
  String? _error;
  String _typed = '';
  bool _busy = false; // server ka jawab ya flip chal raha hai
  GuessRow? _flipping; // abhi palat rahi row (board mein extra dikhti hai)
  int _newClue = -1;
  int _confetti = 0;

  late final AnimationController _shake = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420));
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _p = PuzzleService.today.value; // foran dikhao, phir taza karo
    _load();
  }

  @override
  void dispose() {
    _shake.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_p == null) setState(() => _error = null);
    try {
      final p = await PuzzleService.refresh();
      if (!mounted) return;
      setState(() {
        _p = p;
        _error = null;
      });
    } on PuzzleException catch (e) {
      if (!mounted) return;
      if (_p == null) setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      if (_p == null) setState(() => _error = 'Something went wrong. Please try again.');
    }
  }

  /// Raat ke 12 baje naya puzzle: board saaf karke dobara load.
  void _newDay() {
    if (!mounted) return;
    setState(() {
      _p = null;
      _typed = '';
      _flipping = null;
      _newClue = -1;
    });
    PuzzleService.reset();
    _load();
  }

  // ------------------------------------------------------------ input

  bool get _canType => _p != null && !_p!.isOver && !_busy;

  void _type(String ch) {
    if (!_canType || _typed.length >= _p!.length) return;
    HapticFeedback.selectionClick();
    setState(() => _typed += ch);
  }

  void _back() {
    if (!_canType || _typed.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _typed = _typed.substring(0, _typed.length - 1));
  }

  void _reject(String msg) {
    HapticFeedback.heavyImpact();
    _shake.forward(from: 0);
    _snack(msg, error: true);
  }

  Future<void> _enter() async {
    final p = _p;
    if (p == null || !_canType) return;
    if (_typed.length < p.length) {
      _reject('Need ${p.length} letters');
      return;
    }
    setState(() => _busy = true);
    try {
      final np = await PuzzleService.guess(_typed);
      if (!mounted) return;
      // Nayi row ko pehle flip karke dikhao, board baad mein update hota hai.
      final row = np.guesses.last;
      setState(() {
        _flipping = row;
        _typed = '';
      });
      await Future.delayed(GuessRowView.flipDuration(np.length));
      if (!mounted) return;
      setState(() {
        _p = np;
        _flipping = null;
        _busy = false;
        _newClue = (np.isOver || np.lastGuessCorrect == true)
            ? -1
            : np.clues.length - 1;
      });
      _afterGuess(np);
    } on PuzzleException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (e.statusCode == 409 && (_p?.isOver ?? false)) {
        _load();
      }
      _reject(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _reject('Could not send your guess. Check your connection.');
    }
  }

  Future<void> _afterGuess(DailyPuzzle np) async {
    if (np.isWon) {
      HapticFeedback.heavyImpact();
      setState(() => _confetti++);
      await Future.delayed(const Duration(milliseconds: 900));
      if (mounted) _showResult(np);
    } else if (np.isOver) {
      HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 900));
      if (mounted) _showResult(np);
    } else {
      HapticFeedback.mediumImpact();
      _snack('Wrong! Next clue unlocked 💡');
    }
  }

  void _showResult(DailyPuzzle p) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => _ResultSheet(puzzle: p, onNewDay: _newDay),
    );
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1600),
        backgroundColor: error ? kPuzzleRed : AppColors.snack,
        content: Text(msg),
      ));
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.enter || k == LogicalKeyboardKey.numpadEnter) {
      _enter();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.backspace) {
      _back();
      return KeyEventResult.handled;
    }
    final c = e.character;
    if (c != null && RegExp(r'^[a-zA-Z]$').hasMatch(c)) {
      _type(c.toUpperCase());
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Keyboard ke rang: har letter ki sab se achhi halat (correct > present > absent).
  Map<String, String> _keyStates(DailyPuzzle p) {
    const rank = {'absent': 1, 'present': 2, 'correct': 3};
    final out = <String, String>{};
    for (final g in p.guesses) {
      for (var i = 0; i < g.guess.length && i < g.letters.length; i++) {
        final ch = g.guess[i];
        final s = g.letters[i];
        if ((rank[s] ?? 0) > (rank[out[ch]] ?? 0)) out[ch] = s;
      }
    }
    return out;
  }

  // ------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kDeck,
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: CockpitBackground(
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    _header(),
                    Expanded(child: _body()),
                  ],
                ),
                Positioned.fill(child: ConfettiOverlay(trigger: _confetti)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback onTap) => Pressable(
        scale: 0.92,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.softBlue, width: 1.2),
          ),
          child: Icon(icon, color: AppColors.navy),
        ),
      );

  Widget _header() {
    final p = _p;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 14, 6),
      child: Row(
        children: [
          IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
          Expanded(
            child: Text('DAILY PUZZLE${p == null ? '' : ' #${p.number}'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: headingStyle(
                    size: 17, weight: FontWeight.w800, color: Colors.white)),
          ),
          OutlinedButton.icon(
            onPressed: () => _showHelp(context),
            style: OutlinedButton.styleFrom(
                foregroundColor: kSky,
                side: const BorderSide(color: kLine),
                minimumSize: const Size(0, 36)),
            icon: const Icon(Icons.flight_rounded, size: 16),
            label: const Text('FLIGHT BRIEF', style: TextStyle(fontSize: 11.5)),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    final p = _p;
    if (p == null) {
      if (_error != null) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: ErrorRetry(message: _error!, onRetry: _load),
        );
      }
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            SkeletonBox(height: 170, radius: 26),
            SizedBox(height: 14),
            SkeletonBox(height: 100),
            SizedBox(height: 14),
            SkeletonBox(height: 220),
          ],
        ),
      );
    }
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _hero(p),
                const SizedBox(height: 16),
                _clues(p),
                const SizedBox(height: 18),
                _board(p),
              ],
            ),
          ),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: p.isOver
              ? _overPanel(p)
              : _keyboard(p),
        ),
      ],
    );
  }

  // ------------------------------------------------------------ hero

  Widget _hero(DailyPuzzle p) {
    final used = p.guesses.length;
    const dim = TextStyle(color: kDim, fontSize: 13, fontWeight: FontWeight.w600);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: cockpitPanel(),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.radar_rounded, size: 17, color: kSky),
            const SizedBox(width: 8),
            if (p.isOver) ...[
              const Text('Next puzzle in ', style: dim),
              PuzzleCountdown(
                  target: p.nextAt,
                  onDone: _newDay,
                  style: const TextStyle(
                      color: kSky, fontWeight: FontWeight.w800)),
            ] else
              Text('+${p.potentialPoints} points on offer', style: dim),
          ]),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: cockpitPanel(),
          child: Column(children: [
            if (p.category.isNotEmpty) ...[
              Text(p.category, textAlign: TextAlign.center, style: dim),
              const SizedBox(height: 10),
            ],
            FlapBoard(
                length: p.length, revealed: p.revealed, answer: p.answer),
            const SizedBox(height: 12),
            Text(
              p.isOver
                  ? (p.isWon
                      ? 'Solved in $used/${p.maxGuesses}, +${p.pointsAwarded} points'
                      : '$used/${p.maxGuesses} attempts used, out of guesses')
                  : '$used/${p.maxGuesses} attempts used',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: kPuzzleAmber,
                  fontSize: 13,
                  fontWeight: FontWeight.w700),
            ),
          ]),
        ),
      ],
    );
  }

  // ------------------------------------------------------------ clues

  Widget _clues(DailyPuzzle p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
                child: Text('FLIGHT INTEL',
                    style: headingStyle(size: 15, color: Colors.white))),
            Text('${p.clues.length}/${p.totalClues} unlocked',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: kDim)),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < p.totalClues; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          i < p.clues.length
              ? _ClueCard(
                  key: ValueKey('clue$i'),
                  index: i,
                  text: p.clues[i],
                  latest: i == p.clues.length - 1 && !p.isOver,
                  fresh: i == _newClue,
                )
              : _lockedClue(i),
        ],
      ],
    );
  }

  Widget _lockedClue(int i) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cockpitPanel(),
      child: Row(
        children: [
          const Icon(Icons.lock_outline_rounded, size: 18, color: kDim),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Clue ${i + 1} unlocks after a wrong guess',
                style: const TextStyle(fontSize: 13.5, color: kDim)),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ board

  Widget _board(DailyPuzzle p) {
    return LayoutBuilder(builder: (context, c) {
      final size = puzzleTileSize(c.maxWidth, p.length);
      final rows = <Widget>[];

      for (final g in p.guesses) {
        rows.add(GuessRowView(row: g, size: size));
      }
      if (_flipping != null) {
        rows.add(GuessRowView(
            key: ValueKey('flip${p.guesses.length}'),
            row: _flipping!,
            size: size,
            animate: true));
      }
      final used = p.guesses.length + (_flipping != null ? 1 : 0);
      if (!p.isOver && _flipping == null && used < p.maxGuesses) {
        rows.add(AnimatedBuilder(
          animation: _shake,
          builder: (_, child) => Transform.translate(
            offset: Offset(
                math.sin(_shake.value * math.pi * 6) * 9 * (1 - _shake.value), 0),
            child: child,
          ),
          child: _typedRow(p, size),
        ));
      }
      final start = rows.length;
      for (var i = start; i < p.maxGuesses; i++) {
        rows.add(_emptyRow(p.length, size));
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your guesses',
              style: headingStyle(size: 18, color: Colors.white)),
          const SizedBox(height: 10),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            rows[i],
          ],
        ],
      );
    });
  }

  Widget _typedRow(DailyPuzzle p, double size) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < p.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          if (i < _typed.length)
            TweenAnimationBuilder<double>(
              key: ValueKey('t$i${_typed[i]}'),
              tween: Tween<double>(begin: 0.75, end: 1),
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: LetterTile(
                  letter: _typed[i],
                  size: size,
                  border: AppColors.primary,
                  fill: kPanel),
            )
          else
            LetterTile(
                letter: '',
                size: size,
                border: i == _typed.length
                    ? AppColors.primary.withAlpha(150)
                    : kLine),
        ],
      ],
    );
  }

  Widget _emptyRow(int n, double size) {
    return Opacity(
      opacity: 0.55,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < n; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            LetterTile(letter: '', size: size),
          ],
        ],
      ),
    );
  }

  // ------------------------------------------------------------ keyboard

  Widget _keyboard(DailyPuzzle p) {
    final states = _keyStates(p);
    Widget key(String label,
        {int flex = 2, Color? fill, Color? fg, VoidCallback? onTap, Widget? child}) {
      return Expanded(
        flex: flex,
        child: Padding(
          padding: const EdgeInsets.all(2.5),
          child: Pressable(
            scale: 0.9,
            onTap: onTap,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: fill ?? kKey,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: fill ?? kLine),
              ),
              child: child ??
                  Text(label,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: fg ?? Colors.white)),
            ),
          ),
        ),
      );
    }

    Widget letter(String ch) {
      final s = states[ch];
      return key(ch,
          fill: s == null ? null : puzzleStateColor(s),
          fg: s == null ? null : Colors.white,
          onTap: () => _type(ch));
    }

    return Container(
      key: const ValueKey('keyboard'),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      decoration: BoxDecoration(
        color: kPanel,
        border: Border(top: BorderSide(color: kLine)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [for (final ch in _kKeyRows[0].split('')) letter(ch)]),
          Row(children: [
            const Spacer(flex: 1),
            for (final ch in _kKeyRows[1].split('')) letter(ch),
            const Spacer(flex: 1),
          ]),
          Row(children: [
            key('ENTER',
                flex: 3,
                fill: _busy ? kLine : AppColors.primary,
                fg: Colors.white,
                onTap: _enter,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white))
                    : const Text('ENTER',
                        style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white))),
            for (final ch in _kKeyRows[2].split('')) letter(ch),
            key('',
                flex: 3,
                onTap: _back,
                child: Icon(Icons.backspace_outlined,
                    size: 21, color: Colors.white)),
          ]),
        ],
      ),
    );
  }

  Widget _overPanel(DailyPuzzle p) {
    return Container(
      key: const ValueKey('over'),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
      decoration: BoxDecoration(
        color: kPanel,
        border: Border(top: BorderSide(color: kLine)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Next puzzle in',
                    style: TextStyle(fontSize: 12.5, color: kDim)),
                PuzzleCountdown(
                  target: p.nextAt,
                  onDone: _newDay,
                  style: headingStyle(size: 22, color: AppColors.primary),
                ),
              ],
            ),
          ),
          Pressable(
            onTap: () => _showResult(p),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(
                gradient: AppColors.brandGradient,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.ios_share_rounded, color: Colors.white, size: 19),
                  SizedBox(width: 8),
                  Text('Result',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- clue card

class _ClueCard extends StatelessWidget {
  final int index;
  final String text;
  final bool latest;
  final bool fresh;

  const _ClueCard({
    super.key,
    required this.index,
    required this.text,
    required this.latest,
    required this.fresh,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(12),
      decoration: cockpitPanel(glow: latest),
      child: Row(
        children: [
          const Icon(Icons.flight_rounded, size: 20, color: kSky),
          const SizedBox(width: 10),
          Expanded(
            child: Text('${index + 1}. $text',
                style: const TextStyle(
                    fontSize: 14.5, height: 1.4, color: Colors.white)),
          ),
        ],
      ),
    );
    if (!fresh) return card;
    // Naya unlock hua clue: neeche se slide hota hua aata hai.
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: child),
      ),
      child: card,
    );
  }
}

// ---------------------------------------------------------------- result sheet

class _ResultSheet extends StatefulWidget {
  final DailyPuzzle puzzle;
  final VoidCallback onNewDay;
  const _ResultSheet({required this.puzzle, required this.onNewDay});

  @override
  State<_ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends State<_ResultSheet> {
  bool _copied = false;
  late final Future<PuzzleStats> _stats = PuzzleService.repo.getStats();

  Future<void> _copy() async {
    final text = widget.puzzle.shareText ?? '';
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.puzzle;
    final won = p.isWon;
    final streak = p.currentStreak ?? 0;
    const dim = TextStyle(color: kDim, fontSize: 13);
    return Dialog(
      backgroundColor: kPanel,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: kLine, width: 1.5)),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.85, end: 1),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutBack,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(won ? Icons.flight_land_rounded : Icons.flight_takeoff_rounded,
                  size: 48, color: won ? kPuzzleGreen : kSky),
              const SizedBox(height: 6),
              Text(won ? 'SMOOTH LANDING' : 'GO-AROUND',
                  textAlign: TextAlign.center,
                  style: headingStyle(
                      size: 23, weight: FontWeight.w800, color: Colors.white)),
              Text(
                  won
                      ? 'Solved in ${p.guesses.length} of ${p.maxGuesses} guesses'
                      : 'Not this time. Better luck on tomorrow\'s flight!',
                  textAlign: TextAlign.center,
                  style: dim),
              if (streak > 0) ...[
                const SizedBox(height: 8),
                Text('🔥 $streak-day streak',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: kPuzzleAmber, fontWeight: FontWeight.w800)),
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: cockpitPanel(glow: true),
                child: Column(children: [
                  const Text('The word was', style: dim),
                  FittedBox(
                    child: Text(p.answer ?? '',
                        style: headingStyle(
                            size: 28,
                            weight: FontWeight.w800,
                            letterSpacing: 4,
                            color: Colors.white)),
                  ),
                  const SizedBox(height: 8),
                  const SizedBox(
                      height: 90,
                      width: double.infinity,
                      child: CustomPaint(painter: BlueprintPlane())),
                ]),
              ),
              const SizedBox(height: 12),
              FutureBuilder<PuzzleStats>(
                future: _stats,
                builder: (_, snap) {
                  final x = snap.data;
                  if (x == null) return const SizedBox.shrink();
                  return Column(children: [
                    Row(children: [
                      _mini('${x.played}', 'Played'),
                      const SizedBox(width: 8),
                      _mini('${x.winRate}%', 'Win rate'),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      _mini('${x.currentStreak}', 'Streak'),
                      const SizedBox(width: 8),
                      _mini('${x.bestStreak}', 'Best'),
                    ]),
                  ]);
                },
              ),
              const SizedBox(height: 12),
              if (p.shareText != null)
                FilledButton.icon(
                  onPressed: _copy,
                  style: FilledButton.styleFrom(
                      backgroundColor:
                          _copied ? kPuzzleGreen : AppColors.primaryLight,
                      foregroundColor: Colors.white),
                  icon: Icon(_copied ? Icons.check_rounded : Icons.copy_rounded),
                  label: Text(_copied ? 'Copied' : 'Copy result to share'),
                ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Return to Hangar',
                    style: TextStyle(color: kSky)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mini(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: cockpitPanel(),
        child: Column(children: [
          Text(value, style: headingStyle(size: 18, color: Colors.white)),
          Text(label, style: const TextStyle(fontSize: 11.5, color: kDim)),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- help

void _showHelp(BuildContext context) {
  Widget rule(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBubble(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(text,
                    style: TextStyle(
                        fontSize: 14.5, height: 1.4, color: AppColors.navy)),
              ),
            ),
          ],
        ),
      );

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SheetShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('How to play', style: headingStyle(size: 22)),
          const SizedBox(height: 14),
          rule(Icons.extension_rounded,
              'Every day there is one key term from the courses. Guess the whole word.'),
          rule(Icons.lightbulb_outline_rounded,
              'You start with one clue. Each wrong guess unlocks a more obvious one.'),
          rule(Icons.palette_outlined,
              'Green = right letter, right place. Yellow = in the word, wrong place. Grey = not in the word.'),
          rule(Icons.stars_rounded,
              'You have 6 guesses. The fewer you use, the more points you earn (10 down to 2).'),
          rule(Icons.local_fire_department_rounded,
              'Solving counts as earning points, so it keeps your daily streak alive.'),
          rule(Icons.ios_share_rounded,
              'When you finish, copy your 🟥🟨🟩 result and challenge your friends.'),
        ],
      ),
    ),
  );
}
