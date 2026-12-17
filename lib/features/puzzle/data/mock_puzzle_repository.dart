import '../models/puzzle_models.dart';
import 'puzzle_repository.dart';

/// Backend ke bina (USE_MOCK=true) puzzle chalane ke liye. Rules backend jaise hain.
class MockPuzzleRepository implements PuzzleRepository {
  static const _answer = 'RECURSION';
  static const _clues = [
    'Something defined in terms of itself.',
    'It needs a base case, or it never stops.',
    'Factorial and Fibonacci are classic examples.',
    'A function that calls itself.',
  ];
  static const _points = {1: 10, 2: 8, 3: 6, 4: 4, 5: 3, 6: 2};

  final List<String> _guesses = [];
  int _awarded = 0;
  int _total = 0;
  int _won = 0;
  int _played = 0;

  bool get _solved => _guesses.contains(_answer);
  bool get _over => _solved || _guesses.length >= 6;

  static List<String> _states(String g, String a) {
    final out = List<String>.filled(g.length, 'absent');
    final left = <String, int>{};
    for (var i = 0; i < g.length; i++) {
      if (g[i] != a[i]) left[a[i]] = (left[a[i]] ?? 0) + 1;
    }
    for (var i = 0; i < g.length; i++) {
      if (g[i] == a[i]) {
        out[i] = 'correct';
      } else if ((left[g[i]] ?? 0) > 0) {
        out[i] = 'present';
        left[g[i]] = left[g[i]]! - 1;
      }
    }
    return out;
  }

  DailyPuzzle _view({bool? last, int just = 0}) {
    final rows = <GuessRow>[];
    final revealed = List<String?>.filled(_answer.length, null);
    for (final g in _guesses) {
      final st = _states(g, _answer);
      var right = 0;
      for (var i = 0; i < st.length; i++) {
        if (st[i] == 'correct') {
          revealed[i] = g[i];
          right++;
        }
      }
      final sq = g == _answer
          ? '🟩'
          : (right / _answer.length >= 0.6 ? '🟨' : '🟥');
      rows.add(GuessRow(guess: g, letters: st, square: sq));
    }
    final wrong = _guesses.where((g) => g != _answer).length;
    final shown = (1 + wrong).clamp(1, 4).toInt();
    final over = _over;
    final no = DateTime.now().difference(DateTime(2026, 1, 1)).inDays + 1;
    final score = _solved ? '${_guesses.length}/6' : 'X/6';
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return DailyPuzzle(
      date: now.toIso8601String().substring(0, 10),
      number: no,
      category: 'Programming',
      length: _answer.length,
      revealed: revealed,
      clues: _clues.sublist(0, shown),
      totalClues: 4,
      guesses: rows,
      maxGuesses: 6,
      guessesLeft: over ? 0 : 6 - _guesses.length,
      status: _solved ? 'won' : (over ? 'lost' : 'playing'),
      pointsAwarded: _awarded,
      potentialPoints: over ? 0 : (_points[_guesses.length + 1] ?? 0),
      answer: over ? _answer : null,
      shareText: over
          ? 'WingLabs Daily Puzzle #$no $score\n${rows.map((r) => r.square).join()}'
          : null,
      lastGuessCorrect: last,
      pointsJustAwarded: just,
      totalPoints: _total,
      currentStreak: _awarded > 0 ? 1 : 0,
      nextAt: tomorrow,
    );
  }

  @override
  Future<DailyPuzzle> getToday() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return _view();
  }

  @override
  Future<DailyPuzzle> guess(String word) async {
    await Future.delayed(const Duration(milliseconds: 350));
    final g = word.toUpperCase().replaceAll(RegExp('[^A-Z]'), '');
    if (_over) {
      throw const PuzzleException('You already finished today\'s puzzle.', 409);
    }
    if (g.length != _answer.length) {
      throw PuzzleException(
          'Your guess must be exactly ${_answer.length} letters.', 422);
    }
    if (_guesses.contains(g)) {
      throw const PuzzleException('You already tried that word.', 409);
    }
    _guesses.add(g);
    final correct = g == _answer;
    var just = 0;
    if (correct || _guesses.length >= 6) {
      _played++;
      if (correct) {
        _won++;
        just = _points[_guesses.length] ?? 1;
        _awarded = just;
        _total += just;
      }
    }
    return _view(last: correct, just: just);
  }

  @override
  Future<PuzzleStats> getStats() async {
    await Future.delayed(const Duration(milliseconds: 250));
    return PuzzleStats(
      played: _played,
      won: _won,
      winRate: _played == 0 ? 0 : (100 * _won / _played).round(),
      currentStreak: _won > 0 ? 1 : 0,
      bestStreak: _won > 0 ? 1 : 0,
      distribution: {for (var i = 1; i <= 6; i++) '$i': 0},
      totalPoints: _total,
    );
  }
}
